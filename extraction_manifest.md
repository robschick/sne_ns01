# Extraction manifest: case2_sne → hawkes-whale-calls

This records every file copied from this repo into `robschick/hawkes-whale-calls` `case2_sne/`, its source path, and each edit made, plus the verification results. Spec: #61. Assembled from the per-ticket fragments in `extraction/` on `integration/case2-sne` at `66fcc67`.

The per-ticket fragments and the parity script were removed from the paper repo after the #70 check; the parity script is kept here as `extraction_66_parity.R`.

## Verification results

- **Tables 2–3 (#70): PASSED 2026-12-10.** Cluster job 63631725 (R 4.1.1) ran the paper repo's `05_sumCombined.R` + `05d_paperTables.R` on the final fits (COX01 100k/75k burn-in, from `/hpc/group/schicklab/sne_ns01/fit/cox01`; NS01 and NS02 150k/100k burn-in, from `/work/rss10/sne_ns01/fit`), with `num/` and the model inputs from `sne_dev`. MD5s 2c70bae2aa05d64ea15876895f32547c (Table 2) and a68f3751f5055756eefee0ffa4c4a629 (Table 3) are byte-identical to the manuscript versions.
- **OpenMP:** left in place. The Tables 2–3 check reads existing fits and never recompiles the sampler, so it can't test removing OpenMP.
- **Data-stage parity:** NS01 and NS02 byte-identical (laptop). COX01 event times identical; z-scored noise/SST differ by at most 4.2e-13 because the legacy object was built on x86_64 (80-bit long double in `sd()`/`scale()`), confirmed by emulation on the laptop. The cluster rerun was skipped: `arrow` won't install on the cluster's R 4.1.1.
- **Environment record:** filled in on the cluster on 2026-12-10 (hawkes-whale-calls PR #2). Every package was installed before the fits.
- `extraction/` was deleted from the paper repo (hawkes-whale-calls PR #3); the parity script is kept here as `extraction_66_parity.R`.

## Open items

- Q-Q dispersion table (08_qqDispersion): keep only if the paper uses it.
- Noise band and processing: still undocumented (TODO in the data dictionary and README).
- Fig 5: the data version (5- vs 7-month) is to be confirmed against the 5-month rerun (week of 2026-12-14).
- Ask the co-author for approval to redistribute the call and noise data (DATA_ACCESS.md).
- Tag v1.0 at submission; mint the Zenodo DOI.

---

## Extraction manifest: ticket #71 (scaffold, config, sim stage, data stage, helpers)

Source: robschick/sne_ns01 @ master `ada60fb`. Paths in the paper repo are
relative to its root; source paths are relative to the sne_ns01 root. The
verbatim copies were committed first ("copy shared helpers and data stage
verbatim"), so `git diff <that commit> -- <file>` shows every edit below.

## Copied files

| Paper repo file | Source | Edits |
|---|---|---|
| `case2_sne/src/config.R` | `src/config.R` | see below |
| `case2_sne/src/design.R` | `src/design.R` | header comment: "13 columns on COX01" -> "13 columns for every buoy" (story 54) |
| `case2_sne/src/RFtns.R` | `src/RFtns.R` | none (verbatim) |
| `case2_sne/src/RcppFtns.cpp` | `src/RcppFtns.cpp` | none (verbatim). Copied here because the sim stage needs `compLam0`/`comph`. The `sampleBranching` seed edit (fit, #62) and the OpenMP include/plugin removal (#70) are NOT done yet |
| `case2_sne/src/check_data_window.R` | `src/check_data_window.R` | header comment: dropped the Aug-2026 cluster-incident narrative and the `aci_fit.sh` reference; kept the purpose in generic terms. Code unchanged |
| `case2_sne/01_data.R` | `01_data.R` | see below |

## New files (not copied)

| File | Purpose |
|---|---|
| `README.md` | top-level README (stub; case-study map, quick start, install, compiler setup per platform, license) |
| `LICENSE` | MIT (code), with a pointer to the data license |
| `LICENSE-data` | CC BY 4.0 notice for shipped data |
| `CITATION.cff` | manuscript authors, from `manuscripts/schick_etal_hawkes_SNE/manuscript_modular/preamble/authors.tex` (the "CCS Crew??" placeholder author is omitted until resolved) |
| `install.R` | pins R 4.5.3 (stops on a different minor version unless `HWC_ALLOW_R_VERSION=1`); installs from PPM snapshot 2026-12-01: Rcpp, RcppArmadillo, tidyverse, readr, vctrs, arrow, coda, batchmeans, xtable, patchwork. foreach/doParallel deliberately left out (loaded but unused) |
| `case1_dcl_de/README.md`, `case3_st_hawkes/README.md` | placeholders |
| `case2_sne/README.md` | stub: stages so far, smoke test, path overrides |
| `case2_sne/.gitignore` | ignores data/ and all stage output folders |
| `case2_sne/00_simulate.R` | new sim stage (below) |
| `case2_sne/smoke_test.R` | the shipped test (below) |

## `src/config.R` edits

1. Header: notes the `sim` buoy. Whitelist (`:29` in source) gains `"sim"`.
2. `buoy_settings` per buoy now carries the deposit inputs and the window and chain length:
   - `call_file` `ns_0x_all.rds` -> `release/upcalls.parquet` plus new `site` (`NS01`/`NS02`/`COX01`) to select rows.
   - `noise_file` unchanged names (`<buoy>_rms_data.rds`, read from the data folder root).
   - new `sst_file` (was hardcoded in `01_data.R:101`): `sst/2025-11-20_SNE_buoys_sst-data.csv`.
   - new `window_start`/`window_end` (were the global `std_str`/`analysis_end`, `:73-80`): all three real buoys 2021-10-01 to 2022-03-01.
   - new `niters`: NS01 150000, NS02 150000, COX01 100000, so a default run is the final fit as one straight chain and passes the burn guard. `niters_lgcp` (`:161`) now reads `buoy_cfg$niters`.
   - burn comments trimmed to the final settings (resume/spline-250k history removed).
   - new `sim` entry: `sim/upcalls.parquet`, site `SIM`, `sim/sim_rms_data.rds`, `sim/sim_sst-data.csv`, `sst_col = "SIM"`, deploy_time 2021-09-30 00:00, window 2021-10-01 to 2021-10-15 (14 d), niters 3000, burn 1000.
3. Analysis window section: `std`/`analysis_end` come from `buoy_cfg`; stale comments removed ("Oct 1 2021 – Apr 30 2022", "labeled UTC but actually EST", COX01 provenance doc and 7-month history). Timestamps are stated as true UTC. `harm_start_time` still derives from `std`.
4. Grid comment (story 54): the "alpha posterior has plateaued at sback = 60" justification replaced by a statement of the production setting (sback 20, rho 60, effective range 180 min). Values unchanged.
5. Harmonic comment: 7-month cycle counts replaced with 5-month counts (~151, ~21.6, ~10.8, ~5, ~2.5) and a note that `sim` uses the same 13 columns.
6. Seasonal spline: rationale paragraph referencing unshipped docs/tags replaced with "ALL FALSE is the production state"; `sim = FALSE` added; "+ archive" dropped from the namespace comment; `'pspline' (Phase 4 fallback)` comment -> "only 'ns' is implemented". Logic unchanged.
7. Paths: the three-tier fit-location fallback (`hpc_base` `/work/...`, `hpc_archive_base` `/hpc/group/...`, `fit_base`/`path_base` selection, `:178-228`) removed. New: `local_base = normalizePath('.')` (run from `case2_sne/`), env overrides `HWC_DATA_DIR` (data folder), `HWC_OUT_BASE` (base for fit/loglik/lam/rtct/num/fig), `HWC_FIT_BASE` (fit/ only; default `HWC_OUT_BASE`). `path_base` kept as an alias of the fit base for the benchmark scripts. All `path.*` names unchanged. `path.data` now honors `HWC_DATA_DIR`.

## `01_data.R` edits

1. Dropped `library(Rcpp); library(RcppArmadillo)`, `source('src/RFtns.R')` and `sourceCpp('src/RcppFtns.cpp')` (unused here; they forced a C++ compile).
2. Comment "labeled UTC but actually EST" -> inputs are deposit format and times are UTC.
3. Calls: `readRDS(data/<call_file>)` -> `arrow::read_parquet(path.data/<call_file>)` filtered to `site`. `ts` is rebuilt from `time_base_utc + start_time_s/end_time_s` with the legacy recipe (origin = site's first upcall start; per-deployment difftimes with automatic units, combined with `vctrs::vec_c`; midpoint in minutes). The release column `ts_min` is not used (it differs from legacy `ts` by up to ~4e-9 min). Verified identical() to legacy `ts` for all three sites (29,663 / 38,324 / 10,377 rows).
4. Noise and SST read from `path.data` (`noise_file`, `sst_file` from config) instead of hardcoded `data/...`.
5. Output saved to `paste0(path.data, datai, '.RData')` instead of `'data/'`. Object contract unchanged.
6. Raw-range comment: verification hint now refers to `call_start`/`call_end`.
7. Removed dead commented code: the "Check if there are missing data in noise" block (`:118-131`) and the NOPP-2009 noise plot block (`:169-193`).

Laptop spot check (not the #66 verification): with the sne_ns01 inputs, the new stage gives `ns01.RData` objects identical() to the current `data/ns01.RData` (data and noise). For COX01, `data` is identical; `noise$noise` and `noise$sst` differ from `data/cox01.RData` by at most 4e-13 (all.equal TRUE), presumably because that file was built in a different R/BLAS environment. #66 should run its parity check where the legacy files were built.

## `00_simulate.R` (new; adapted from WhaleCallHawkes `schannel/sim/dataLGCPSE.R`)

- Writes `sim/upcalls.parquet` (deposit upcall schema; site `SIM`, source_file `SIMULATED_NOT-FOR-INFERENCE`), `sim/sim_rms_data.rds` (UTC, day, maru_id, RMS), `sim/sim_sst-data.csv` (date, SIM), and `sim/sim_truth.rds` (true values, W, lam0m, branching).
- Same model as the fit: `lam0 = exp(X beta + exp(delta) W)`, W ~ GP with unit-variance exponential covariance, rho = 60, sback = 20; design via `build_design_matrix(knts, noiseVar, sstVar, design_cfg())` (13 columns). Hawkes part via `simulateHawkes()` in `src/RFtns.R`. Delta parameterization confirmed against the fit: delta is the log GP sd (`RcppFtns.cpp` `fitLGCPSE` uses `exp(delta)*Wm`; post-fit stages apply `exp(delta)`).
- True values rounded from NS01 posterior means (150k, burn 100k): beta = (-6.5, -1.5, -1.8, 0.2, 0.2, 0.4, 0.0, 0.3, 0.1, 0.1, 0.0, -0.2, -0.9), delta 0.6, alpha 0.22, eta 0.39. **Deviation:** the intercept is -6.5, not the NS01 -7.8, to give a few hundred calls in 14 days (seed 314 gives 677: 318 background, 359 offspring).
- Changes from the WCH simulator: synthetic AR(1) noise (phi 0.995, mean 100 dB, sd 3 dB, with a 15-min gap before the window to exercise gap filling) instead of NOPP noise; smooth seasonal SST curve; NS01 true values; `set.seed(314)`; covariates scaled as the data and fit stages scale them; deposit-format output instead of `.RData`; a first call placed at the deployment start (pre-window, dropped by the data stage) so the call-time origin coincides with `deploy_time`.

## `smoke_test.R` (new)

Runs `00_simulate.R`, `01_data.R`, `src/check_data_window.R` with `--buoy=sim` via `Rscript`, outputs to a temp folder through `HWC_DATA_DIR`/`HWC_OUT_BASE` (`HWC_SMOKE_KEEP=<dir>` keeps them). Asserts only on outputs: deposit files and columns, not-for-inference labeling, model input object structure (data: ts/Channel sorted in window; noise: contract columns, 20,161-row 1-min grid, 1-col matrix, no NA). Later tickets append stages.

---

## Extraction manifest: ticket #62 (fit stage on sim, seed 314, burn-in guard)

Source: robschick/sne_ns01 @ master `ada60fb`. The verbatim copies were
committed first ("copy fit stage and fit loader verbatim"), so
`git diff <that commit> -- <file>` shows every edit below.

## Copied files

| Paper repo file | Source | Edits |
|---|---|---|
| `case2_sne/02_fitLGCPSE.R` | `02_fitLGCPSE.R` | see below |
| `case2_sne/src/load_fit.R` | `src/load_fit.R` | none (verbatim). Not run by the smoke test until the post-fit stages land (#63) |

## Edited files (copied earlier by #71)

| File | Edit |
|---|---|
| `case2_sne/src/RcppFtns.cpp` | `sampleBranching`: replaced `std::random_device rd; std::mt19937 gen(rd());` with `std::mt19937 gen((uint32_t) std::floor(R::unif_rand() * 4294967296.0));` plus a two-line comment. The per-call seed is now drawn from R's RNG, so `set.seed(314)` makes the fit reproducible (all other C++ draws, arma `randn`/`randu`/`randg`, already use R's RNG under RcppArmadillo). Changes the draws relative to the published fits, which had no seed. `sampleBranchingTrunc` (unused) left verbatim |
| `case2_sne/smoke_test.R` | appends the fit stage (below) |
| `case2_sne/README.md` | fit row in the stage table; smoke-test runtime; new "Fit settings" section (per-buoy niters/burn, FIT_NITERS, FIT_RESUME as a walltime workaround, seed 314, published fits unseeded) |

## `02_fitLGCPSE.R` edits

1. `library(foreach)` dropped (unused; not in install.R).
2. Burn-in guard moved from after the GP set-up (`:115-122`) to right after `fiti` is set, before the data load and the C++ compile, so a mis-set run stops in about 1 s. Message now: `niters (N) <= burn for <buoy> (B); set FIT_NITERS above the burn-in (or lower burn for <buoy> in src/config.R)`. The stale comment "(NS01 burns 100000 > niters_lgcp)" removed (story 54; niters now per buoy in config).
3. `set.seed(314)` added after the guard, before the first random draw (`beta = rnorm(p)`), with a comment that the published fits had no seed.
4. Removed the commented-out old `Xm = cbind(...)` block (`:44-53`; stale 6 h 27 min offset and 1/2/4-month periods contradict the current design).
5. Resume comment: the `sbatch --export=... aci_fit.sh` example replaced by `FIT_RESUME=true FIT_NITERS=150000 Rscript 02_fitLGCPSE.R --buoy=ns01`; labeled a walltime workaround; notes that a resumed chain does not give the same draws as one straight seeded run (the seed is reset at the start of each run).
6. Removed the debug comment `# i = 2; outers = seq(0, 2000, by = 100); adaptInterval = 50` (`:140`).
7. Removed the archive mirror to `hpc_archive_base` (`:182-193`, named `/work/rss10/` and the lab share; the variable no longer exists in config).

Everything else (iteration loop, 1,000-iteration checkpoints, saved objects, FIT_NITERS/FIT_RESUME handling) is unchanged.

## `smoke_test.R` additions

- Runs `02_fitLGCPSE.R --buoy=sim` with FIT_NITERS unset (sim default 3,000 iterations, burn 1,000). Checks: `fit/sim/simLGCPSE.RData` exists; `postSamples` is 3000 x 16; all draws finite; alpha and eta > 0 after burn-in; `postWm` 3,000 rows, finite; `postBranching` 3000 x n with parents in 0..n-1.
- Burn-in guard: `FIT_NITERS=1000` (= burn) exits non-zero, output names FIT_NITERS, and returns in under 10 s.
- Reproducibility: a second fit to `HWC_FIT_BASE=<work>/refit` gives `identical()` `postSamples` and `postBranching`. Verified that this check FAILS with the unedited `sampleBranching` (set.seed alone is not enough).
- Laptop (R 4.5.3, Apple Silicon): each sim fit about 30 s; the whole smoke test about 85 s.

---

## Extraction manifest: ticket #63 (post-fit stages on sim)

Source: robschick/sne_ns01 @ master `ada60fb`. The verbatim copies were
committed first ("copy post-fit stages verbatim from sne_ns01"), so
`git diff <that commit> -- <file>` shows every edit below.

## Copied files

| Paper repo file | Source | Edits |
|---|---|---|
| `case2_sne/03_loglikLGCPSE.R` | `03_loglikLGCPSE.R` | 1, 2, 3 |
| `case2_sne/04_lamLGCPSE.R` | `04_lamLGCPSE.R` | 1, 2 |
| `case2_sne/04_numLGCPSE.R` | `04_numLGCPSE.R` | 1, 2 |
| `case2_sne/04_rtctLGCPSE.R` | `04_rtctLGCPSE.R` | 1, 2, 4 |

Not copied: `03_sumLoglik.R` (the burn-in trace) and the other `05_*`
summaries belong to #64.

## Stage edits

1. `library(foreach); library(doParallel)` dropped (unused; not in install.R).
2. `set.seed(314)` added after `source('src/config.R')`, with a comment that
   the stage draws no random numbers, so the seed changes nothing (spec: seed
   at the start of each post-fit stage). Verified: loglik, lam, num and rtct
   call only deterministic R and C++ code.
3. `LL_BURN` parsing: `as.integer()` on a non-numeric value used to give `NA`
   plus a coercion warning, then a cryptic failure in `load_fit.R`. Now stops
   at once with `LL_BURN="<value>" is not a whole number`.
4. Stale comments: the two `sbatch --export=ALL,BUOY=ns02,... aci_rtct.sh`
   examples (cluster job script not shipped) replaced by
   `RTCT_THIN=25000 Rscript 04_rtctLGCPSE.R --buoy=ns02` and
   `RTCT_RESUME=true Rscript 04_rtctLGCPSE.R --buoy=ns02`; "the 14-day
   walltime" -> "a 14-day walltime"; resume labeled a walltime workaround.

Everything else (output file names, including `lam/<b>/LGCPSE_lam.RData`
with no buoy prefix and `num/<b>/<b>LGCPSEnum.RData` with no underscore; the
2,000-point intensity grid; the 1,000-draw thinning in num; RTCT_THIN and
RTCT_RESUME handling; the commented-out resume lines) is unchanged.

## Edited files (copied earlier)

| File | Edit |
|---|---|
| `case2_sne/src/load_fit.R` (#62, verbatim until now) | Burn-in guards. (a) New check before any file is read: `burn` must be one whole number >= 0, else `burn-in "<value>" is not a whole number >= 0; set burn for <buoy> in src/config.R (the loglik stage also takes LL_BURN)`. (b) The existing "no posterior draws left" guard now appends the same hint, so the message says which setting to change. Guard (b) still runs after the fit file is loaded (the chain length is only known then); for the 10-15 GB real fits that load takes minutes, but it is still before the C++ compile and the per-draw loops |
| `case2_sne/smoke_test.R` | appends the post-fit block (below) |
| `case2_sne/README.md` | stage-table rows for loglik, intensity, expected counts and RTC; smoke-test runtime; new "Post-fit settings" section (burn-in guard, seed, LL_BURN, RTCT_THIN, RTCT_RESUME) |

## `smoke_test.R` additions

All on `sim` after the fit block (3,000 iterations, burn-in 1,000 -> 2,000
draws), each stage run as `Rscript <stage> --buoy=sim`:

- loglik: `loglik/sim/simLGCPSE_loglik.RData` exists; `postLogLik` has 2,000
  finite values.
- Burn-in guard (via the loglik stage): `LL_BURN=3000` exits non-zero, the
  message names LL_BURN and src/config.R, and it returns in under 10 s;
  `LL_BURN=abc` exits non-zero with a message naming LL_BURN.
- Intensity: `lam/sim/LGCPSE_lam.RData` exists; `tsnew` is 2,000 points over
  the range of the event times; `postBack`, `postSE`, `postLam` are each
  2000 x 3, finite, >= 0, with ordered 2.5/50/97.5% quantiles.
- Expected counts: `num/sim/simLGCPSEnum.RData` exists; `postNum` is 1000 x 2,
  finite and > 0; posterior median total within 25% of the observed count.
- RTC: `rtct/sim/simLGCPSE_rtct.RData` exists; `postCompen` is n x 6, finite,
  >= 0; saved `ts` equals the event times; the median compensator is
  nondecreasing; at the last event it is within 25% of n.

Laptop runtimes (R 4.5.3, Apple Silicon, 677 sim events; full smoke test 327 s, 48 checks; 391 s, 58 checks after merging #65): loglik about
14 s, intensity about 220 s, expected counts about 9 s, RTC about 86 s. The
intensity stage dominates: `compLamt` recomputes the full background vector
(about 1,000 knots x 13 columns) for every draw at each of the 2,000 grid
points. The stage has no thinning option, and none was added (verbatim
policy).

---

## Extraction manifest: ticket #64 (summaries: Tables 2-3, Figs 3, 4, 6)

Source: robschick/sne_ns01 @ master `ada60fb`. The verbatim copies were
committed first ("copy summary stages verbatim from sne_ns01"), so
`git diff <that commit> -- <file>` shows every edit below.

## Copied files

| Paper repo file | Source | Paper output | Edits |
|---|---|---|---|
| `case2_sne/03_sumLoglik.R` | `03_sumLoglik.R` | none (burn-in trace for the loglik stage; `src/config.R` cites it) | none |
| `case2_sne/05_sumXB.R` | `05_sumXB.R` | Fig 3a-c (`fig/<b>/XB.pdf`) | none |
| `case2_sne/05_sumLam.R` | `05_sumLam.R` | Fig 4a-c (`fig/<b>/LamTotalRug.pdf`) | none |
| `case2_sne/05_sumCombined.R` | `05_sumCombined.R` | Tables 2-3 CSVs | 1, 2, 3 |
| `case2_sne/05d_paperTables.R` | `05d_paperTables.R` | Tables 2-3 (`paper_table{2_coeffs,3_counts}.tex`) | 1, 2, 4 |
| `case2_sne/05c_sumRTCTzoomAll.R` | `05c_sumRTCTzoomAll.R` | Fig 6 (`QQband_allbuoys.pdf`) | 1, 2, 3, 5 |
| `case2_sne/08_qqDispersion.R` | `08_qqDispersion.R` | Q-Q dispersion table (`qq_dispersion.{csv,tex}`); kept pending the lead author's call, see below | 1, 2, 3 |

New file: `case2_sne/src/buoys.R` (base R): `summary_buoys()` reads
`HWC_BUOYS` (comma-separated; default `cox01,ns01,ns02`; validated against
ns01/ns02/cox01/sim), `summary_labels()` (upper case), `combined_dir()`
(`<HWC_OUT_BASE>/fig/combined`, default `fig/combined` under case2_sne).

Not copied (feed no paper output): `05_sumEstM4.R`, `05_sumNum.R`,
`05_sumRTCT.R`, `05_sumDIC.R`, `05b_sumRTCTzoom.R`,
`05d_sumRTCTwindowCompare.R`, `05e_xbSplit.R`, `03_driftCheck.R`.

## Edits

1. Hardcoded buoy list (`buoys <- c('ns01','ns02','cox01')` + `buoy_labels`
   in 05_sumCombined:32-33, 05c:36-37, 08:44-45; `c('COX01','NS01','NS02')`
   in 05d:26) replaced by `source('src/buoys.R')` + `summary_buoys()` /
   `summary_labels()`. Header comments updated to name HWC_BUOYS.
2. Output dir `file.path('fig','combined')` (05_sumCombined:115, 05c:116,
   08:131) and 05d's default `--dir` replaced by `combined_dir()`, so the
   combined outputs follow `HWC_OUT_BASE`.
3. "and rsync num/ (rtct/) down" removed from the missing-file warnings
   (laptop/cluster workflow); 05c/08 header "degrades gracefully if rtct/ has
   not been rsync'd down" trimmed likewise.
4. 05d: `\begin{tabular}{llll}` -> `strrep('l', 1 + length(buoys))`, so a
   one-buoy (`sim`) table is valid LaTeX; identical for three buoys.
   Header comment no longer says the CSV columns are NS01, NS02, COX01.
5. 05c stale comment: zoom coverage "default 95%" / "0.95" (header :10, :26)
   -> 99% / 0.99 to match `QQ_COVERAGE` default 0.99 (code unchanged).

Computation is unchanged. Consequences of the new default order
(cox01, ns01, ns02):
- `combined_{coeffs,counts}.{csv,tex}` columns are now COX01, NS01, NS02
  (were NS01, NS02, COX01). 05d selects by name, so the paper tables are
  unaffected: on the laptop, 05d run on `sne_ns01/fig/combined.final/combined_*.csv`
  reproduces `paper_table2_coeffs.tex` (2c70bae2...) and
  `paper_table3_counts.tex` (a68f3751...) byte for byte.
- Fig 6 panels now read COX01, NS01, NS02; the published figure reads NS01,
  NS02, COX01. `HWC_BUOYS=ns01,ns02,cox01` reproduces the published layout
  (README says so). Lead author to decide which order the paper uses.
- `qq_dispersion` rows follow the same order.

## Q-Q dispersion table decision

No manuscript source is in sne_ns01. `docs/ns02_final_to_overleaf_runbook.md`
item 4 says "The dispersion table (if used) is
`fig/combined.final/qq_dispersion.tex`", and `fig/combined.final/` holds it.
Unclear whether the paper keeps it, so it is included; lead author to
confirm (drop `08_qqDispersion.R`, its README row and its smoke check if not).

## Edited files (copied earlier)

| File | Edit |
|---|---|
| `case2_sne/smoke_test.R` | summary block appended after the RTC block (below); the `is_pdf()` helper moved up from the benchmark block into it |
| `case2_sne/README.md` | stage rows for burn-in trace, Fig 3, Fig 4, combined summary, Tables 2-3, Fig 6, Q-Q dispersion; new "Combined stages" section (HWC_BUOYS, output dir, memory, Fig 6 panel order); smoke-test description and runtime |

## `smoke_test.R` additions

On `sim`, after the RTC stage:
- `03_sumLoglik.R`, `05_sumXB.R`, `05_sumLam.R --buoy=sim`: NegTwoLogLikTrace,
  XB and LamTotalRug PDFs render (valid PDF header, > 1 kB).
- With `HWC_BUOYS=sim`, no `--buoy`: 05_sumCombined, 05d, 05c, 08.
  Combined CSVs are under `<work>/fig/combined/` and no `case2_sne/fig/combined`
  is created. Table 2: header `Parameter | SIM`, rows Noise, SST, alpha,
  log delta, eta, cells `mean (lb, ub)`. Table 3: header `Component | SIM`,
  rows Observed/Total/Background/Counter, Observed = number of sim calls.
  QQband_allbuoys.pdf renders; qq_dispersion.csv has one SIM row with
  n_events = number of calls.
- Default order: 05d with HWC_BUOYS unset on CSVs with columns NS01, NS02,
  COX01 gives Tables 2-3 headed COX01, NS01, NS02.

## For #68 (Tables 2-3 cluster check)

From `case2_sne/`, with the final fits and num outputs in place
(`HWC_FIT_BASE`/`HWC_OUT_BASE` pointing at them; HWC_BUOYS unset):
`Rscript 04_numLGCPSE.R --buoy=<b>` for each buoy if num/ is missing,
then `Rscript 05_sumCombined.R` (about 192 GB), then
`Rscript 05d_paperTables.R`, then `md5sum fig/combined/paper_table*.tex`
(under HWC_OUT_BASE) against 2c70bae2aa05d64ea15876895f32547c and
a68f3751f5055756eefee0ffa4c4a629.

---

## Extraction manifest: ticket #65 (GP-resolution benchmark stage, Fig 5)

Source: robschick/sne_ns01 @ master `ada60fb`. The verbatim copies were
committed first ("copy GP-resolution benchmark stage verbatim"), so
`git diff <that commit> -- <file>` shows every edit below.

## Copied files

| Paper repo file | Source | Edits |
|---|---|---|
| `case2_sne/src/benchmark_config.R` | `src/benchmark_config.R` | see below |
| `case2_sne/src/benchmark_fit.R` | `src/benchmark_fit.R` | see below |
| `case2_sne/src/benchmark_summary.R` | `src/benchmark_summary.R` | see below |
| `case2_sne/src/benchmark_leakage.R` | `src/benchmark_leakage.R` | see below |

Not copied (not needed for Fig 5): `src/benchmark_diagnostics.R`,
`src/benchmark_loglik.R`, `src/benchmark_laptop_summary.R`,
`run_laptop_benchmark.sh`, `aci_benchmark.sh`, `aci_loglik*.sh`.

## Edits

`src/benchmark_config.R`
1. `bench_path_fig` uses `out_base` / `fold.fig` (from config.R, honors `HWC_OUT_BASE`) instead of `local_base`, so benchmark figures follow the same path overrides as every other stage. `bench_path_fit` unchanged (`path_base` is now the fit base, `HWC_FIT_BASE`).
2. Harmonics comment: stale "Full 7 months: daily ... bimonthly" replaced by the 5-month case (bimonthly has ~2.5 cycles and is dropped, 11 columns) and the 14-day `sim` case (daily only, 5 columns). Story 54. Code unchanged.

`src/benchmark_fit.R`
1. `library(foreach)` dropped (unused; not in install.R).
2. `set.seed(314)` added before the first random draw (`beta <- rnorm(p)`, source :91), with a comment that the published benchmark ran without a seed. This also covers the `Wm` draw (:117) and, with #62's `sampleBranching` edit, the C++ sampler.
3. Usage header: added the short-chain example (`--buoy=sim --combo=3 --full --niters=1000`), the 3-day/10,000 default, and that `--niters` must be a multiple of 1,000 (the checkpoint loop is `seq(1000, niters, by = 1000)`).

`src/benchmark_summary.R`
1. Header: usage with `--buoy`, and the stale "Expects results in fit/benchmark/rho*_sback*/" replaced by the actual `<fit base>/fit/<buoy>/benchmark/` and `<out base>/fig/<buoy>/benchmark/` locations.
2. Removed the two fallbacks to the pre-refactor `fit/benchmark/<label>/` path (phase 1 and phase 2 loaders); that layout never exists in this repo.
3. Comment on `param_names` ("then 5 harmonics × (sin, cos) = 10") corrected: up to 5 harmonics, names assigned in column order, 11 columns on the 5-month window. Code unchanged.

`src/benchmark_leakage.R`
1. Default output folder: when `--dir` is not given, it sources `src/config.R` and uses `<path.fig>/benchmark` (buoy from `--buoy`, default ns01, so the default is still `fig/ns01/benchmark` unless `HWC_OUT_BASE` is set). Was the hardcoded `fig/ns01/benchmark`. Makes the stage callable as `script --buoy=<buoy>` like the others.
2. Header: usage updated; neutral data-version caveat added (Fig 5 comes from an earlier NS01 run; 5- vs 7-month being confirmed against the 5-month rerun due the week of 2026-12-14). Per decisions.md this does NOT assert 7-month, overriding the ticket wording.

Everything else (grid, Phase 1/2 logic, checkpointing, first-third burn-in, plots, answers-per-call rows) is unchanged. The run-time warnings ("NAs introduced by coercion" from flattening the `label` field in the phase 1 loader; em-dash substitution in PDF titles; patchwork `annotation$theme`) are pre-existing and left as is.

## Other files

| File | Edit |
|---|---|
| `case2_sne/smoke_test.R` | appends the benchmark block (below) |
| `case2_sne/README.md` | three stage-table rows (benchmark fits, summary, Fig 5); smoke-test description and runtime (~3 min); new "GP-resolution benchmark (Fig 5)" section with the neutral data-version caveat |

## `smoke_test.R` additions

- Runs `src/benchmark_fit.R --buoy=sim --combo=N --full --niters=1000` for combos 2, 3, 7, 8 (rho 60: sback 60, 120; rho 30: sback 60, 90). On the 14-day sim window only the daily harmonic is kept, so p = 5.
- Checks: `phase1_timing.RData` and `phase2_fit.RData` exist per combo; each `postSamples` is 2000 x 8 and finite.
- Seed: combo 8 rerun into `HWC_FIT_BASE=<work>/refit` gives `identical()` `postSamples` and `postBranching`. Verified that this check FAILS with `set.seed(314)` commented out.
- Runs `src/benchmark_summary.R --buoy=sim`: `posterior_summary.csv` has 4 x 9 rows (8 parameters + answers_per_call), labels match, means and HPD bounds finite with lb95 <= ub95, answers per call > 0; `timing_summary.csv` has 4 rows.
- Runs `src/benchmark_leakage.R --buoy=sim`: `signal_leakage_by_sback.pdf` is a valid PDF (Fig 5-style, three panels); `signal_leakage.pdf`, `parameter_comparison.pdf`, `trace_plots.pdf` render.
- Laptop (R 4.5.3, Apple Silicon): each benchmark run about 16 s (mostly the C++ compile); benchmark block about 85 s; whole smoke test about 2.8 min.

## Verification / notes for later tickets

- Published benchmark resources (for #68's template and #69's README): `aci_benchmark.sh` array 1-8, 1 CPU, 128 GB, 5-day walltime per combo; ~101,000 iterations per combo; per-combo wall ~46-66 h. `benchmark_summary.R` loads the W field per combo (several GB each; ran via `srun` with 128 GB, 3 h; OOMs on a 24 GB laptop). `benchmark_leakage.R` reads only the CSV and runs anywhere.
- Fig 5 itself is not updated here (follow-up after the 5-month rerun).

---

## Extraction manifest: ticket #66 (parity of the deposit-format data stage)

Verification only. No shipped file under `case2_sne/` changed. Base:
`origin/integration/case2-sne` @ `4aee7c9`. Legacy objects compared against:
`sne_ns01/data/<buoy>.RData` (MD5s: cox01 `7a59e8a3…`, ns01 `1a2d27d8…`,
ns02 `6dfada98…`); the legacy folder was only read.

## Files added

| File | Purpose |
|---|---|
| `extraction/66_parity.R` | parity check at the data-stage seam (below) |
| `extraction/66.md` | this record |

### Why the check lives in `extraction/`, not `case2_sne/`

The spec says verification runs are not shipped, and the check needs the real
call and noise data, which cannot be redistributed. A reader could never run it,
and keeping it in `case2_sne/` would advertise a test that always fails for
them. Committing it under `extraction/` (deleted before `v1.0`) still keeps it
reviewable and rerunnable on the cluster by #68 during extraction, which a
script kept outside the repo would not be. The shipped smoke test is unchanged:
it covers the same stage on `sim`.

## What the check does

`Rscript extraction/66_parity.R <legacy_data_dir> [buoy ...]`, run from the
paper repo root:
1. copies (never links) `release/upcalls.parquet`, the SST CSV and the
   top-level `<buoy>_rms_data.rds` into a fresh temp `data/` folder;
2. runs `Rscript 01_data.R --buoy=<buoy>` from `case2_sne/` with
   `HWC_DATA_DIR`/`HWC_OUT_BASE` pointed at the temp folder;
3. compares the rebuilt `data` and `noise` with the legacy `<buoy>.RData`:
   `identical()`, `all.equal(tolerance = 0)`, default `all.equal()`, and the
   max absolute difference per column; prints R/BLAS versions and MD5s.
   Exits 0 only if every buoy is `identical()`.

## Laptop result (R 4.5.3, aarch64-apple-darwin20, reference BLAS/LAPACK 3.12.1)

Command:

```
Rscript extraction/66_parity.R /Users/rob/Documents/_research/git_repos/sne_ns01/data cox01 ns01 ns02
```

| Buoy | `data` (event times) | `noise` grid | Note |
|---|---|---|---|
| NS01 | identical | identical | |
| NS02 | identical | identical | |
| COX01 | identical | not identical: `noise$noise` max abs diff 4.21e-13 (mean rel. 4.5e-13), `noise$sst` 1.33e-15; `UTC`, `date`, `ts`, `sst_val` identical; default `all.equal()` TRUE | environmental, see below |

File MD5s never match (serialization/compression differ); `identical()` on the
loaded objects is the criterion.

## COX01: cause of the difference

The difference comes from the machine that built the legacy file, not from the
deposit format or the new stage.

1. **The legacy script gives the same difference on the laptop.** `01_data.R` from
   sne_ns01 commit `48f255d` (2026-08-19, the window revert just before the
   legacy `cox01.RData` mtime of 13:29 that day), run on the laptop in a sandbox copy
   with the same inputs, gives `data` identical and `noise` off by the same
   4.21e-13. The new stage's output and the legacy script's laptop output are
   `identical()` to each other (`data` and `noise`).
2. **Only z-scored columns differ** (`noise = scale(RMS)` over the whole
   deployment, `sst = scale(sst_val)` over the window). Inputs and grid columns
   match exactly, so the arithmetic in `scale()` differs.
3. **Accumulation precision.** `scale()` uses `colMeans()` and `sum()`, which
   accumulate in C `long double`. On the laptop (arm64 macOS)
   `.Machine$sizeof.longdouble` is 8, so long double is plain double. On x86_64
   Linux (the cluster) it is the 80-bit x87 type. Emulating 64-bit-mantissa
   accumulation with Rmpfr reproduces the legacy `sst` column bit for bit
   (plain double accumulation does not). For `noise`, emulating 80-bit
   accumulation in both `sd(RMS)` (the gap-fill jitter scale) and `scale()`
   shrinks the gap from 4.2e-13 to 3.1e-15 (not bit-exact; the residual is the
   limit of the emulation, which does not model every x87 rounding step). So the legacy `cox01.RData` was built on the
   cluster (the clean-data COX01 refit input, 2026-08-19). NS01/NS02
   (2026-04-24) were built on the laptop, which is why they match here.

Emulation (Rmpfr, 64-bit mantissa; throwaway scripts, not committed):
SST with double accumulation identical = FALSE, with 80-bit accumulation
identical = TRUE. Noise: `sd(RMS)` differs by 4.2e-14 between the two
precisions; with both steps emulated, max abs diff to legacy = 3.1e-15
(laptop native: 4.2e-13). The cluster command below gives the definitive answer.

No code fix is needed: the deposit-format stage is exact on a given machine,
and the 4e-13 is far below anything the fit can resolve.

## Cluster command (for the #68 runbook)

On the cluster, from the paper repo root (R 4.1.1 with `arrow`, `vctrs` and
`tidyverse`), against the sne_ns01 checkout's `data/` folder (must hold
`release/upcalls.parquet`, `cox01_rms_data.rds`,
`sst/2025-11-20_SNE_buoys_sst-data.csv` and `cox01.RData`):

```
Rscript extraction/66_parity.R <sne_dev>/data cox01
```

Expected: `COX01 data identical: TRUE`, `noise identical: TRUE`, exit 0. Run it
for cox01 only: NS01/NS02 were laptop-built, so on the cluster they are
expected to show the mirror-image ~1e-13 difference.

---

## Extraction manifest: ticket #67 (data access stub, scrubbed data dictionary, SST, Fig 1)

Source: robschick/sne_ns01 @ master `ada60fb`. Paths in the paper repo are
relative to its root; source paths are relative to the sne_ns01 root.

Unlike #71, the data dictionary was NOT committed verbatim first, so that the
contact names never enter this repo's history. Its edits are listed in full
below.

## Copied files

| Paper repo file | Source | Edits |
|---|---|---|
| `case2_sne/data/sst/2025-11-20_SNE_buoys_sst-data.csv` | `data/sst/2025-11-20_SNE_buoys_sst-data.csv` | none (byte-identical, MD5 `25c1d29be6278f03f5f9cff0ad068c65`) |
| `case2_sne/src/gee/oisst_sst_extract.js` | `src/gee/oisst_sst_extract.js` | header comment only: the NDBC validation pointer to `manuscripts/schick_etal_hawkes_SNE/covariate_data/plot_sst_gee_overlay.R` (outside the repo) replaced by "that comparison is not part of this repository". Body unchanged |
| `case2_sne/docs/data_dictionary.md` | `docs/data_dictionary.md` | see below. Placed under `case2_sne/docs/` because `01_data.R` already cites `docs/data_dictionary.md` |
| `fig/fig1_study_area_map.pdf` | `fig/case_study_map.pdf` (output of `09b_caseStudyMap.R`, Oct 23 2026) | none (byte-identical, MD5 `d64bb4a2d7b8dd1eb399e544d42ec848`) |
| `fig/fig1_study_area_map.png` | `fig/case_study_map.png` | none (byte-identical, MD5 `e07da8a11c61c1e8a67a843a3e9cd000`) |

Fig 1 is the two-panel case-study map (`09b_caseStudyMap.R`), not the older
`09_buoyMap.R` buoy map (the "broken buoy-map script" excluded by the spec).
It is placed at the repo top level because it covers all three case studies.
`09b_caseStudyMap.R` is not copied (spec: Fig 1 is not reproduced).

## New files

| File | Purpose |
|---|---|
| `case2_sne/fetch_data.R` | data-fetch stub. Lists the five deposit files with MD5s and their local status (data folder = `data/` or `HWC_DATA_DIR`), then exits 1 with a pointer to `DATA_ACCESS.md` while `data_url` is empty. Setting `data_url` to the deposit base URL is the only change needed to enable download + MD5 verification |
| `case2_sne/DATA_ACCESS.md` | pending co-author approval notice; file/MD5 table; provenance (noise provided by the call-data provider); request route; maintainer steps to enable the download |
| `fig/fig1_sources.md` | Fig 1 source notes (Esri World Ocean Base tiles, Natural Earth inset, NEFSC deployment metadata, CCB array coordinates, BOEM lease outlines) |
| `extraction/67.md` | this file |

## Edits to existing paper-repo files

- `case2_sne/.gitignore`: `data/` -> `data/*` + `!data/sst/` so the public SST covariate is tracked; all other data stay ignored.
- `case2_sne/smoke_test.R`: appended a data-access block. It runs `Rscript fetch_data.R` and checks: nonzero exit; output names `DATA_ACCESS.md`; each of the five deposit files is listed with its expected MD5 (literals computed from the real deposit files, below); the shipped SST CSV matches its MD5.

## `docs/data_dictionary.md` edits

1. **Scrub (story 27):** removed the originator name and the two NEFSC delivery-contact names from the Provenance bullet; replaced with "delivered by NOAA NEFSC on 2025-05-05. Data providers are credited in the paper's acknowledgments." The source contains no email addresses.
2. Intro: dropped the `Rscript 00_wrangle_calls.R` regeneration recipe and the legacy-RDS identity claim (the wrangler is not shipped); now points to `../DATA_ACCESS.md` and `fetch_data.R`, and says `01_data.R` rebuilds the published model inputs exactly.
3. Removed the dangling reference to `docs/cox01_timestamp_provenance.md` (not copied); the Excel-corruption explanation stays.
4. Timezone: "see the timezone note before treating them as true UTC" and the "behaving like EST ... until resolved with NEFSC" note replaced with: stamps are confirmed true UTC (resolved 2026-10-19 in the working repo).
5. `ts_min` row: "equals the legacy RDS `ts` to floating-point precision" corrected to "agrees to about 1e-9 min, not bit for bit; `01_data.R` rebuilds `ts` from the raw columns instead".
6. Analysis-window note: "apply it downstream" -> "`01_data.R` applies it".
7. **New section "Covariate: ambient noise"** (the source did not document the noise files): file names, provenance (provided by the call-data provider, NOAA NEFSC), per-site coverage and row counts (read from the deposit files), column table (`UTC`, `day`, `maru_id`, `RMS`), use in the model, and the warning that the older COX01 copy with ~34 s offset stamps must not be used.
8. SST section: notes the CSV is shipped; replaced the `data/buoy_locs.csv` reference (not in the deposit) with "the script hardcodes coordinates"; replaced the outside-repo `manuscripts/...plot_sst_gee_overlay.R` path with "not part of this repository".
9. US spelling: "metres" -> "meters", "neighbouring" -> "neighboring".

## Deposit checksums (MD5, computed from the sne_ns01 files on 2026-12-08)

| File (relative to data folder) | Source in sne_ns01 | MD5 |
|---|---|---|
| `release/upcalls.parquet` | `data/release/upcalls.parquet` | `49c6c536e44282f533e142d0ca8b16cd` |
| `ns01_rms_data.rds` | `data/ns01_rms_data.rds` (top-level copy) | `f9b3d43a72ed95d2c23e7f6e3a6767a0` |
| `ns02_rms_data.rds` | `data/ns02_rms_data.rds` | `15faabb287d2280c12201fc0915c02aa` |
| `cox01_rms_data.rds` | `data/cox01_rms_data.rds` (NOT `data/noise/`) | `65f2a2efa6968f5868b3adda36b33dfc` |
| `sst/2025-11-20_SNE_buoys_sst-data.csv` | `data/sst/2025-11-20_SNE_buoys_sst-data.csv` | `25c1d29be6278f03f5f9cff0ad068c65` |

## Verification runs (not shipped)

- `HWC_DATA_DIR=<sne_ns01>/data Rscript fetch_data.R`: all five files "present, MD5 OK".
- Scrub check: grep of the whole worktree (tracked and untracked) for the dictionary's originator and delivery-contact names, any email address in the source dictionary, and NOAA email domains: no hits. The check deliberately allows the surname of manuscript co-author Genevieve E. Davis in `CITATION.cff` (an author credit, not a contact detail).
- No call or noise files tracked: `git ls-files` shows no `.parquet` or `_rms_data.rds` files.
- Smoke test (`cd case2_sne && Rscript smoke_test.R`): PASSED after merging the latest `origin/integration/case2-sne`.

---

## Extraction manifest: ticket #68 (generic SLURM template, cluster runbook, environment record)

Source: robschick/sne_ns01 @ master `ada60fb`. No file is copied verbatim:
the thirteen cluster-specific job scripts are replaced by one generated
template, so this ticket's files are new, derived from the sources below.

## New files

| Paper repo file | Derived from (sne_ns01) | Notes |
|---|---|---|
| `case2_sne/slurm/make_job.sh` | `aci_fit.sh`, `aci_ll.sh`, `aci_lam.sh`, `aci_num.sh`, `aci_rtct.sh`, `aci_sum.sh`, `aci_benchmark.sh` | Renders one sbatch script per `--stage` x `--buoy`; resources overridable with `--mem/--cpus/--time/--array` |
| `case2_sne/slurm/test_make_job.sh` | (new) | Command-line test: every stage x buoy renders, passes `bash -n`, has the expected `#SBATCH` resources and stage scripts, and has no email/site/group details |
| `case2_sne/docs/cluster_runbook.md` | `docs/ns01_ns02_resume_runbook.md`, `docs/ns02_stage4_runbook.md`, `docs/ns02_final_to_overleaf_runbook.md` (procedure only) | One command per block: full refit, post-fit stages, summaries, benchmark, environment record, Tables 2-3 check (#70), COX01 parity (#66) |
| `case2_sne/src/record_environment.R` | (new) | Writes R version, BLAS/LAPACK names and the chain's package versions + install dates between markers in `docs/environment.md` |
| `case2_sne/docs/environment.md` | `aci_*.sh` (`module load R/4.1.1-rhel8`), `fig/ns01.150k/*.tex` headers (xtable 1.8-4) | R 4.1.1 and xtable 1.8-4 known; the package table is a placeholder filled by `Rscript src/record_environment.R` on the cluster |

## Edits to existing paper-repo files

- `case2_sne/smoke_test.R`: one check appended before the final summary that runs `bash slurm/test_make_job.sh` and passes when it reports 0 failures (about 1 s).
- `case2_sne/.gitignore`: `out/` (SLURM logs).

## What was dropped from the aci_*.sh scripts

- `#SBATCH --mail-type=ALL` / `--mail-user=<personal email>` (all scripts): now only via `--mail-user=` / `--mail-type=`, never by default.
- `#SBATCH --partition=common` (all scripts): only via `--partition=`; `--account=` added the same way.
- `module purge` + PROJ/GDAL/GEOS/Boost/R 4.1.1 module loads: none by default; `--setup='<cmd>'` inserts site lines. PROJ/GDAL/GEOS/Boost are not needed by the chain.
- Hardcoded job IDs and spline-flag gotchas (`aci_sum.sh`), `EXPECTED_BRANCH` guard (`aci_fit.sh`): dropped. Kept from `aci_fit.sh`: provenance echo (commit, `git status`) and the `src/check_data_window.R` preflight before the fit.
- `srun Rscript ...` -> `Rscript ...` (single task; avoids srun CPU-binding surprises).
- `aci_fit.sh` 20 CPUs -> 2 (the sampler has no OpenMP; see compute notes).
- `aci_sum.sh` per-buoy `05_sumDIC.R`, `05_sumEstM4.R`, `05_sumNum.R`, `05_sumRTCT.R` are not in the paper repo; the `sum` stage runs `03_sumLoglik.R`, `05_sumXB.R`, `05_sumLam.R`, and `combined` runs `05_sumCombined.R`, `05d_paperTables.R` (new to the job; ran on the laptop before), `05c_sumRTCTzoomAll.R`, `08_qqDispersion.R`. A new `tables` stage runs only `05_sumCombined.R` + `05d_paperTables.R` for the #70 check.
- Not replaced (scripts not shipped): `aci_loglik.sh`, `aci_loglik_agg.sh` (benchmark LL replay), `aci_anim_export.sh`, `aci_param_export.sh`, `aci_p_com.sh`, `aci_p_com_sumxb.sh`.

## Resource defaults (from the published runs)

| stage | ns01 | ns02 | cox01 | sim | basis |
|---|---|---|---|---|---|
| data | 1 CPU, 16G, 2 h | same | same | 4G, 30 min | not recorded; small |
| fit | 2, 128G, 28 d | 2, 192G, 28 d | 2, 64G, 7 d | 4G, 1 h | `aci_fit.sh` 128G/28 d; resume runs 128G NS01 / 192G NS02; NS02 peaks ~110 GB at 150k; COX01 ~1d8h per 100k, >32 GB to load |
| loglik | 1, 160G, 14 d | same | same | 4G, 1 h | `aci_ll.sh`; NS02 4.7 d |
| lam, num | 1, 160G, 7 d | same | same | 4G, 1 h | `aci_lam.sh`, `aci_num.sh` |
| rtct | 1, 160G, 14 d | 1, 160G, 21 d | 1, 160G, 14 d | 4G, 1 h | `aci_rtct.sh` 14 d; NS02 took 13.6 d |
| sum | 1, 128G, 12 h | same | same | 4G, 1 h | `aci_sum.sh` 192G for all summaries, 96 GB MaxRSS observed |
| combined, tables (all) | 1, 192G, 12 h | | | 4G, 1 h | `aci_sum.sh`; `05_sumCombined.R` about 192 GB (#64) |
| bench (array 1-8) | 1, 128G, 5 d | same | same | 4G, 1 h | `aci_benchmark.sh`; 46-66 h per combo |
| bench_sum | 1, 128G, 3 h | same | same | 4G, 30 min | 128G srun in the benchmark runbook |

## Open items for the orchestrator / lead author

- `docs/environment.md` package table is a placeholder until `Rscript src/record_environment.R` is run on the cluster with R 4.1.1 (runbook section 2). The job logs in sne_ns01 recorded no package versions; only xtable 1.8-4 (from the `.tex` headers) is known. The versions it reads are those installed at run time, so the `installed` date column shows any package updated after the fits.
- The runbook's clone URL assumes `https://github.com/robschick/hawkes-whale-calls.git`.
- #69 README: link `docs/cluster_runbook.md` and `docs/environment.md`, and use the runbook's "Resources" table (also `bash slurm/make_job.sh --defaults`).

---

## Extraction manifest: ticket #69 (top-level and case2_sne READMEs)

No file is copied from sne_ns01. Fit settings, resources and the Tables 2-3 /
Fig 3-6 mapping come from the files already in this repo (`src/config.R`,
`docs/cluster_runbook.md` Resources table, the stage scripts) and from
sne_ns01 `docs/ns02_final_to_overleaf_runbook.md` (which file fed which table
or figure).

## New files

| Paper repo file | Derived from (sne_ns01) | Notes |
|---|---|---|
| `case2_sne/test_readme.R` | (new) | Base-R check: every `Rscript`/`bash` script in the README's "Run order" table exists, and every stage script (top-level `.R` except `smoke_test.R`/`test_*.R`, plus `src/*.R` not `source()`d by another script) is in that table |

## Edits to existing paper-repo files

- `README.md` (top level): case-study table now maps each folder to its paper section, tables and figures (Case Study 1: Fig 2; Case Study 2: Tables 2-3, Figs 3-6; Case Study 3: to be added; `fig/`: Fig 1 shipped, not reproduced); license and citation section links `LICENSE`, `LICENSE-data`, `CITATION.cff`.
- `case2_sne/README.md`: restructured. Added a paper-result map (Fig 1 shipped, Fig 2 in `case1_dcl_de`), the multi-week HPC note, a single "Run order" table with every stage (adds `fetch_data.R` and `src/record_environment.R`; Q-Q dispersion table marked "pending the lead author's decision"), a Compute requirements section that links the runbook's Resources table and `docs/environment.md`, a one-straight-run / resume-as-walltime-workaround note and a plain "published fits had no seed" note under Fit settings, a Data Availability section (expected files; points to `fetch_data.R`, `DATA_ACCESS.md`, `docs/data_dictionary.md`) with a TODO for the lead author on the noise band and processing, and a "Layout as a template" section. The neutral Fig 5 data-version caveat is kept unchanged.
- `case2_sne/smoke_test.R`: one check appended before the final summary that runs `Rscript test_readme.R` and passes when it prints "README test: PASSED".

---

## Extraction manifest: review fixes (spec #61 review pass)

No file is copied from sne_ns01. This pass edits files already in the paper
repo in response to the code review.

## Edits

- `case2_sne/05c_sumRTCTzoomAll.R`: Fig 6 panels default to the published
  NS01, NS02, COX01 order (`summary_buoys(default = ...)`); `HWC_BUOYS` still
  overrides it. The log line now names the panel order. Tables 2-3 keep the
  COX01, NS01, NS02 default.
- `case2_sne/src/buoys.R`: `summary_buoys()` takes a per-script default; the
  buoy whitelist is read from `src/config.R` (`known_buoys`) instead of a
  second copy.
- `case2_sne/src/config.R`: `known_buoys` defined once and used by the
  `--buoy` check.
- `case2_sne/slurm/make_job.sh`: the unknown-buoy error lists the buoys from
  its defaults table instead of a hand-typed list; the `--setup` help example
  uses a placeholder module name.
- `case2_sne/smoke_test.R`: one helper, `run_capture()`, for every
  run-and-expect-failure call (fetch stub, FIT_NITERS and LL_BURN guards, the
  README test); new checks for the Fig 6 default order and its `HWC_BUOYS`
  override.
- `case2_sne/fetch_data.R`: `local_status()` returns a logical (`ok`) with the
  display string as an attribute; decisions use the logical.
- `case2_sne/src/record_environment.R`: `row()` renamed `pkg_row()` (no longer
  shadows `base::row`); the package list is read from `../install.R` (`pkgs`)
  plus the tidyverse members the chain attaches; foreach/doParallel dropped.
- `README.md`: each quick-start fenced block holds one command.
- `case2_sne/README.md`: Data Availability lists each file with its MD5 and a
  one-line schema; Compute requirements labels the template numbers as
  recommended allocations and cites the observed values (NS02 fit about
  110 GB at 150k; NS02 RTC 13.6 d; NS02 loglik 4.7 d; summaries 96 GB peak);
  the Fig 6 order note is updated.
- `case2_sne/docs/cluster_runbook.md`: `module load R/4.1.1-rhel8` replaced by
  a marked placeholder (`<your-R-4.1.x-module>`), noting the published runs
  used R 4.1.1; Resources table labeled as recommended allocations.

### Stale-comment fixes (US spelling)

- `case2_sne/05c_sumRTCTzoomAll.R:6`: "labelled" -> "labeled".
- `case2_sne/src/benchmark_leakage.R:4`: "colour per GP range" -> "color per
  GP range" (ggplot `colour =` arguments unchanged).
- A repo-wide grep found no other British spelling in prose or comments.

## Deviations from verbatim kept (one-line justifications)

- **foreach/doParallel dropped**: spec story 34 limits the package list to what
  the chain uses, and no copied stage calls them.
- **`HWC_BUOYS` / `src/buoys.R` and the 05d `strrep`**: needed so the combined
  summaries run on `sim` alone in the smoke test (#64); `strrep` sizes the
  tabular spec to the buoy count.
- **Per-buoy `niters`**: decisions.md, so a default run reproduces each final
  fit as one straight chain and passes the burn-in guard.
- **Dead commented-out code removed**: spec story 54.
- **`LL_BURN` / `load_fit.R` burn-in guards**: spec story 55 (fail fast, with
  a message naming the variable to change).
- **Seasonal-spline code kept**: under the verbatim rule; it is switched off for
  every buoy (`seasonal_spline_by_buoy` all FALSE).
