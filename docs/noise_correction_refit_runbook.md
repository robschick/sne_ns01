# Runbook: refit NS02 and COX01 on the corrected noise (2026-12-22)

The NS02 and COX01 noise files carried recorder-calibration errors inside the
model window: NS02 read 6.02 dB too high from 2022-02-07 and 0.4 dB too low
until 2021-10-14, and COX01 read 1.0 dB too low from 2021-11-05 to 2022-02-22.
`00b_correctNoise.R` writes corrected copies, and `src/config.R` now reads
them. NS01 is not refit.

## Settings: start fresh, same lengths as the current fits

| buoy | iterations | burn | kept | start | memory |
|---|---|---|---|---|---|
| NS02 | 150,000 | 100,000 | 50,000 | fresh | 192 GB |
| COX01 | 100,000 | 75,000 | 25,000 | fresh | 128 GB |

The burns are already in `src/config.R`. NS02 needs `FIT_NITERS=150000`: the
default is 100,000, and `02_fitLGCPSE.R` stops if that isn't above the burn.

**Do not resume the old chains.** `FIT_RESUME=true` loads the saved fit after
the design matrix is built, and the fit file contains its own `Xm`. A resumed
chain therefore keeps the OLD noise, with no error, even when
`data/<buoy>.RData` is new (confirmed on a short test chain, 2026-12-22). It
would also append to draws from the old model.

A warm start (old end state, new `Xm`, no old draws) could save NS02 perhaps a
week, but it needs new code and a new burn. Fresh chains at the same lengths
keep the noise as the only change between the old and new results. Resuming a
NEW chain, e.g. after a crash, is safe.

## Expected run time

Worked out from past submission and finish dates, not from SLURM's `Elapsed`;
step 1 prints the real values.

| stage | NS02 | COX01 | basis |
|---|---|---|---|
| fit | 15–21 days | 1–1.5 days | NS02: 100k took ~14 days (Sep), the next 50k ~5 days (Oct). COX01: Aug 19–20 |
| loglik | ~4.5 days | under 2 days | NS02 job 60538834, ~11k iterations/day; Aug 22 |
| lam, num | under 1 day | under 2 days | Nov 3–4; Aug 21 |
| rtct | ~14 days | under 2 days | 13.6 days in Sep; Aug 22 |
| summaries | ~1.5 hours | under 1 hour | 1:17 for job 61971418 |
| **total** | **about 4.5–5 weeks** | **about 3–4 days** | plus queue time |

Started on Dec 23, COX01 is done around Dec 27. NS02's fit finishes around
Jan 7–13. Tables 2–3 and Figs 3–4 can follow a day or two later (step 11);
Fig 6 waits for rtct, around Jan 21–28.

Run cluster steps in `/hpc/group/schicklab/sne_dev`. Use a **login node** unless
a step says compute node.

---

# Part A: prepare

## 1. Cluster: nothing running, enough space

```bash
cd /hpc/group/schicklab/sne_dev
```

```bash
squeue -u rss10
```

No NS02 or COX01 job may be running or pending: that includes the 200k NS02
extension (part B of `docs/ns02_stage4_runbook.md`), which this refit replaces.
If there is one, stop here.

```bash
df -h /hpc/group/schicklab
```

The new fits add about 25 GB beside the old ones. If less than 50 GB is free,
stop and see "Disk space" at the end.

```bash
sacct -j 54672820,59422334,60538834,54672842,61014824 -X -o JobID,JobName%12,State,Elapsed
```

In order: NS02 fit to 100k, fit to 150k, loglik, rtct (Sep), rtct (Nov).

## 2. Cluster: update code

```bash
git status --short
```

This must print nothing. If it doesn't, stop and snapshot to a `node-wip` branch.

```bash
git checkout master
```

```bash
git pull
```

```bash
grep -n "noise_file\|burn = " src/config.R
```

NS02 and COX01 must name `_corrected.rds` files; the burns must be 100000
(NS01), 100000 (NS02) and 75000 (COX01).

```bash
unset BUOY FIT_RESUME FIT_NITERS RTCT_RESUME RTCT_THIN LL_BURN
```

`sbatch --export=ALL` passes your shell's variables to the jobs, so a leftover
one would change a run.

## 3. Laptop: copy the corrected noise to the cluster

`data/` isn't in git, so `git pull` doesn't bring these. From the repo root:

```bash
rsync -av data/ns02_rms_data_corrected.rds data/cox01_rms_data_corrected.rds rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/data/
```

