# noise_metadata_check.R: compare Manta settings across the 12 SoundTrap
# deployments (4 at each of NS01, NS02, COX01). Read-only.
#
# Usage:  Rscript noise_metadata_check.R
#
# Table 1: settings in the Excel metadata files (what was set up).
# Table 2: settings stored in every daily Manta netCDF file (what was used),
#          with the dates covered. Needs `ncdump` (brew install netcdf).
suppressMessages({library(readxl); library(parallel)})
options(width = 200)
root <- path.expand('~/Documents/_research/rrr/hawkes_kp/data/noise/NEFSC')
keep <- c(volt = 'MaxInputVoltage_V_0toPeak', bits = 'ADCBits')

# --- 1. Excel metadata ------------------------------------------------------
xl <- list.files(file.path(root, 'MANTA_Metadata'), '^NEFSC.*\\.xlsx$', full.names = TRUE)
t1 <- do.call(rbind, lapply(xl, function(f) {
  sh <- lapply(excel_sheets(f), function(s)
    suppressMessages(as.data.frame(read_excel(f, sheet = s, col_types = 'text'))))
  m <- Filter(function(d) 'ADCBits' %in% names(d), sh)[[1]][1, ]
  k <- Filter(function(d) 'RecorderGain_dB' %in% names(d), sh)[[1]]
  sens <- unique(round(as.numeric(k[[grep('^AnalogSens', names(k))]]), 1))
  data.frame(deployment = sub('NEFSC_MARI_', '', m$DeploymentID), serial = m$RecorderSerialNumber,
             rate = m$SamplingRate, sensitivity = paste(sens, collapse = ','),
             volt = m[[keep['volt']]], bits = m[[keep['bits']]])
}))
t1$site <- sub('.*_', '', t1$deployment)
t1 <- t1[order(t1$site, t1$deployment), c('site', 'deployment', 'serial', 'rate', 'sensitivity', 'volt', 'bits')]
flag <- function(d) ifelse(d$volt != '1' | d$bits != '16', '<-- differs', '')
t1$note <- flag(t1)
cat('\n1. Excel metadata (what was set up)\n'); print(t1, row.names = FALSE)

# --- 2. Settings stored in Manta's daily output ------------------------------
nc <- list.files(file.path(root, 'data'), '\\.nc$', recursive = TRUE, full.names = TRUE)
val <- function(x, v) trimws(gsub('[;"]', '', sub('.*=', '', grep(paste0('^ ', v, ' ='), x, value = TRUE)[1])))
r <- mclapply(nc, function(f) {
  x <- system2('ncdump', c('-v', paste(c(keep, 'RecorderSerialNumber', 'Day'), collapse = ','), shQuote(f)),
               stdout = TRUE, stderr = FALSE)
  data.frame(site = sub('.*/data/([^/]+)/.*', '\\1', f),
             folder = sub('.*NEFSC_MARI_(\\d+)_.*_Processed.*', '\\1', dirname(f)),
             serial = val(x, 'RecorderSerialNumber'), day = val(x, 'Day'),
             volt = val(x, keep['volt']), bits = val(x, keep['bits']))
}, mc.cores = 6)
bad <- !vapply(r, is.data.frame, logical(1))
if (any(bad)) cat('\nUnreadable netCDF files:', sum(bad), '\n')
r <- do.call(rbind, r[!bad])
g <- split(r, r[c('site', 'folder', 'serial', 'volt', 'bits')], drop = TRUE)
t2 <- do.call(rbind, lapply(g, function(d) data.frame(d[1, c('site', 'folder', 'serial', 'volt', 'bits')],
  files = nrow(d), first_day = min(d$day), last_day = max(d$day))))
t2 <- t2[order(t2$site, t2$folder, t2$first_day), ]
t2$note <- flag(t2)
cat('\n2. Manta output files (what was used); days are as Manta stamped them\n')
print(t2, row.names = FALSE)

csv <- list.files(file.path(root, 'data'), '\\.csv$', recursive = TRUE, full.names = TRUE)
cat('\nDaily CSV files (what the RDS files are built from):', length(csv),
    '| netCDF files checked:', nrow(r), '\n')
