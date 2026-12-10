# =============================================================================
# 66_parity.R: parity check for the deposit-format data stage (ticket #66)
#
# NOT SHIPPED: lives under extraction/, which is deleted before v1.0.
#
# Runs case2_sne/01_data.R per buoy on COPIES of the real deposit-format inputs
# in a temporary folder (HWC_DATA_DIR / HWC_OUT_BASE), then compares the rebuilt
# model input object (data, noise) with the legacy <legacy_dir>/<buoy>.RData:
# identical(), all.equal(), and the max absolute difference per numeric column.
# The legacy folder is only read.
#
# Usage (from the paper repo root):
#   Rscript extraction/66_parity.R <legacy_data_dir> [buoy ...]
#   e.g. Rscript extraction/66_parity.R ~/.../sne_ns01/data cox01 ns01 ns02
#
# Exit status 0 only if every buoy is identical().
# =============================================================================

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 1) stop('usage: Rscript extraction/66_parity.R <legacy_data_dir> [buoy ...]')
legacy <- normalizePath(args[1], mustWork = TRUE)
buoys <- if (length(args) > 1) args[-1] else c('cox01', 'ns01', 'ns02')

repo <- normalizePath('.')
stage_dir <- file.path(repo, 'case2_sne')
stopifnot(file.exists(file.path(stage_dir, '01_data.R')))

work <- file.path(tempdir(), 'hwc_parity66')
unlink(work, recursive = TRUE)
data_dir <- file.path(work, 'data')
dir.create(file.path(data_dir, 'release'), recursive = TRUE)
dir.create(file.path(data_dir, 'sst'))

# Copy (never link) the deposit inputs, so nothing can write into `legacy`.
sst_csv <- 'sst/2025-11-20_SNE_buoys_sst-data.csv'
inputs <- c('release/upcalls.parquet', sst_csv, paste0(buoys, '_rms_data.rds'))
ok <- file.copy(file.path(legacy, inputs), file.path(data_dir, inputs))
if (!all(ok)) stop('could not copy: ', paste(inputs[!ok], collapse = ', '))

Sys.setenv(HWC_DATA_DIR = data_dir, HWC_OUT_BASE = work)
Sys.unsetenv('BUOY')
rscript <- file.path(R.home('bin'), 'Rscript')

cat(sprintf('R %s | BLAS %s | LAPACK %s\n', getRversion(),
            extSoftVersion()[['BLAS']], La_library()))

load_pair <- function(f) { e <- new.env(); load(f, envir = e); list(data = e$data, noise = e$noise) }

max_abs <- function(a, b) {
  cols <- intersect(names(a), names(b))
  sapply(cols, function(k) {
    x <- a[[k]]; y <- b[[k]]
    if (inherits(x, c('POSIXct', 'Date'))) { x <- as.numeric(x); y <- as.numeric(y) }
    if (is.numeric(x) && length(x) == length(y)) max(abs(as.numeric(x) - as.numeric(y))) else NA_real_
  })
}

all_identical <- TRUE
for (b in buoys) {
  owd <- setwd(stage_dir)
  status <- system2(rscript, c('01_data.R', paste0('--buoy=', b)), stdout = FALSE)
  setwd(owd)
  if (status != 0) stop(sprintf('01_data.R --buoy=%s failed (exit %d)', b, status))

  new <- load_pair(file.path(data_dir, paste0(b, '.RData')))
  old <- load_pair(file.path(legacy, paste0(b, '.RData')))

  cat(sprintf('\n=== %s ===\n', toupper(b)))
  for (obj in c('data', 'noise')) {
    idn <- identical(new[[obj]], old[[obj]])
    ae <- all.equal(new[[obj]], old[[obj]], tolerance = 0)
    cat(sprintf('%-5s identical: %s\n', obj, idn))
    if (!idn) {
      cat('  all.equal(tol=0):', paste(ae, collapse = '\n    '), '\n')
      cat('  all.equal(default):', paste(all.equal(new[[obj]], old[[obj]]), collapse = '; '), '\n')
      d <- max_abs(new[[obj]], old[[obj]])
      cat('  max |diff| by column:\n'); print(signif(d, 3))
      all_identical <- FALSE
    }
  }
  cat(sprintf('md5 new %s | legacy %s\n',
              tools::md5sum(file.path(data_dir, paste0(b, '.RData'))),
              tools::md5sum(file.path(legacy, paste0(b, '.RData')))))
}

cat(sprintf('\nOVERALL: %s\n', if (all_identical) 'ALL IDENTICAL' else 'DIFFERENCES FOUND'))
quit(status = if (all_identical) 0 else 1)
