# =============================================================================
# 00b_correctNoise.R — Apply the recorder-calibration corrections to the NS02
# and COX01 noise files, verify them, and draw before/after plots.
#
# RMS is in dB, so a wrong recorder setting is a constant offset over the
# deployment it applied to. Each row below is one deployment:
#   NS02  6078  sensitivity 176.6 used, 177.0 on the Ocean Instruments site
#   NS02  6076  Manta ran with MaxInputVoltage 2 / ADCBits 26, all others 1/16
#               (settings: noise_metadata_check.R), which reads 20*log10(2) high
#   COX01 6077  sensitivity 176.3 used, 177.3 on the Ocean Instruments site
# NS01 6075 is 0.2 dB off from 2022-02-07 20:25 on. By decision (2026-12-22) it
# is NOT corrected, so NS01's file and fit stand.
#
# The originals are only read. Any failed check stops before anything is saved.
#
# Usage:   Rscript 00b_correctNoise.R
# Input:   data/{ns02,cox01}_rms_data.rds; data/ns01_rms_data.rds (comparison)
# Output:  data/{ns02,cox01}_rms_data_corrected.rds   (read via src/config.R)
#          docs/figures/noise_correction_{ns02,cox01}.png
# =============================================================================

suppressPackageStartupMessages({library(ggplot2); library(patchwork)})

utc <- function(x) as.POSIXct(x, tz = 'UTC')

# First and last minute of each affected deployment, inclusive
corrections <- data.frame(
  site   = c('ns02', 'ns02', 'cox01'),
  serial = c('6078', '6076', '6077'),
  from   = utc(c('2021-07-21 15:15', '2022-02-07 17:14', '2021-11-05 15:25')),
  to     = utc(c('2021-10-14 17:59', '2022-05-30 13:12', '2022-02-22 12:20')),
  add    = c(0.4, -20 * log10(2), 1.0)
)

in_file  <- function(b) sprintf('data/%s_rms_data.rds', b)
out_file <- function(b) sprintf('data/%s_rms_data_corrected.rds', b)


# =============================================================================-
# Correct ----
# =============================================================================-

correct <- function(d, cors) {
  for (i in seq_len(nrow(cors))) {
    k <- d$UTC >= cors$from[i] & d$UTC <= cors$to[i]
    d$RMS[k] <- d$RMS[k] + cors$add[i]
  }
  d
}


# =============================================================================-
# Verify (on the saved file, read back) ----
# =============================================================================-

verify <- function(old, new, cors) {
  other <- setdiff(names(old), 'RMS')
  stopifnot(
    'row count changed'            = nrow(new) == nrow(old),
    'columns or attributes changed' = identical(names(new), names(old)) &&
      identical(attributes(new), attributes(old)),
    'a column other than RMS changed (times included)' =
      identical(new[other], old[other]))

  diff_db <- new$RMS - old$RMS
  touched <- logical(nrow(old))
  for (i in seq_len(nrow(cors))) {
    k <- old$UTC >= cors$from[i] & old$UTC <= cors$to[i]
    # Both ends are real minutes with a recording gap just outside them, so the
    # range is exactly one deployment and no minute of a neighbor is moved
    edge <- range(which(k))
    gap  <- function(j) j < 1 || j >= nrow(old) ||
      as.numeric(difftime(old$UTC[j + 1], old$UTC[j], units = 'mins')) > 30
    stopifnot(
      'range ends are not in the file' =
        old$UTC[edge[1]] == cors$from[i] && old$UTC[edge[2]] == cors$to[i],
      'range does not start and end at a recorder swap' = gap(edge[1] - 1) && gap(edge[2]),
      'ranges overlap'        = !any(touched & k),
      'wrong amount applied'  = max(abs(diff_db[k] - cors$add[i])) < 1e-10)
    touched <- touched | k
    cat(sprintf('  %s  %s to %s  %+.4f dB  %d minutes\n', cors$serial[i],
                format(cors$from[i], '%Y-%m-%d %H:%M'), format(cors$to[i], '%Y-%m-%d %H:%M'),
                cors$add[i], sum(k)))
  }
  stopifnot('a minute outside the ranges changed' = identical(new$RMS[!touched], old$RMS[!touched]))
  cat(sprintf('  unchanged: %d minutes; rows, columns and times identical (%d rows)\n',
              sum(!touched), nrow(old)))
}

daily <- function(d) {
  m <- tapply(d$RMS, format(d$UTC, '%Y-%m-%d'), median)
  data.frame(day = as.Date(names(m)), dB = as.vector(m))
}

# Median of the daily medians in the n days after `day` minus the n days before
step_at <- function(x, day, n = 14)
  median(x$dB[x$day > day & x$day <= day + n]) - median(x$dB[x$day < day & x$day >= day - n])


# =============================================================================-
# Run ----
# =============================================================================-

raw   <- lapply(c(ns01 = 'ns01', ns02 = 'ns02', cox01 = 'cox01'), function(b) readRDS(in_file(b)))
fixed <- list()
for (b in unique(corrections$site)) {
  cat(toupper(b), '\n')
  cors <- corrections[corrections$site == b, ]
  tmp  <- tempfile(tmpdir = 'data', fileext = '.rds')
  saveRDS(correct(raw[[b]], cors), tmp)
  fixed[[b]] <- readRDS(tmp)
  ok <- tryCatch({verify(raw[[b]], fixed[[b]], cors); TRUE}, error = function(e) {
    unlink(tmp); stop(e)})
  file.rename(tmp, out_file(b))
  cat(sprintf('  wrote %s  md5 %s\n', out_file(b), tools::md5sum(out_file(b))))
}

