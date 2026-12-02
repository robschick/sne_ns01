# Runbook: NS02 150k results, from pull to Overleaf (2026-12-02)

**Status: steps 1–5 were done on 2026-12-02; don't re-run them.** Step 6 (Overleaf)
is what's left. This picks up at step A8 of `docs/ns02_stage4_runbook.md`.

All three buoys are on their final fits:

| buoy  | fit             | burn   | laptop summaries |
|-------|-----------------|--------|------------------|
| COX01 | clean Aug refit | 75000  | `fig/cox01/` (Aug 22) |
| NS01  | 150k resume     | 100000 | `fig/ns01.150k/` |
| NS02  | 150k resume     | 100000 | `fig/ns02.150k/` (summary job 61971418, Nov 17) |

What was on the laptop before the pull (verified 2026-12-02):

- `out/anim/ns02_params.rds` is the **150k** export (`meta$n_iter` 150000,
  `meta$burn` 100000), so A6 is done. `out/anim/ns01_anim.rds` and
  `ns02_anim.rds` (Nov 3, `meta$burn` 100000, which `load_fit.R` refuses on a
  100k chain) are also from the 150k fits: their α and η equal the 150k
  params medians. So scripts 14, 15, 17, 18 and 19, which read only
  `out/anim/*_params.rds` and `*_anim.rds`, were built from the final fits on
  Nov 3–6.
- `num/ns02/ns02LGCPSEnum.RData` (Nov 3 10:19) is **also the 150k** stage-4
  output: the num job finished that morning, and the cluster file is
  byte-identical (md5 `a769754c…`). So `13_branchShare.R`,
  `16_sameConversation.R` and the talk notes (commit 78039f2) were already
  final. `lam/ns02/LGCPSE_lam.100k.RData` (Sep 23) is the genuine 100k lam; the
  150k one (Nov 4) is `LGCPSE_lam.RData`.
- `fig/ns02/` is the **June** fit (`XB_NS02.pdf`, `LamTotalRug_NS02.pdf`).
- `fig/combined/` dates from Jun 22. Its COX01 column is the corrupted-timestamp
  fit, which is what the paper's Tables 2–3 currently show.
- **No rendered Sep 100k NS02 summaries exist.** The cluster's `fig/ns02.100k/`
  (the A4 backup) holds Aug 22 tables from an older fit: −2logL 109,753 vs
  96,212 now, total 36,478 vs 33,611 observed. Pulled locally, it was renamed
  `fig/ns02.aug22/`. The 100k baseline is the provisional NS02 column of
  `fig/talk/param_figs_stats.tex` at commit 3906239.

---

## 1. Cluster: confirm part A finished cleanly (done)

On a login node, in `/hpc/group/schicklab/sne_dev`, with the summary job ID in
place of `SUM`:

```bash
sacct -j SUM -o JobID,JobName,State,Elapsed,MaxRSS
```

```bash
tail -n 30 out/lgcp_sum_SUM_lgcp_sum.log
```

Result: 61971418 `COMPLETED` in 1:17:21 (MaxRSS 96 GB). The log shows the
spline FALSE for all three buoys and writes `QQband_allbuoys.pdf` and
`qq_dispersion`.

## 2–3. Laptop: pull (done)

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/fig/ns02/" fig/ns02.150k/
```

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/fig/combined/" fig/combined.final/
```

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/lam/ns02/LGCPSE_lam.RData" lam/ns02/
```

The `num/ns02` pull was a no-op (same file as before).

## 4. Compare 150k with 100k (done)

NS02, 100k (burn 50k; stats note @3906239) → 150k (burn 100k):

| quantity | 100k | 150k |
|---|---|---|
| α | 0.294 | 0.297 |
| η (min⁻¹) | 0.494 | 0.531 |
| answers per call α/η | 0.596 | 0.559 |
| half-life | 1.40 min | 1.31 min |
| exp δ | 1.60 | 1.68 |
| noise | −0.796 | −0.766 |
| SST | −1.39 | −1.37 |

Covariates are stable. The self-excitation balance moved by about one HPD
half-width, in the direction the 11-03 drift check showed. RTC dispersion is
close to the Aug 22 table (NS02 mean_d 0.977 → 0.976, var_d 0.982 → 0.949,
bulk slope 0.946 → 0.941). COX01's is identical, confirming the clean fit.

The combined tables match the per-buoy outputs (`fig/cox01/`,
`fig/ns01.150k/`, `fig/ns02.150k/`).

## 5. Talk numbers (no rebuild needed)

Scripts 13–19 and `fig/talk/param_figs_stats.tex` already use the final fits
(see above). Note that `branch_share.csv` gives NS02 background/answers as
14,856 / 18,756 (draw means). `combined_counts` gives 14,850 / 18,762 from the
same draws, because `05_sumNum.R` summarizes differently. Quote the paper table
in the paper.

## 6. Overleaf (to do)

The paper tables are built by `05d_paperTables.R` in the paper's column order
(COX01, NS01, NS02). To rebuild them:

```bash
Rscript 05d_paperTables.R --dir=fig/combined.final
```

The raw `combined_*.tex` and `QQband_allbuoys.pdf` are ordered NS01, NS02,
COX01.

- [ ] **1. Tables 2 and 3.** Paste `fig/combined.final/paper_table2_coeffs.tex`
  (Table 2, coefficients) and `fig/combined.final/paper_table3_counts.tex`
  (Table 3, expected calls). Each file is a bare `tabular`: paste it inside the
  existing `table` environment, keeping the caption and label. Table 2's δ row
  is **log δ** (the stored value) and is labeled that way; for exp δ instead,
  use 2.03 / 1.81 / 1.68 (talk tables).
- [ ] **2. Fig 3a/b/c (harmonics).** `fig/cox01/XB.pdf`,
  `fig/ns01.150k/XB.pdf`, `fig/ns02.150k/XB.pdf`. Not `XB_COX01.pdf` /
  `XB_NS02.pdf`: those are June.
- [ ] **3. Fig 4a/b/c (total intensity).** `fig/cox01/LamTotalRug.pdf`,
  `fig/ns01.150k/LamTotalRug.pdf`, `fig/ns02.150k/LamTotalRug.pdf`. Add units
  to the caption ("calls per minute"); the y-axis label is just "Total call
  intensity".
- [ ] **4. Fig 6 (RTC Q-Q).** `fig/combined.final/QQband_allbuoys.pdf`. In the
  text:
  - Panels read NS01, NS02, COX01, so "(Figure 6a)" for COX01 is wrong.
  - Cut "since we did not include a 12- or 24-hour harmonic": all three fits
    now include the 1-day harmonic.
  - Cut or soften the dawn sentence. Gap ends sit at ~05:00 UTC all season,
    which is local midnight, so probably daily file rollover.

  The dispersion table (if used) is `fig/combined.final/qq_dispersion.tex`.
- [ ] **5. Fig 1 caption.** "In (b), red circles represent the 3 SoundTrap
  deployments in Case Study **2**". It says 1; the legend and Section 2.4 say 2.
- [ ] **6. Prose with old counts.** Search the text for numbers from the old
  Table 3 and update them. COX01 answers 1,972 → 3,633 (32% → 60%), background
  4,129 → 2,462. NS01 answers 7,966 → 7,484 (58%). NS02 answers 20,547 → 18,762
  (56%).

## Still open (not blocking)

- Part B (200k NS02) runs stage 4 only if a reviewer asks.