## 4. Cluster: check the copies

```bash
md5sum data/ns02_rms_data_corrected.rds data/cox01_rms_data_corrected.rds
```

These must match exactly:

```
baa4e50f934fe685dcd3ef720b62358f  data/ns02_rms_data_corrected.rds
7674d0d53c3a6abd9911f944326728bf  data/cox01_rms_data_corrected.rds
```

---

# Part B: archive the old results

Everything from the old fits is renamed with `.oldnoise`. Renaming, not
copying, matters for two reasons:

- A finished fit is copied over `/hpc/.../fit/<buoy>/<buoy>LGCPSE.RData`.
- `src/config.R` picks the folder that already holds a fit of that name. With
  the old one still on `/hpc`, a new fit could write straight over it.

`mv -n` never overwrites an existing file.

## 5. Fits

```bash
ls -la /work/rss10/sne_ns01/fit/ns02/ /work/rss10/sne_ns01/fit/cox01/ /hpc/group/schicklab/sne_ns01/fit/ns02/ /hpc/group/schicklab/sne_ns01/fit/cox01/
```

`/work` may already have been purged. Both `/hpc` folders must hold
`<buoy>LGCPSE.RData`; if either doesn't, stop.

```bash
mv -n /hpc/group/schicklab/sne_ns01/fit/ns02/ns02LGCPSE.RData /hpc/group/schicklab/sne_ns01/fit/ns02/ns02LGCPSE.oldnoise.RData
```

```bash
mv -n /hpc/group/schicklab/sne_ns01/fit/cox01/cox01LGCPSE.RData /hpc/group/schicklab/sne_ns01/fit/cox01/cox01LGCPSE.oldnoise.RData
```

The next two may say "No such file or directory" if `/work` was purged. That's fine.

```bash
mv -n /work/rss10/sne_ns01/fit/ns02/ns02LGCPSE.RData /work/rss10/sne_ns01/fit/ns02/ns02LGCPSE.oldnoise.RData
```

```bash
mv -n /work/rss10/sne_ns01/fit/cox01/cox01LGCPSE.RData /work/rss10/sne_ns01/fit/cox01/cox01LGCPSE.oldnoise.RData
```

Make sure the scratch folders exist, so the new fits are written there:

```bash
mkdir -p /work/rss10/sne_ns01/fit/ns02 /work/rss10/sne_ns01/fit/cox01
```

```bash
ls /work/rss10/sne_ns01/fit/{ns02,cox01}/*LGCPSE.RData /hpc/group/schicklab/sne_ns01/fit/{ns02,cox01}/*LGCPSE.RData
```

All four must say "No such file or directory".

## 6. Data, stage-4 outputs and figures

```bash
for b in ns02 cox01; do mv -n data/$b.RData data/$b.oldnoise.RData; done
```

```bash
for b in ns02 cox01; do mv -n loglik/$b/${b}LGCPSE_loglik.RData loglik/$b/${b}LGCPSE_loglik.oldnoise.RData; done
```

```bash
for b in ns02 cox01; do mv -n lam/$b/LGCPSE_lam.RData lam/$b/LGCPSE_lam.oldnoise.RData; done
```

```bash
for b in ns02 cox01; do mv -n num/$b/${b}LGCPSEnum.RData num/$b/${b}LGCPSEnum.oldnoise.RData; done
```

```bash
for b in ns02 cox01; do mv -n rtct/$b/${b}LGCPSE_rtct.RData rtct/$b/${b}LGCPSE_rtct.oldnoise.RData; done
```

```bash
for b in ns02 cox01; do mv -n out/anim/${b}_params.rds out/anim/${b}_params.oldnoise.rds; done
```

```bash
for d in ns02 cox01 combined; do mv -nT fig/$d fig/$d.oldnoise; done
```

```bash
ls data/*.RData loglik/{ns02,cox01} lam/{ns02,cox01} num/{ns02,cox01} rtct/{ns02,cox01} fig
```

No NS02 or COX01 file should be left under its original name.

---

# Part C: rebuild the data and check it

## 7. Compute node: rebuild

```bash
srun --mem=32G --time=1:00:00 --pty bash
```

```bash
cd /hpc/group/schicklab/sne_dev
```

```bash
module load PROJ/6.3.2-rhel8 GDAL/3.2.1-rhel8 GEOS/3.9.1-rhel8 Boost/1.75-rhel8 R/4.1.1-rhel8
```

```bash
Rscript 01_data.R --buoy=ns02
```

```bash
Rscript 01_data.R --buoy=cox01
```

