# Runbook: NS02 150k results, from pull to Overleaf (2026-12-02)

This picks up at step A8 of `docs/ns02_stage4_runbook.md`. All three buoys are on
their final fits:

| buoy  | fit                 | burn   | laptop summaries |
|-------|---------------------|--------|------------------|
| COX01 | clean Aug refit     | 75000  | `fig/cox01/` (Aug 22) |
| NS01  | 150k resume         | 100000 | `fig/ns01.150k/` |
| NS02  | 150k resume         | 100000 | `fig/ns02.150k/` (this runbook) |

What was already on the laptop when this runbook was written:

- `out/anim/ns02_params.rds` is the **150k** export (`meta$n_iter` 150000,
  `meta$burn` 100000). A6 is done. `out/anim/ns01_anim.rds` and
  `ns02_anim.rds` (Nov 3, `meta$burn` 100000, which `load_fit.R` refuses on a
  100k chain) are also from the 150k fits: their α and η equal the 150k
  params medians. So scripts 14, 15, 17, 18 and 19, which read only
  `out/anim/*_params.rds` and `*_anim.rds`, were already built from the final
  fits on Nov 3–6.
- `num/ns02/ns02LGCPSEnum.RData` (Nov 3) and `lam/ns02/LGCPSE_lam.RData`
  (Sep 23) are the **Sep 100k** stage-4 outputs. So `13_branchShare.R` and
  `16_sameConversation.R`, which read `num/`, still show NS02 at 100k
  (14,856 background / 18,756 answers, 55.8%).
- `fig/ns02/` is the **June** fit (`XB_NS02.pdf`, `LamTotalRug_NS02.pdf`), not
  Sep 100k. The real 100k baseline is the cluster's `fig/ns02.100k/` (A4).
- `fig/combined/` dates from Jun 22. Its COX01 column is the corrupted-timestamp
  fit, so it's what the paper's Tables 2–3 currently show.

---

## 1. Cluster: confirm part A finished cleanly

On a login node, in `/hpc/group/schicklab/sne_dev`. Put the summary job ID in
place of `SUM`:

```bash
sacct -j SUM -o JobID,JobName,State,Elapsed,MaxRSS
```

