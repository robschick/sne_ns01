# =============================================================================
# benchmark_leakage.R — Signal leakage plotted against GP grid spacing.
#
# Two panels with one x-axis (sback, log2 scale) and one colour per GP range rho:
#   a) log delta estimate   b) alpha estimate
# Points are posterior means and bars are 95% HPD intervals. This shows how each
# estimate changes as the grid gets coarser, which the alpha-vs-delta
# scatter (signal_leakage.pdf, made by benchmark_summary.R) shows only implicitly.
#
# delta is the STORED value, log delta (same convention as 05d_paperTables.R),
# and is labeled that way.
#
# Reads only <dir>/posterior_summary.csv (written by benchmark_summary.R), so it
# runs on the laptop. The fit files with the W field are not needed.
#
# Usage:   Rscript src/benchmark_leakage.R                       # fig/ns01/benchmark
#          Rscript src/benchmark_leakage.R --dir=<benchmark dir>
# Output:  <dir>/signal_leakage_by_sback.pdf
# =============================================================================

suppressPackageStartupMessages({ library(tidyverse); library(patchwork) })

arg <- grep('^--dir=', commandArgs(trailingOnly = TRUE), value = TRUE)
dir <- if (length(arg)) sub('^--dir=', '', arg[1]) else 'fig/ns01/benchmark'

post <- read.csv(file.path(dir, 'posterior_summary.csv'))
stopifnot(all(c('rho', 'sback', 'parameter', 'mean', 'lb95', 'ub95') %in% names(post)),
          all(c('alpha', 'delta') %in% post$parameter))

rho_levels <- sort(unique(post$rho))
d <- post %>%
  filter(parameter %in% c('alpha', 'delta')) %>%
  mutate(rho = factor(paste(rho, 'min'), paste(rho_levels, 'min')))

pal   <- setNames(c('#1b9e77', '#7570b3', '#d95f02', '#e7298a')[seq_along(rho_levels)],
                  levels(d$rho))
dodge <- position_dodge(width = 0.06)   # on the log2 axis; separates the shared 30/60-min points

panel <- function(par, ylab) {
  ggplot(filter(d, parameter == par), aes(sback, mean, colour = rho)) +
    geom_line(position = dodge) +
    geom_pointrange(aes(ymin = lb95, ymax = ub95), size = 0.25, position = dodge) +
    scale_x_continuous(trans = 'log2', breaks = sort(unique(d$sback))) +
    scale_colour_manual(values = pal) +
    labs(x = 'GP grid spacing (sback, min)', y = ylab, colour = expression('GP range ' * rho)) +
    theme_bw(base_size = 9)
}

# With ggplot2 4.0.2 + patchwork 1.3.1, `&` prints a harmless warning,
# "annotation$theme is not a valid theme". The figure is unaffected.
p <- (panel('delta', expression(log ~ delta ~ 'estimate')) +
        panel('alpha', expression(alpha ~ 'estimate')) +
        plot_layout(guides = 'collect') +
        plot_annotation(tag_levels = 'a', tag_suffix = ')')) &
  theme(legend.position = 'bottom')

out <- file.path(dir, 'signal_leakage_by_sback.pdf')
ggsave(out, p, width = 6.5, height = 3.2)   # print size (full text width)
cat('Saved', out, '\n')

d %>% select(parameter, rho, sback, mean, lb95, ub95) %>%
  arrange(parameter, rho, sback) %>%
  mutate(across(c(mean, lb95, ub95), ~ round(.x, 3))) %>%
  print(row.names = FALSE)