Each ends with a summary: window `2021-10-01 -> 2022-03-01`, and 33,611 (NS02)
or 6,098 (COX01) events in the window with 0 duplicates.

## 8. Compute node: confirm noise and window BEFORE fitting

```bash
Rscript src/check_noise_file.R --buoy=ns02
```

```bash
Rscript src/check_noise_file.R --buoy=cox01
```

Both must name the `_corrected.rds` file with the md5 from step 4, show
`noise window: 2021-10-01 00:00 to 2022-03-01 00:00`, and end with
`Noise file check: OK`. The last call is on 2022-02-27 at both sites. The
script fails if the `.RData` was built from any other noise file.

```bash
Rscript src/check_data_window.R --buoy=ns02
```

```bash
Rscript src/check_data_window.R --buoy=cox01
```

Expect `max_day` 150.0 (NS02) and 149.2 (COX01), `config_window=151 d`, and
`Data window check: OK`. **If any check fails, don't submit.**

```bash
exit
```

Leave the compute node before any `sbatch`; jobs submitted from inside it die
with "Unable to satisfy cpu bind request".

---

# Part D: fit

## 9. Login node: submit both fits

```bash
sbatch --mem=192G --export=ALL,BUOY=ns02,FIT_NITERS=150000,EXPECTED_BRANCH=master aci_fit.sh
```

```bash
sbatch --export=ALL,BUOY=cox01,EXPECTED_BRANCH=master aci_fit.sh
```

Note both job IDs. In the first hour, check each log:

```bash
grep -h "provenance\|data window\|resuming\|ERROR" out/lgcp_fit_<jobid>_lgcp_fit.log
```

It must show the right buoy, `branch=master` and the data window, and must
**not** show `resuming` or `ERROR`. Once sampling starts, the fit must be on
`/work`:

```bash
ls -la /work/rss10/sne_ns01/fit/ns02/ /work/rss10/sne_ns01/fit/cox01/
```

Progress is one line per 1,000 iterations (150 = done for NS02, 100 for COX01):

```bash
grep -c "Generated 1000 samples" out/lgcp_fit_<jobid>_lgcp_fit.log
```

If a job dies partway, resubmit it with `FIT_RESUME=true` added and the same
length (`FIT_NITERS=150000` for NS02, `FIT_NITERS=100000` for COX01). That
resumes the new chain. Check with `ls` first that the new `<buoy>LGCPSE.RData`
exists on `/work`.

---

# Part E: after each fit

Do this for each buoy as its fit finishes. COX01 will be weeks ahead.

## 10. Drift check (compute node)

```bash
srun --mem=128G --time=2:00:00 --pty bash
```

```bash
cd /hpc/group/schicklab/sne_dev
```

```bash
module load R/4.1.1-rhel8
```

COX01:

```bash
DRIFT_FROM=50000 Rscript 03_driftCheck.R --buoy=cox01
```

NS02:

```bash
DRIFT_FROM=50000 Rscript 03_driftCheck.R --buoy=ns02
```

```bash
exit
```

Paste the table to Claude before going on. Within the kept draws (COX01
75k–100k, NS02 100k–150k), alpha, eta, answers, noise and sst should move by no
more than about one posterior SD. The old NS02 fit was accepted with answers
per call easing from 0.564 to 0.547. If a chain is still trending, extend it
with `FIT_RESUME=true` and a larger `FIT_NITERS`, and raise the burn in
`src/config.R` by PR before stage 4.

## 11. Login node: loglik and stage 4

Shown for COX01; for NS02 change `cox01` to `ns02` and use the NS02 rtct line.
All four can run at once. Note the job IDs.

```bash
sbatch --export=ALL,BUOY=cox01 aci_ll.sh
```

```bash
sbatch --export=ALL,BUOY=cox01 aci_num.sh
```

```bash
sbatch --export=ALL,BUOY=cox01 aci_lam.sh
```

```bash
sbatch --export=ALL,BUOY=cox01 aci_rtct.sh
```

NS02's rtct took 13.6 days against a 14-day limit, so give it 21:

```bash
sbatch --time=21-00:00:00 --export=ALL,BUOY=ns02 aci_rtct.sh
```

If rtct dies partway, resubmit it with `RTCT_RESUME=true` added.

Also export the parameters (COX01, then NS02):

```bash
sbatch --mem=64G --export=ALL,BUOY=cox01 aci_param_export.sh
```

```bash
sbatch --mem=128G --export=ALL,BUOY=ns02 aci_param_export.sh
```

