# =============================================================================
# benchmark_answers_per_call.R — Add answers per call (alpha/eta) to an
# existing benchmark posterior_summary.csv from local Phase 2 chains.
#
# Why this exists: benchmark_summary.R computes answers_per_call per draw, but
# it must load every chain, and the cluster copies on /work were purged
# (Dec 2026). The laptop still has the chains in fit/ns01/benchmark/. This
# script loads each chain in its own R process, so memory peaks one file at a
# time. It keeps only alpha and eta, and appends the same summary columns
# benchmark_summary.R would write (mean, median, 95%/90% HPD; burn-in = first
# 1/3, as in the summary).
#
# Provenance guard: each chain's post-burn alpha mean must match the CSV's alpha
# row for that combo (to 1e-8). Otherwise the chain is not the one the CSV was
# built from, and the script stops without writing anything.
#
# Combos not in the CSV (e.g. rho60_sback020, the production setting) are
# summarised and printed but NOT added. The report's tables assume the
# 8-combo grid.
#
# Usage:   Rscript src/benchmark_answers_per_call.R
#          Rscript src/benchmark_answers_per_call.R --fit=<dir> --dir=<benchmark fig dir>
# Output:  <dir>/posterior_summary.csv rewritten with answers_per_call rows
#          (any existing ones replaced); a copy of the old file is kept as
#          posterior_summary.before_apc.csv
# =============================================================================

args <- commandArgs(trailingOnly = TRUE)

# ── Child mode: summarise one chain, write an .rds, exit ────────────────────
one <- grep('^--one=', args, value = TRUE)
if (length(one)) {
  suppressPackageStartupMessages(library(coda))
  f   <- sub('^--one=', '', one)
  out <- sub('^--out=', '', grep('^--out=', args, value = TRUE))
  e <- new.env(); load(f, envir = e)
  ps <- e$postSamples; rm(e); invisible(gc())
  n <- nrow(ps); p <- ncol(ps)              # last 3 columns: delta, alpha, eta
  pb <- ps[(floor(n / 3) + 1):n, , drop = FALSE]
  alpha <- pb[, p - 1]; eta <- pb[, p]
  apc <- alpha / eta
  hpd <- function(x, prob) HPDinterval(as.mcmc(x), prob = prob)[1:2]
  saveRDS(list(label = basename(dirname(f)), n = n, n_post = nrow(pb),
               alpha_mean = mean(alpha), eta_mean = mean(eta),
               apc = c(mean = mean(apc), median = median(apc),
                       lb95 = hpd(apc, 0.95)[1], ub95 = hpd(apc, 0.95)[2],
                       lb90 = hpd(apc, 0.90)[1], ub90 = hpd(apc, 0.90)[2])),
          out)
  quit(save = 'no')
}

# ── Parent mode ─────────────────────────────────────────────────────────────
get_arg <- function(key, default) {
  a <- grep(paste0('^--', key, '='), args, value = TRUE)
  if (length(a)) sub(paste0('^--', key, '='), '', a[1]) else default
}
fit_dir <- get_arg('fit', 'fit/ns01/benchmark')
fig_dir <- get_arg('dir', 'fig/ns01/benchmark')
csv     <- file.path(fig_dir, 'posterior_summary.csv')

post  <- read.csv(csv, stringsAsFactors = FALSE)
files <- Sys.glob(file.path(fit_dir, '*', 'phase2_fit.RData'))
stopifnot(length(files) > 0)
tmp <- tempfile('apc'); dir.create(tmp)

res <- lapply(files, function(f) {
  out <- file.path(tmp, paste0(basename(dirname(f)), '.rds'))
  t0 <- Sys.time()
  st <- system2('Rscript', c('src/benchmark_answers_per_call.R',
                             paste0('--one=', f), paste0('--out=', out)))
  if (st != 0 || !file.exists(out)) stop('failed on ', f)
  r <- readRDS(out)
  cat(sprintf('%-16s n=%d  alpha/eta mean %.3f  (%.0f s)\n', r$label, r$n,
              r$apc[['mean']], as.numeric(difftime(Sys.time(), t0, units = 'secs'))))
  r
})

csv_labels <- unique(post$label)
rows <- list(); extra <- list()
for (r in res) {
  if (!r$label %in% csv_labels) { extra[[r$label]] <- r; next }
  a <- post[post$label == r$label & post$parameter == 'alpha', ]
  if (abs(a$mean - r$alpha_mean) > 1e-8 || a$n_samples != r$n_post) {
    stop(sprintf('%s: chain does not match the CSV (alpha mean %.10f vs %.10f, n %d vs %d)',
                 r$label, r$alpha_mean, a$mean, r$n_post, a$n_samples))
  }
  new <- a
  new$parameter <- 'answers_per_call'
  for (k in names(r$apc)) new[[k]] <- r$apc[[k]]
  rows[[r$label]] <- new
}
missing <- setdiff(csv_labels, names(rows))
if (length(missing)) stop('no local chain for: ', paste(missing, collapse = ', '))

invisible(file.copy(csv, file.path(fig_dir, 'posterior_summary.before_apc.csv'), overwrite = TRUE))
post <- post[post$parameter != 'answers_per_call', ]
post <- rbind(post, do.call(rbind, rows))
post <- post[order(post$combo_id), ]   # stable: new row goes at the end of its combo block
write.csv(post, csv, row.names = FALSE)
cat('\nWrote', nrow(do.call(rbind, rows)), 'answers_per_call rows to', csv, '\n')

if (length(extra)) {
  cat('\nNot in the CSV (printed only):\n')
  for (r in extra) cat(sprintf('  %-16s alpha %.3f  eta %.3f  alpha/eta %.3f (95%% HPD %.3f-%.3f)  n=%d\n',
                               r$label, r$alpha_mean, r$eta_mean, r$apc[['mean']],
                               r$apc[['lb95']], r$apc[['ub95']], r$n))
}
