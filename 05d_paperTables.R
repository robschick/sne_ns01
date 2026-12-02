# =============================================================================
# 05d_paperTables.R — Paper-ready Tables 2 and 3 from the combined summaries.
#
# 05_sumCombined.R writes the cross-buoy tables with columns NS01, NS02, COX01
# and every harmonic row. The paper wants COX01, NS01, NS02 (west to east),
# only the covariate and self-excitation rows in Table 2 (harmonics are in
# Fig 3), thousands separators in Table 3, and LaTeX minus signs. This script
# reformats the CSVs; it computes nothing new, so the numbers are exactly
# 05_sumCombined.R's.
#
# delta is the STORED value, i.e. log delta, and is labeled that way. The talk
# tables (18_paramTable.R) report exp(delta).
#
# Reads only CSVs, so it runs on the laptop after fig/combined/ is pulled.
#
# Usage:   Rscript 05d_paperTables.R               # reads fig/combined/
#          Rscript 05d_paperTables.R --dir=fig/combined.final
# Input:   <dir>/combined_coeffs.csv, <dir>/combined_counts.csv
# Output:  <dir>/paper_table2_coeffs.tex, <dir>/paper_table3_counts.tex
#          (bare tabular; caption and label live in the manuscript)
# =============================================================================

arg <- grep('^--dir=', commandArgs(trailingOnly = TRUE), value = TRUE)
dir <- if (length(arg)) sub('^--dir=', '', arg[1]) else 'fig/combined'

buoys <- c('COX01', 'NS01', 'NS02')   # paper order, west to east

coefs  <- read.csv(file.path(dir, 'combined_coeffs.csv'), check.names = FALSE)
counts <- read.csv(file.path(dir, 'combined_counts.csv'), check.names = FALSE)
stopifnot(all(buoys %in% names(coefs)), all(buoys %in% names(counts)))

# CSV row name -> LaTeX row label, in table order
coef_rows <- c('Noise'              = 'Noise',
               'SST'                = 'SST',
               'alpha (excitement)' = '$\\alpha$ (excitement)',
               'delta (GP scale)'   = '$\\log\\delta$ (GP scale)',
               'eta (decay)'        = '$\\eta$ (decay)')
count_rows <- c('Observed'                  = 'Observed',
                'Total'                     = 'Total',
                'Background'                = 'Background',
                'Counter (self-excitement)' = 'Counter (self-excitement)')

pick <- function(tbl, key, rows) {
  i <- match(names(rows), tbl[[key]])
  if (anyNA(i)) stop('missing rows in ', key, ': ',
                     paste(names(rows)[is.na(i)], collapse = ', '))
  as.matrix(tbl[i, buoys])
}

# Cell formatting: LaTeX minus and significance star; comma thousands
latex_num <- function(x) gsub('\\*', '$^*$', gsub('-', '$-$', x))
commas    <- function(x) gsub('(\\d)(\\d{3})(?!\\d)', '\\1,\\2', x, perl = TRUE)

write_tabular <- function(cells, labels, head, file) {
  body <- paste0(labels, ' & ', apply(cells, 1, paste, collapse = ' & '), ' \\\\')
  writeLines(c('\\begin{tabular}{llll}', '\\hline',
               paste(head, '&', paste(buoys, collapse = ' & '), '\\\\'),
               '\\hline', body, '\\hline', '\\end{tabular}'), file)
  cat('Wrote', file, '\n')
}

write_tabular(latex_num(pick(coefs, 'param', coef_rows)), coef_rows,
              'Parameter', file.path(dir, 'paper_table2_coeffs.tex'))
write_tabular(commas(pick(counts, 'Component', count_rows)), count_rows,
              'Component', file.path(dir, 'paper_table3_counts.tex'))
