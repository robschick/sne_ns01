# =============================================================================
# 07b_dielCheck.R — Raw hour-of-day check on the fitted daily harmonic.
#
# 05e_xbSplit.R shows NS02's fitted daily cycle peaking ~4-5 h earlier (UTC)
# than COX01/NS01. This script asks whether the raw calls show the same thing,
# using only data/<buoy>.RData (no fits):
#   a) call rate by UTC hour, relative to the buoy's mean rate
#   b) the same by month (is the shape stable through the season?)
#   c) cross-correlation of 10-min call counts between buoy pairs, lag +-12 h
#      (a clock offset would put the peak away from zero lag)
#
# Findings (2026-12-04): all three buoys call most ~20-04 UTC and least
# ~08-14 UTC. NS02 drops off right after ~01 UTC while NS01 stays high to
# ~07 UTC (second bump ~05-06 UTC), which a single 1-day sinusoid places at
# ~02 UTC. NS02's evening peak (18-23 UTC) holds every month. The
# cross-correlation is too weak (r < 0.05) to test for a clock offset.
# Caveat: noise has no missing minutes, so rates assume continuous recording.
#
# Usage:   Rscript 07b_dielCheck.R                         # writes fig/combined.final/diel_check.pdf
#          Rscript 07b_dielCheck.R --dir=fig/combined     # writes <dir>/diel_check.pdf
# =============================================================================

suppressPackageStartupMessages({ library(tidyverse); library(patchwork) })
std <- as.POSIXct('2021-10-01 00:00:00', tz = 'UTC')
buoys <- c(cox01 = 'COX01', ns01 = 'NS01', ns02 = 'NS02')
arg <- grep('^--dir=', commandArgs(trailingOnly = TRUE), value = TRUE)
dir <- if (length(arg)) sub('^--dir=', '', arg[1]) else 'fig/combined.final'
dir.create(dir, showWarnings = FALSE, recursive = TRUE)
out <- file.path(dir, 'diel_check.pdf')

ev <- list(); eff <- list()
for (b in names(buoys)) {
  e <- new.env(); load(sprintf('data/%s.RData', b), envir = e)
  ev[[b]]  <- data.frame(buoy = buoys[[b]], ts = e$data$ts)
  eff[[b]] <- data.frame(buoy = buoys[[b]], ts = e$noise$ts, rec = !is.na(e$noise$noise))
}
ev <- bind_rows(ev); eff <- bind_rows(eff)
cat('recorded share of minutes:\n'); print(eff %>% group_by(buoy) %>% summarise(rec = mean(rec)))

hr <- function(ts) floor((ts %% 1440) / 60)
mon <- function(ts) format(std + ts * 60, '%b')

# 1. rate by UTC hour, per recorded minute, relative to the buoy's mean rate
rate <- ev %>% count(buoy, hour = hr(ts), name = 'calls') %>%
  left_join(eff %>% filter(rec) %>% count(buoy, hour = hr(ts), name = 'mins'), by = c('buoy', 'hour')) %>%
  group_by(buoy) %>% mutate(rel = (calls / mins) / (sum(calls) / sum(mins))) %>% ungroup()
cat('\npeak / trough hour (UTC) of raw rate:\n')
print(rate %>% group_by(buoy) %>% summarise(peak = hour[which.max(rel)], trough = hour[which.min(rel)],
                                            max_rel = max(rel), min_rel = min(rel)))

# same, by month (is the shape stable through the season?)
rate_m <- ev %>% mutate(month = mon(ts)) %>% count(buoy, month, hour = hr(ts), name = 'calls') %>%
  left_join(eff %>% filter(rec) %>% mutate(month = mon(ts)) %>% count(buoy, month, hour = hr(ts), name = 'mins'),
            by = c('buoy', 'month', 'hour')) %>%
  group_by(buoy, month) %>% mutate(rel = (calls / mins) / (sum(calls) / sum(mins))) %>% ungroup() %>%
  mutate(month = factor(month, c('Oct', 'Nov', 'Dec', 'Jan', 'Feb')))
cat('\npeak hour (UTC) by month:\n')
print(rate_m %>% group_by(buoy, month) %>% summarise(peak = hour[which.max(rel)], .groups = 'drop') %>%
        pivot_wider(names_from = month, values_from = peak))

# 2. cross-correlation of 10-min counts, lag in hours (positive: second buoy later)
bin <- 10
grid <- seq(0, max(eff$ts), by = bin)
cnt <- function(B) tabulate(floor(ev$ts[ev$buoy == B] / bin) + 1, nbins = length(grid))
xc <- function(a, b) {
  r <- ccf(cnt(a), cnt(b), lag.max = 12 * 60 / bin, plot = FALSE)
  data.frame(pair = paste(a, 'vs', b), lag_h = -as.vector(r$lag) * bin / 60, r = as.vector(r$acf))
}
cc <- bind_rows(xc('NS01', 'NS02'), xc('COX01', 'NS01'), xc('COX01', 'NS02'))
cat('\ncross-correlation peak (lag h; + means second buoy later):\n')
print(cc %>% group_by(pair) %>% summarise(peak_lag_h = lag_h[which.max(r)], r_peak = max(r), r_at0 = r[lag_h == 0]))

g1 <- ggplot(rate, aes(hour + 0.5, rel, colour = buoy)) + geom_line() + geom_point(size = 1) +
  geom_hline(yintercept = 1, linetype = 'dashed') +
  scale_x_continuous(breaks = seq(0, 24, 6), limits = c(0, 24)) +
  labs(x = 'Hour of day (UTC)', y = 'Call rate / mean rate', colour = NULL) + theme_bw(base_size = 9)
g2 <- ggplot(rate_m, aes(hour + 0.5, rel, colour = buoy)) + geom_line() + facet_wrap(~month, nrow = 1) +
  geom_hline(yintercept = 1, linetype = 'dashed') + scale_x_continuous(breaks = c(0, 12, 24)) +
  labs(x = 'Hour of day (UTC)', y = 'Call rate / mean rate', colour = NULL) + theme_bw(base_size = 9)
g3 <- ggplot(cc, aes(lag_h, r)) + geom_line() + geom_vline(xintercept = 0, linetype = 'dashed') +
  facet_wrap(~pair, nrow = 1) + labs(x = 'Lag (h; + = second buoy later)', y = 'Cross-correlation, 10-min counts') +
  theme_bw(base_size = 9)
ggsave(out, g1 / g2 / g3 + plot_annotation(tag_levels = 'a', tag_suffix = ')'), width = 7.5, height = 8)
