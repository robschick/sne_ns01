# Benchmark: add answers per call (α/η) to the summary

The GP-resolution benchmark report treated α as the branching ratio. The
triggering kernel is `alpha * exp(-eta * t)` (`src/RcppFtns.cpp`, `comph`), so
the branching ratio, meaning expected answers per call, is **α/η**.
`src/benchmark_summary.R` now writes α/η per draw to `posterior_summary.csv`
as the parameter `answers_per_call`. That gives a valid 95% HPD interval, which
a ratio of posterior means can't. The summary has to run on the cluster
because it loads the Phase 2 chains, which include the W field.

After this runbook, `src/benchmark_leakage.R` on the laptop draws the third
panel (answers per call against grid spacing), and the report text can be
rewritten from the new CSV.

Run Steps 1–5 on the cluster and Steps 6–7 on the laptop.

> **Dec 8, 2026: the cluster chains were purged, so this was done on the laptop instead.**
> `fit/ns01/benchmark/` on the laptop still holds all 8 Phase 2 chains (45 GB).
> `src/benchmark_answers_per_call.R` loads each one in its own R process and
> appends the `answers_per_call` rows to `fig/ns01/benchmark/posterior_summary.csv`.
> It checks each chain's α mean against the CSV first, and it takes about 4
> minutes. Use the cluster steps below only if the benchmark is refit there.
>
> ```sh
> Rscript src/benchmark_answers_per_call.R
> ```

---

## Step 1: Check the chains still exist (login node)

`/work` is scratch and gets purged. These chains date from June 2026.

```sh
ls -la /work/rss10/sne_ns01/fit/ns01/benchmark/*/phase2_fit.RData
```

You should see 8 files, one per `rho*_sback*` folder. **If they're gone, stop
here.** The α/η intervals would need the benchmark refit. A rough version
without intervals can still be made from the existing CSV on the laptop.

## Step 2: Update the code (login node)

```sh
cd /hpc/group/schicklab/sne_dev
```

```sh
git status --short
```

If this lists modified tracked files (` M`), the node has drifted. Snapshot it
first (see the reset recipe in the GitHub sync notes) rather than pulling over
it. Otherwise:

```sh
git pull
```

```sh
grep -c answers_per_call src/benchmark_summary.R
```

It should print `2` or more.

## Step 3: Start an interactive session

The summary loads each chain with its W field, which takes several GB per
combo.

```sh
srun --mem=128G --time=3:00:00 --pty bash
```

```sh
cd /hpc/group/schicklab/sne_dev
```

## Step 4: Run the summary

Pass `--buoy=ns01`. The cluster shell exports `BUOY=cox01`, and without the
flag the script finds no results.

```sh
Rscript src/benchmark_summary.R --buoy=ns01 2>&1 | tail -n 20
```

It ends with `=== Summary complete ===`. It rewrites everything in
`fig/ns01/benchmark/` from the same chains, so all values except the new rows
are unchanged.

## Step 5: Check the new rows

```sh
grep answers_per_call fig/ns01/benchmark/posterior_summary.csv | cut -d, -f2,3,6,8,9
```

You should see 8 lines with columns rho, sback, mean, lb95 and ub95. The means
should be roughly 0.6–0.9.

Then `exit` the interactive session.

## Step 6: Pull to the laptop

```sh
mkdir -p fig/ns01/benchmark
```

```sh
rsync -avz rss10@dcc-login.oit.duke.edu:/hpc/group/schicklab/sne_dev/fig/ns01/benchmark/ ./fig/ns01/benchmark/
```

## Step 7: Draw the figure (laptop)

```sh
Rscript src/benchmark_leakage.R
```

It should no longer print "No answers_per_call rows". The figure
`fig/ns01/benchmark/signal_leakage_by_sback.pdf` now has three panels:
a) log δ, b) α, c) answers per call.

Then the report text gets rewritten from the new CSV. That's a separate PR.