State must be `COMPLETED` (PR #29 makes a failed script show as `FAILED`).

```bash
tail -n 30 out/lgcp_sum_SUM_lgcp_sum.log
```

Look for `Seasonal spline for ns02: FALSE` and `Seasonal spline for cox01:
FALSE`. Any "Errors" text inside the batchmeans banner is harmless.

```bash
ls -la fig/ns02/ fig/combined/ num/ns02/ lam/ns02/
```

The `fig/ns02` files and `combined_coeffs.tex` / `combined_counts.tex` should
carry the summary job's date. `num/ns02/ns02LGCPSEnum.RData` should be newer
than its `.100k` copy.

If part B (the 200k extension) is already running, that's fine: nothing below
reads the fit file.

## 2. Laptop: set the 100k stage-4 files aside

From the repo root on the laptop. These would otherwise be overwritten in step 3:

```bash
mv num/ns02/ns02LGCPSEnum.RData num/ns02/ns02LGCPSEnum.100k.RData
```

```bash
mv lam/ns02/LGCPSE_lam.RData lam/ns02/LGCPSE_lam.100k.RData
```

## 3. Laptop: pull

The original A8 pulled only `fig/`. `num/` is needed as well, for scripts 13
and 16.

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/fig/ns02/" fig/ns02.150k/
```

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/fig/ns02.100k/" fig/ns02.100k/
```

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/fig/combined/" fig/combined.final/
```

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/num/ns02/ns02LGCPSEnum.RData" num/ns02/
```

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/lam/ns02/LGCPSE_lam.RData" lam/ns02/
```

Check: `fig/ns02.150k/` should contain `XB.pdf`, `LamTotalRug.pdf`,
`QQband.pdf`, `Num.tex`, `background_excitement_coeffs_table.tex`,
`QQmsd.tex` and `DIC.tex`.

## 4. Compare 150k with 100k (Claude)

Claude diffs `Num.tex`, `background_excitement_coeffs_table.tex`, `QQmsd.tex`
and `DIC.tex` between `fig/ns02.100k/` and `fig/ns02.150k/`, and checks the
COX01 and NS01 columns of `fig/combined.final/combined_*.tex` against
`fig/cox01/` and `fig/ns01.150k/`.

What we expect, from the 11-03 drift check: α, noise and SST unchanged; answers
per call down by about one posterior SD (0.564 → 0.547 within the chain), so
answers fall and background rises slightly, with total ≈ observed (33,611).
Anything else (a sign flip, a coefficient moving by more than about 2 SD, an
RTC MSD jump) stops us before Overleaf.

## 5. Rebuild the talk numbers (Claude, laptop)

```bash
Rscript 13_branchShare.R
```

```bash
Rscript 16_sameConversation.R
```

The NS02 row of `fig/talk/branch_share.csv` must change from 14,856 / 18,756.
Its mean and HPD should equal the NS02 column of
`fig/combined.final/combined_counts.tex`.

Scripts 14, 15, 17, 18 and 19 already use the final params. Re-running them is
a cheap check that nothing moves:

```bash
Rscript 14_volumeKnob.R && Rscript 15_quietSeason.R && Rscript 17_rateDrivers.R && Rscript 18_paramTable.R && Rscript 19_dailyLam.R
```

Then update the NS02 numbers in `fig/talk/param_figs_stats.tex` (PR #27 left
them at the 100k values) and in `fig/talk/talk_questions.md` (the 3 Nov
update's Table 3 line).

## 6. Overleaf

Column and panel order: the paper runs **COX01, NS01, NS02** (west to east), but
`05_sumCombined.R` and `05c_sumRTCTzoomAll.R` write **NS01, NS02, COX01**.
Reorder the columns when pasting.

| paper item | source on the laptop | also change |
|---|---|---|
| **Table 2** (coefficients) | `fig/combined.final/combined_coeffs.tex` | The δ row is **log δ** (the stored value; NS01 ≈ 0.57, while the talk tables show exp δ ≈ 1.8). Relabel the row "log δ (GP scale)" or exponentiate it. Decide once and match the talk. |
| **Table 3** (expected calls) | `fig/combined.final/combined_counts.tex` | COX01 changes the most: answers 1,972 → ~3,633 (32% → 60%). Update any prose that quotes these counts. |
| **Fig 3a/b/c** (harmonics) | `fig/cox01/XB.pdf`, `fig/ns01.150k/XB.pdf`, `fig/ns02.150k/XB.pdf` | Not `XB_COX01.pdf` / `XB_NS02.pdf`: those are June. |
| **Fig 4a/b/c** (total intensity) | `fig/cox01/LamTotalRug.pdf`, `fig/ns01.150k/LamTotalRug.pdf`, `fig/ns02.150k/LamTotalRug.pdf` | Give units in the caption: "calls per minute". The y-axis label is just "Total call intensity". |
| **Fig 6** (RTC Q-Q) | `fig/combined.final/QQband_allbuoys.pdf` | Panels read NS01, NS02, COX01, so "(Figure 6a)" for COX01 in the text is wrong. Cut "since we did not include a 12- or 24-hour harmonic": all three fits now include the 1-day harmonic. Cut or soften the dawn sentence: gap ends sit at ~05:00 UTC all season (local midnight, so probably daily file rollover). |
| **Fig 1 caption** | text only | "In (b), red circles represent the 3 SoundTrap deployments in Case Study **2**" (it says 1; the legend and Section 2.4 say 2). |

The dispersion table (if used) is `fig/combined.final/qq_dispersion.tex`.

## Still open (not blocking)

- Part B (200k NS02) runs stage 4 only if a reviewer asks.

## Outcome (2026-12-02)

Two premises above turned out wrong:

- The local `num/ns02/ns02LGCPSEnum.RData` was **already the 150k** stage-4
  output: the num job finished Nov 3 at 10:19, and the pulled cluster file is
  byte-identical (md5 `a769754c…`). So `13_branchShare.R`, `16_sameConversation.R`
  and the talk notes (commit 78039f2) were already final, and steps 2–3 for
  `num/` were a no-op.
- The cluster's `fig/ns02.100k/` is **not** the Sep 100k run: its tables are
  stamped Aug 22, with −2logL 109,753 (vs 96,212 now) and total 36,478. Sep 100k
  NS02 summaries were never rendered. The 100k baseline used instead is the
  provisional NS02 column of `fig/talk/param_figs_stats.tex` at commit 3906239.

NS02, 100k (burn 50k) → 150k (burn 100k): α 0.294 → 0.297; η 0.494 → 0.531;
answers per call 0.596 → 0.559; half-life 1.40 → 1.31 min; exp δ 1.60 → 1.68;
noise −0.796 → −0.766; SST −1.39 → −1.37. Covariates are stable. The
self-excitation balance moved by about one HPD half-width, in the direction the
drift check showed.

The combined tables match the per-buoy outputs (COX01 `fig/cox01/`, the clean
Aug fit; NS01 `fig/ns01.150k/`). Paper-ordered LaTeX:
`fig/combined.final/paper_table2_coeffs.tex` and `paper_table3_counts.tex`.