This is also the last check on the noise: it stops unless the noise column
inside the fit equals the one in the rebuilt data.

**NS02 Tables 2–3 early.** They need only the fits and `num`, not rtct. When
COX01 and NS02's `num` jobs are both done, on a compute node with
`--mem=192G` and the step 7 modules:

```bash
Rscript 05_sumCombined.R
```

## 12. Login node: summaries

COX01, with its job IDs. `ALL_BUOY=false` skips the cross-buoy tables and
figures, which would otherwise fail or mix fits:

```bash
sbatch --dependency=afterok:LL:NUM:LAM:RTCT --export=ALL,BUOYS=cox01,ALL_BUOY=false aci_sum.sh
```

NS02, last. This one builds the cross-buoy outputs too, so COX01 must be done:

```bash
sbatch --dependency=afterok:LL:NUM:LAM:RTCT --export=ALL,BUOYS=ns02 aci_sum.sh
```

SLURM rejects `afterok` on jobs that finished a while ago; leave those IDs out.
If one of the jobs fails, `scancel` the summary job, fix the failure and
resubmit. When it finishes:

```bash
tail -n 30 out/lgcp_sum_<jobid>_lgcp_sum.log
```

| Paper item | Script | File on the cluster | Needs |
|---|---|---|---|
| Table 2 | `05_sumCombined.R` | `fig/combined/combined_coeffs.csv` | fits |
| Table 3 | `05_sumCombined.R` | `fig/combined/combined_counts.csv` | fits, num |
| Fig 3 | `05_sumXB.R` | `fig/<buoy>/XB.pdf` | fit |
| Fig 4 | `05_sumLam.R` | `fig/<buoy>/LamTotalRug.pdf` | lam |
| Fig 6 | `05c_sumRTCTzoomAll.R` | `fig/combined/QQband_allbuoys.pdf` | rtct, all buoys |

NS01's column and panels come from its existing 150k fit.

---

# Part F: laptop

## 13. Keep the old results, then pull

```bash
for b in ns02 cox01; do mv -n data/$b.RData data/$b.oldnoise.RData; mv -n num/$b/${b}LGCPSEnum.RData num/$b/${b}LGCPSEnum.oldnoise.RData; mv -n lam/$b/LGCPSE_lam.RData lam/$b/LGCPSE_lam.oldnoise.RData; mv -n out/anim/${b}_params.rds out/anim/${b}_params.oldnoise.rds; done
```

```bash
mv -n fig/combined.final fig/combined.oldnoise
```

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/fig/combined/" fig/combined.final/
```

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/fig/ns02/" fig/ns02.corrnoise/
```

```bash
rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/fig/cox01/" fig/cox01.corrnoise/
```

```bash
for b in ns02 cox01; do for f in data/$b.RData num/$b/${b}LGCPSEnum.RData lam/$b/LGCPSE_lam.RData out/anim/${b}_params.rds; do rsync -av "rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/$f" $f; done; done
```

## 14. Paper files

Tables 2 and 3 in the paper's column order:

```bash
Rscript 05d_paperTables.R --dir=fig/combined.final
```

The seasonal/daily version of Fig 3, if the paper uses it:

```bash
Rscript 05e_xbSplit.R
```

- **Fig 3:** `fig/cox01.corrnoise/XB.pdf`, `fig/ns01.150k/XB.pdf`,
  `fig/ns02.corrnoise/XB.pdf`, or `fig/combined.final/XB_split_allbuoys.pdf`.
- **Fig 4:** `LamTotalRug.pdf` from the same three folders.
- **Fig 6:** `fig/combined.final/QQband_allbuoys.pdf` (panels NS01, NS02, COX01).

Claude compares the new Tables 2–3 with `fig/combined.oldnoise/` before anything
goes to Overleaf. The noise coefficient is per SD of noise, and the SD itself
changed (NS02 5.31 to 4.61 dB, COX01 4.00 to 4.08 dB), so compare effects per dB
as well.

---

## Disk space

`/hpc/group/schicklab/sne_ns01/fit/ns02/ns02LGCPSE.150k.RData` is probably a
second copy of the old NS02 fit (15 GB). This prints nothing if they're identical:

```bash
cmp /hpc/group/schicklab/sne_ns01/fit/ns02/ns02LGCPSE.150k.RData /hpc/group/schicklab/sne_ns01/fit/ns02/ns02LGCPSE.oldnoise.RData
```

If so, one of the two can be deleted. That's your call; nothing here deletes it.
