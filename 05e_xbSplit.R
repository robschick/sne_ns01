# =============================================================================
# 05e_xbSplit.R — Split the harmonic part of the log background intensity (X*B)
# into a slow seasonal part and a daily (diel) part, for all three buoys.
#
# 05_sumXB.R plots all harmonics as one series. Since the 1-day harmonic entered
# the design, the diel cycle shows up as a dense band, mostly at NS02, and it
# hides the multi-week pattern. This script draws the two parts separately:
#   a) week, 2-week, month and 2-month harmonics, plotted over the season
#   b) 1-day harmonic, plotted against hour of day (UTC)
#
# Reads the thinned posterior draws in out/anim/<buoy>_params.rds
# (10b_paramExport.R: 2,000 draws, final fits), so it runs on the laptop with no
# fit objects. Harmonic columns are named h<period-in-minutes>_{sin,cos}.
# Intervals are 95% HPD over those draws.
#
# Usage:   Rscript 05e_xbSplit.R
# Output:  fig/combined.final/XB_split_allbuoys.pdf (+ .csv of the plotted series)
# =============================================================================

suppressPackageStartupMessages({
  library(coda); library(tidyverse); library(patchwork)
})

buoys   <- c(cox01 = 'COX01', ns01 = 'NS01', ns02 = 'NS02')   # paper order, west to east
std     <- as.POSIXct('2021-10-01 00:00:00', tz = 'UTC')     # src/config.R std_str; ts = minutes since std
day_min <- 1440
out_dir <- 'fig/combined.final'

# Posterior mean and 95% HPD of draws %*% t(X): one column per row of X.
summarise_lin <- function(B, X) {
  M  <- B %*% t(X)
  ci <- t(apply(M, 2, function(x) HPDinterval(as.mcmc(x))[1:2]))
  data.frame(mean = colMeans(M), lb = ci[, 1], ub = ci[, 2])
}

# sin/cos design for the given periods (minutes), in the export's column order.
harm_design <- function(t, periods) {
  do.call(cbind, lapply(periods, function(p) cbind(sin(2 * pi * t / p), cos(2 * pi * t / p))))
}

slow <- list(); diel <- list()
for (b in names(buoys)) {
  p <- readRDS(file.path('out/anim', paste0(b, '_params.rds')))
  stopifnot(p$meta$buoy == b)

  hcols   <- grep('^h[0-9]+_sin$', names(p$draws), value = TRUE)
  periods <- as.numeric(sub('^h([0-9]+)_sin$', '\\1', hcols))
  stopifnot(day_min %in% periods)
  slow_p  <- periods[periods != day_min]
  cols_of <- function(ps) as.vector(rbind(paste0('h', ps, '_sin'), paste0('h', ps, '_cos')))

  # Harmonic origin is midnight of std (harm_start_time = 0), so t = ts.
  ts <- p$knots$ts
  slow[[b]] <- data.frame(buoy = buoys[[b]], UTC = std + ts * 60,
                          summarise_lin(as.matrix(p$draws[, cols_of(slow_p)]),
                                        harm_design(ts, slow_p)))

  m <- seq(0, day_min, by = 10)   # minutes after UTC midnight
  diel[[b]] <- data.frame(buoy = buoys[[b]], hour = m / 60,
                          summarise_lin(as.matrix(p$draws[, cols_of(day_min)]),
                                        harm_design(m, day_min)))
  cat(sprintf('%s: fit %s, burn %d of %d, %d draws; slow periods (d) %s\n',
              buoys[[b]], basename(p$meta$fit_file), p$meta$burn, p$meta$n_iter,
              nrow(p$draws), paste(slow_p / day_min, collapse = ', ')))
}

slow <- bind_rows(slow) %>% mutate(buoy = factor(buoy, buoys))
diel <- bind_rows(diel) %>% mutate(buoy = factor(buoy, buoys))

base <- function(g) {
  g + geom_hline(yintercept = 0, linetype = 'dashed') +
    geom_ribbon(aes(ymin = lb, ymax = ub), fill = 'lightsteelblue', alpha = 0.6) +
    geom_line(aes(y = mean)) +
    facet_wrap(~buoy, ncol = 1, strip.position = 'right') +
    theme_bw(base_size = 9)
}

p_slow <- base(ggplot(slow, aes(x = UTC))) +
  scale_x_datetime(date_breaks = '1 month', date_labels = '%b') +
  labs(x = NULL, y = 'Effect on log background rate')

p_diel <- base(ggplot(diel, aes(x = hour))) +
  scale_x_continuous(breaks = seq(0, 24, 6), limits = c(0, 24), expand = c(0, 0)) +
  labs(x = 'Hour of day (UTC)', y = NULL)

dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
ggsave(file.path(out_dir, 'XB_split_allbuoys.pdf'),
       p_slow + p_diel + plot_layout(widths = c(2.2, 1)) +
         plot_annotation(tag_levels = 'a', tag_suffix = ')'),
       width = 6.5, height = 4.5)   # print size (full text width): no scaling in LaTeX
write_csv(bind_rows(mutate(slow, part = 'seasonal', hour = NA),
                    mutate(diel, part = 'daily', UTC = NA)),
          file.path(out_dir, 'XB_split_allbuoys.csv'))

# Size of each part: range of the posterior-mean curve, on the log scale.
bind_rows(mutate(slow, part = 'seasonal'), mutate(diel, part = 'daily')) %>%
  group_by(buoy, part) %>%
  summarise(range = diff(range(mean)), .groups = 'drop') %>%
  pivot_wider(names_from = part, values_from = range) %>%
  print()
