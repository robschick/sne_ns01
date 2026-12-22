# =============================================================================
# check_noise_file.R — Preflight: was data/<buoy>.RData built from the noise
# file named in src/config.R, over exactly the configured window?
#
# 01_data.R stores noise as scale(RMS), so at every minute the noise file
# holds, the stored value must be an exact straight-line function of RMS. Data
# built from any other version of the file (e.g. before 00b_correctNoise.R)
# breaks the line. Exits non-zero on a mismatch. src/check_data_window.R checks
# the calls; this checks the noise.
#
# Usage:  Rscript src/check_noise_file.R --buoy=ns02
# =============================================================================
source('src/config.R')   # buoy, buoy_cfg, std, analysis_end, path.data, datai

nf  <- file.path('data', buoy_cfg$noise_file)
rms <- readRDS(nf)
rms <- rms[!(duplicated(rms$UTC) | duplicated(rms$UTC, fromLast = TRUE)), ]  # 01_data.R averages these
load(paste0(path.data, datai, '.RData'))   # data, noise

j   <- match(as.numeric(noise$UTC), as.numeric(rms$UTC)); ok <- !is.na(j)
x   <- rms$RMS[j[ok]]
off <- max(abs(residuals(lm(as.vector(noise$noise)[ok] ~ x))))

cat(sprintf('=== noise file: %s  md5=%s ===\n', nf, tools::md5sum(nf)))
cat(sprintf('minutes compared: %d of %d; largest mismatch: %.2g\n', sum(ok), nrow(noise), off))
cat(sprintf('noise window: %s to %s; calls: %d, last on %s\n',
            format(min(noise$UTC), '%Y-%m-%d %H:%M'), format(max(noise$UTC), '%Y-%m-%d %H:%M'),
            nrow(data), format(std + max(data$ts) * 60, '%Y-%m-%d %H:%M')))

if (mean(ok) < 0.9 || off > 1e-6)
  stop('data/', datai, '.RData was not built from ', nf, ' -- run 01_data.R for ', buoy)
if (abs(as.numeric(difftime(min(noise$UTC), std, units = 'mins'))) > 1 ||
    abs(as.numeric(difftime(max(noise$UTC), analysis_end, units = 'mins'))) > 1 ||
    max(data$ts) > as.numeric(difftime(analysis_end, std, units = 'mins')))
  stop('data/', datai, '.RData does not cover the configured window -- run 01_data.R for ', buoy)
cat('Noise file check: OK\n')
