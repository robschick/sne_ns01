# Cluster disk cleanup: `/hpc/group/schicklab`

Login banner said `955GiB (93%) used of 1.0TiB`. This runbook finds what is big
and builds a list of candidates to delete. **Nothing here deletes anything until
Step 6**, and Step 6 works only from a list you have read.

Run these on a **compute node** (`srun --pty bash`), not the login node: `du`
and `find` over 1 TB take a while and get killed on login nodes.

Paths used below:
- `G=/hpc/group/schicklab` is the group space with the quota.
- `$G/sne_dev` is the code repo plus derived outputs (`loglik/ lam/ num/ rtct/`).
- `$G/sne_ns01/fit/<buoy>/` is the **archive mirror of the fits**.
- `/work/rss10/sne_ns01/` is scratch. It doesn't count against this quota, it
  isn't backed up, and it gets purged. **Don't delete an `/hpc` fit because
  `/work` "also has it".**

---

## Step 1: Set the variable

```sh
G=/hpc/group/schicklab
```

## Step 2: Top-level breakdown (who or what is using the space)

```sh
du -h --max-depth=1 $G 2>/dev/null | sort -h | tail -n 20
```

Check who owns each top-level directory. Other lab members' space isn't yours
to clean, so ask them.

```sh
ls -l $G
```

## Step 3: Drill into the biggest directory (repeat as needed)

Replace `sne_dev` with whichever directory Step 2 shows on top.

```sh
du -h --max-depth=2 $G/sne_dev 2>/dev/null | sort -h | tail -n 25
```

```sh
du -h --max-depth=2 $G/sne_ns01 2>/dev/null | sort -h | tail -n 25
```

If `ncdu` exists it lets you browse interactively, which is faster for this
step. Use `-r` (read-only) so a stray `d` keypress can't delete anything:

```sh
module avail ncdu
```

```sh
ncdu -r $G
```

## Step 4: Largest individual files (with dates)

All files over 2 GB, biggest last, written to a list in your home directory:

```sh
find $G -type f -size +2G -printf '%s\t%TY-%Tm-%Td\t%u\t%p\n' 2>/dev/null | sort -n | numfmt --to=iec --field=1 > ~/big_files.tsv
```

```sh
tail -n 40 ~/big_files.tsv
```

The total the list covers, to see how much of the 955 GiB is "a few huge files":

```sh
find $G -type f -size +2G -printf '%s\n' 2>/dev/null | awk '{s+=$1} END {printf "%.1f GiB\n", s/2^30}'
```

## Step 5: Look for the usual suspects

**a. Window-suffixed backups and superseded fits.** These are the most likely
large wins:

```sh
find $G -type f \( -name '*.7mo*' -o -name '*.MIXED*' -o -name '*7mo-aug*' -o -name '*.bak' -o -name '*.old' \) -printf '%s\t%TY-%Tm-%Td\t%p\n' 2>/dev/null | sort -n | numfmt --to=iec --field=1
```

**b. Every fit object, to spot duplicates and old vintages:**

```sh
find $G -type f -name '*LGCPSE*' -printf '%s\t%TY-%Tm-%Td\t%p\n' 2>/dev/null | sort -k3 | numfmt --to=iec --field=1
```

**c. Slurm logs, core dumps and R output files.** Each one is small, but they
add up in number:

```sh
find $G -type f \( -name 'slurm-*.out' -o -name 'core.*' -o -name '*.Rout' \) -printf '%s\n' 2>/dev/null | awk '{s+=$1; n++} END {printf "%d files, %.1f GiB\n", n, s/2^30}'
```

R temp directories (`Rtmp*`) are directories, not files, so list them separately:

```sh
find $G -type d -name 'Rtmp*' -prune -exec du -sh {} + 2>/dev/null | sort -h | tail -n 20
```

**d. Package and environment caches** (renv, conda, pip). These can be
rebuilt:

```sh
find $G -maxdepth 4 -type d \( -name renv -o -name .conda -o -name conda -o -name .cache -o -name envs \) -exec du -sh {} + 2>/dev/null | sort -h
```

**e. Git repo bloat:**

```sh
du -sh $G/sne_dev/.git
```

## Step 6: Decide, then delete from a reviewed list

What to keep and what's probably safe, based on project history:

| Category | Verdict |
|---|---|
| `*LGCPSE.7mo-aug.RData` (the mistaken Aug–Sep 7-month refits) | **Strong candidate.** 5-month is primary. Copy them off-cluster first if you want them as replicates. |
| `.7mo` / `.7mo-spline` / `.MIXED` derived outputs (`loglik/ lam/ num/ rtct/`) | **Candidate.** The 5-vs-7 comparison figures are already rendered. Exception: keep the 7-month `loglik/` if you still want the burn-in traceplots. |
| Final 150k NS01/NS02 fits and the clean COX01 fit | **Keep.** The paper depends on them. |
| The June (corrupted) COX01 fit | **Keep for now.** Table 3 / Fig 3a still use it until the paper is switched to the clean fit. |
| 100k NS01/NS02 fits, if the 150k resume wrote a separate file | **Candidate** once the 150k results are in the paper. |
| Slurm logs, core dumps, `Rtmp*` | **Safe.** |
| renv/conda caches | **Safe**, but they will rebuild on the next run. |

To free space without losing anything, copy it to the laptop or an external
drive, verify the copy, then delete. From the **laptop**:

```sh
rsync -avP --checksum dcc:/hpc/group/schicklab/sne_ns01/fit/ns01/ns01LGCPSE.7mo-aug.RData ~/archive/
```

To delete, write the paths you've decided on into a file, one per line, and
read it back first:

```sh
nano ~/to_delete.txt
```

To exit nano, press Ctrl+X, then Y, then Enter. Then remove blank lines (nano
often leaves one at the end, and `du` reports it as `invalid zero-length file name`):

```sh
sed -i '/^$/d' ~/to_delete.txt
```

```sh
cat -A ~/to_delete.txt
```

Each line should end in `$`, and no line should be only `$`.

Total size of the list (one `du` call, so the total covers every line; an
empty list reports 0):

```sh
tr '\n' '\0' < ~/to_delete.txt | du -ch --files0-from=- | tail -n 1
```

Delete the files (`-r` makes xargs do nothing if the list is empty):

```sh
xargs -r -d '\n' rm -v < ~/to_delete.txt
```

`rm -v` removes files only. Put directories such as `Rtmp*` in a separate
`~/to_delete_dirs.txt` and remove them recursively after reading that list:

```sh
xargs -r -d '\n' rm -rv < ~/to_delete_dirs.txt
```

Check the result (the banner updates at the next login):

```sh
du -sh $G
```

---

`du` reports disk usage, which on this filesystem is larger than the file sizes
`find -printf '%s'` gives (5 fits listed as 68G took 83G). The quota counts disk
usage, so trust the `du` totals.

`.RData` files are already gzip-compressed, so re-compressing them gains little.
Moving files is what frees space.
