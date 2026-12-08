# GP-resolution benchmark: draft paper text

Draft text for the manuscript: supplement results, one discussion sentence,
and the figure caption. All numbers come from
`fig/ns01/benchmark/posterior_summary.csv` (rows `answers_per_call`) and the
figure `fig/ns01/benchmark/signal_leakage_by_sback.pdf`
(`src/benchmark_leakage.R`). Before pasting, check the wording against the
paper ("answers per call" vs "branching ratio") and replace `S#` with the
supplement number.

---

## Supplement: results

**Sensitivity of self-excitation to background resolution.** To check whether
the resolution of the latent background process affects the estimated
self-excitation, we refit the NS01 model on an earlier, 7-month version of the
data over a grid of GP ranges (ρ = 30, 60 min) and grid spacings (15–180 min;
Fig. S#). With ρ = 60 min, the setting used here, answers per call (α/η) was
stable at fine spacings (0.62 at 30 min; 0.65 at 60 min) and increased at
coarser spacings (0.72 at 120 min; 0.75 at 180 min), consistent with
unresolved background variation being absorbed by the self-exciting
component. With ρ = 30 min, estimates were higher at the finest spacings
(0.87 at 15 min; 0.80 at 30 min) and converged with the ρ = 60 min arm by
60 min (0.69 vs. 0.65). Across all settings, 62–87% of calls were attributed
to answering. The decay parameter η had not fully converged in four of the
eight configurations, so differences smaller than about 0.05 should not be
interpreted.

**Table S#.** Answers per call (α/η) by GP range and grid spacing: posterior
mean (95% HPD interval). NS01, 7-month window; 101,000 iterations, first third
discarded as burn-in.

| Grid spacing (min) | ρ = 30 min          | ρ = 60 min          |
|-------------------:|---------------------|---------------------|
| 15                 | 0.87 (0.85–0.90)    | —                   |
| 30                 | 0.80 (0.76–0.83)    | 0.62 (0.57–0.68)    |
| 60                 | 0.69 (0.65–0.73)    | 0.65 (0.62–0.68)    |
| 90                 | 0.70 (0.66–0.74)    | —                   |
| 120                | —                   | 0.72 (0.69–0.74)    |
| 180                | —                   | 0.75 (0.73–0.77)    |

## Discussion

The split between background and answering depends partly on how flexible
the background model is (Supplement S#); our qualitative conclusion that most
calls are answers held across all settings we tested.

## Figure caption

**Figure S#.** Posterior means and 95% HPD intervals against GP grid spacing
(log scale), by GP range ρ. (a) log δ; (b) α; (c) answers per call (α/η), the
expected number of answering calls triggered per call. η had not fully
converged in four configurations, so differences in (c) smaller than about
0.05 should not be interpreted.

---

## Notes (not for the paper)

- η was still drifting in combos ρ60/s30, ρ60/s60, ρ30/s60 and ρ30/s90.
- The production setting (ρ = 60, sback = 20) is not in the grid. A
  separate benchmark-window chain at that setting gave 0.62 (0.57–0.69), in
  line with ρ60/s30, but it isn't in `posterior_summary.csv`, so the text
  above doesn't cite it.
- The benchmark used the 7-month window. The paper's main fits use the
  5-month window. A 5-month rerun is planned for after submission, in case a
  reviewer asks.