# The step at the 2022-02-07 swap, against how much NS02 moves over any other
# 14-day pair: an offset stands out of that range, ordinary weather does not
swap <- as.Date('2022-02-07')
d0 <- daily(raw$ns02); d1 <- daily(fixed$ns02)
days  <- seq(min(d1$day) + 14, max(d1$day) - 14, by = 'day')
usual <- vapply(days[abs(days - swap) > 14], function(s) step_at(d1, s), 0)
s0 <- step_at(d0, swap); s1 <- step_at(d1, swap)
cat(sprintf(paste0('NS02 step at the 2022-02-07 swap (14 days after minus before): %.2f dB before, ',
                   '%.2f dB after\n  usual |step| at other dates: median %.2f dB\n'),
            s0, s1, median(abs(usual))))
stopifnot('NS02 step was not removed' = abs(s1) < median(abs(usual)),
          'step should drop by 6.02 dB' = abs((s0 - s1) - 20 * log10(2)) < 1e-6)


# =============================================================================-
# Before/after plots ----
# =============================================================================-

cols <- c('Original' = '#eb6834', 'Corrected' = '#2a78d6')
win  <- as.Date(c('2021-10-01', '2022-03-01'))      # model window (src/config.R)

for (b in names(fixed)) {
  cors <- corrections[corrections$site == b, ]
  o <- daily(raw[[b]]); n <- daily(fixed[[b]])
  both <- rbind(cbind(o, version = 'Original'), cbind(n, version = 'Corrected'))
  both$version <- factor(both$version, names(cols))
  band <- data.frame(from = as.Date(cors$from), to = as.Date(cors$to),
                     lab = sprintf('%+.2f dB', cors$add))

  base <- list(
    geom_vline(xintercept = win, linetype = 'dashed', colour = 'grey50', linewidth = 0.4),
    scale_x_date(date_breaks = '2 months', date_labels = '%b %Y'),
    theme_minimal(base_size = 12),
    theme(panel.grid.minor = element_blank(), legend.position = 'top',
          legend.justification = 'left', plot.title.position = 'plot'))

  pa <- ggplot(both, aes(day, dB)) +
    geom_rect(data = band, aes(xmin = from, xmax = to, ymin = -Inf, ymax = Inf),
              inherit.aes = FALSE, fill = 'grey92') +
    geom_line(aes(colour = version), linewidth = 0.6) +
    geom_text(data = band, aes(x = from + (to - from) / 2, y = Inf, label = lab),
              inherit.aes = FALSE, vjust = 1.5, size = 3.8, colour = 'grey25') +
    scale_colour_manual(values = cols, name = NULL) + base +
    labs(x = NULL, y = 'Daily median noise (dB)',
         title = sprintf('%s noise, 60-400 Hz, before and after the correction', toupper(b)),
         subtitle = 'Shaded: corrected deployments. Dashed: model window, Oct 1 to Mar 1.')

  # What was changed, minute by minute
  delta <- data.frame(UTC = raw[[b]]$UTC, d = fixed[[b]]$RMS - raw[[b]]$RMS)
  delta <- delta[seq(1, nrow(delta), by = 30), ]
  pb <- ggplot(delta, aes(as.Date(UTC), d)) + geom_step(linewidth = 0.7, colour = 'grey25') +
    base + labs(x = NULL, y = 'Corrected minus\noriginal (dB)')

  # The recorder swap itself, 14 days each side, with the level on each side
  at <- as.Date(if (b == 'ns02') cors$from[2] else cors$from[1])
  z  <- both[abs(both$day - at) <= 14 & both$day != at, ]
  z$side <- z$day > at
  lev <- aggregate(dB ~ version + side, z, median)
  lev$x0 <- at + ifelse(lev$side, 1, -14); lev$x1 <- at + ifelse(lev$side, 14, -1)
  pc <- ggplot(z, aes(day, dB, colour = version)) +
    geom_vline(xintercept = at, colour = 'grey50', linewidth = 0.4) +
    geom_line(aes(group = interaction(version, side)), linewidth = 0.6) + geom_point(size = 1.8) +
    geom_segment(data = lev, aes(x = x0, xend = x1, y = dB, yend = dB), linewidth = 0.6,
                 linetype = 'dashed') +
    scale_colour_manual(values = cols, guide = 'none') +
    theme_minimal(base_size = 12) + theme(panel.grid.minor = element_blank(), plot.title.position = 'plot') +
    labs(x = NULL, y = 'Daily median noise (dB)',
         title = sprintf('Recorder swap %s, 14 days each side; dashes are medians', at))

  f <- sprintf('docs/figures/noise_correction_%s.png', b)
  dir.create(dirname(f), showWarnings = FALSE)
  ggsave(f, pa / pb / pc + plot_layout(heights = c(3, 1.2, 2.4)), width = 9, height = 9.5,
         dpi = 130, bg = 'white')
  cat('Wrote', f, '\n')
}
