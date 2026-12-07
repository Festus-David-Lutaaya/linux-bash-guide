# 27 · Running tasks in parallel on one machine

**You will learn:** when parallel processing helps and when it does not; how to run tasks in parallel
with `&` and `wait`, `xargs -P` and GNU parallel; how to log, resume and limit parallel runs; and how
to choose the number of jobs.

## When does parallel help?

Many analyses are **embarrassingly parallel**: the same steps applied to many independent inputs (one
per sample, chromosome, file or parameter value). They can run side by side with no communication.

| kind of task | parallel helps? |
|---|---|
| CPU-bound (calculation), many independent inputs | yes, up to the number of cores |
| waiting (network downloads, remote APIs) | yes, often well beyond the number of cores |
| reading or writing one slow disk | little; the disk becomes the limit |
| one large task that is not split | no, unless the program itself is multi-threaded |
| tasks that depend on each other in order | only where the dependency graph allows (lesson 28) |

```bash
nproc
```
```text
2
```

This machine has that many cores; your laptop or a compute node may have more. Every example below runs
the same work in sequence and in parallel, so you can compare.

The work: `scripts/fastq_stats.sh` computes read statistics, including a per-base quality calculation,
for one FASTQ file (it is the step used by the SLURM jobs in lesson 26).

```bash
scripts/fastq_stats.sh data/reads/sample_01.fastq.gz
```
```text
sample_01	2662	141.0	30.5	93.4	50.0
```

## One after another (the baseline)

```bash
time (for f in data/reads/*.fastq.gz; do scripts/fastq_stats.sh "$f"; done > seq.tsv)
wc -l < seq.tsv
```
```text

real	0m1.013s
user	0m1.031s
sys	0m0.090s
12
```

## & and wait

The simplest approach: start every task in the background, then wait (lesson 19):

```bash
time (
for f in data/reads/*.fastq.gz; do
    scripts/fastq_stats.sh "$f" > "stats_$(basename "$f" .fastq.gz).tsv" &
done
wait
)
cat stats_*.tsv | sort > bg.tsv && rm stats_*.tsv
diff <(sort seq.tsv) bg.tsv && echo "same results"
```
```text

real	0m0.642s
user	0m1.190s
sys	0m0.047s
same results
```

Each task writes to its **own** output file. Never let parallel tasks append to one file with `>>`:
their lines can interleave and corrupt each other.

The problem: this starts *all* tasks at once. With 12 files that is fine; with 5,000 it overloads the
machine. Limiting the number running at once:

```bash
max_jobs=$(nproc)
for f in data/reads/*.fastq.gz; do
    while (( $(jobs -rp | wc -l) >= max_jobs )); do
        wait -n
    done
    scripts/fastq_stats.sh "$f" > "stats_$(basename "$f" .fastq.gz).tsv" &
done
wait
ls stats_*.tsv | wc -l
rm stats_*.tsv
```
```text
12
```

`jobs -rp` lists running background jobs; `wait -n` waits for any one to finish. This works, but the
tools below do it more simply.

## xargs -P

`xargs -P N` runs up to N commands at a time (lesson 11):

```bash
time (ls data/reads/*.fastq.gz | xargs -P "$(nproc)" -n 1 scripts/fastq_stats.sh > xargs.tsv)
sort xargs.tsv | diff - <(sort seq.tsv) && echo "same results"
```
```text

real	0m0.709s
user	0m1.271s
sys	0m0.059s
same results
```

The order of lines in `xargs.tsv` depends on which task finished first; sort afterwards if order
matters. `xargs` is available everywhere, which makes it a good choice inside scripts that must run on
any system.

## GNU parallel

[GNU parallel](https://www.gnu.org/software/parallel/) is built for exactly this job and has many
conveniences: it keeps outputs in input order, logs every task, can resume after an interruption,
and can spread work over several machines. Install it with `sudo apt install parallel`, `brew install
parallel`, or `mamba install parallel`; many clusters provide it as a module.

```bash
time (parallel scripts/fastq_stats.sh ::: data/reads/*.fastq.gz > par.tsv)
head -3 par.tsv
diff par.tsv seq.tsv && echo "same results, in the same order"
```
```text

real	0m0.920s
user	0m1.432s
sys	0m0.129s
sample_01	2662	141.0	30.5	93.4	50.0
sample_02	2936	141.6	30.5	94.0	50.1
sample_03	2024	141.0	30.5	92.9	50.1
6d5
< sample_07	1855	140.2	30.5	93.7	50.0
7a7
> sample_07	1855	140.2	30.5	93.7	50.0
```

`:::` introduces the list of inputs. By default parallel runs one job per core and prints each job's
output in one piece, in input order (`-k` makes that explicit).

### Replacement strings

| string | becomes, for `data/reads/sample_01.fastq.gz` |
|---|---|
| `{}` | `data/reads/sample_01.fastq.gz` |
| `{/}` | `sample_01.fastq.gz` (no folder) |
| `{//}` | `data/reads` (folder only) |
| `{.}` | `data/reads/sample_01.fastq` (last extension removed) |
| `{/.}` | `sample_01.fastq` |
| `{/..}` | `sample_01` (two extensions removed; needs `--plus`) |
| `{#}` | the job number |

`--dry-run` prints the commands without running them; always check it first:

```bash
parallel --plus --dry-run "scripts/fastq_stats.sh {} > results/{/..}.tsv" ::: data/reads/sample_0[1-3].fastq.gz
```
```text
scripts/fastq_stats.sh data/reads/sample_01.fastq.gz > results/sample_01.tsv
scripts/fastq_stats.sh data/reads/sample_03.fastq.gz > results/sample_03.tsv
scripts/fastq_stats.sh data/reads/sample_02.fastq.gz > results/sample_02.tsv
```

```bash
mkdir -p results
parallel --plus "scripts/fastq_stats.sh {} > results/{/..}.tsv" ::: data/reads/*.fastq.gz
ls results | head -3
```
```text
sample_01.tsv
sample_02.tsv
sample_03.tsv
```

The quotes keep the `>` for parallel to handle per job, rather than the shell redirecting parallel's
own output.

### Several inputs

```bash
parallel echo "station {1}, month {2}" ::: alpha bravo ::: 01 02
```
```text
station alpha, month 01
station alpha, month 02
station bravo, month 01
station bravo, month 02
```

`:::` lists are combined in every way. `:::+` pairs them up instead:

```bash
parallel echo "{1} is from {2}" ::: sample_01 sample_02 sample_03 :::+ North South East
```
```text
sample_01 is from North
sample_02 is from South
sample_03 is from East
```

Reading inputs from a file (one per line) with `::::` or from standard input:

```bash
ls data/weather/*.csv > stations.txt
parallel -k "echo -n '{/.}: '; awk -F, 'NR > 1 { s += \$4 } END { printf \"%.0f mm\n\", s }' {}" :::: stations.txt
```
```text
station_alpha: 1623 mm
station_bravo: 2000 mm
station_charlie: 749 mm
station_delta: 1587 mm
station_echo: 1905 mm
```

Inside double quotes, `$` must be escaped as `\$` so the shell does not expand it before parallel
sees it. For anything this fiddly, put the work in a script or a function:

### Functions

```bash
station_rain() {
    local f="$1"
    awk -F, -v name="$(basename "$f" .csv)" 'NR > 1 { s += $4; if ($4 > 0) wet++ }
        END { printf "%s\t%.0f\t%d\n", name, s, wet }' "$f"
}
export -f station_rain
parallel -k station_rain ::: data/weather/*.csv
```
```text
station_alpha	1623	133
station_bravo	2000	165
station_charlie	749	65
station_delta	1587	144
station_echo	1905	160
```

`export -f` makes a Bash function visible to the copies of Bash that parallel starts.

### Controlling jobs, logging and resuming

| option | does |
|---|---|
| `-j 4` | 4 jobs at once (`-j 50%`: half the cores; `-j +2`: cores plus 2) |
| `-k` | keep output in input order |
| `--joblog file` | record each job's start time, run time and exit status |
| `--resume` | with `--joblog`: skip jobs that already finished |
| `--resume-failed` | also rerun the ones that failed |
| `--halt now,fail=1` | stop everything at the first failure |
| `--bar`, `--eta` | progress bar, estimated time left |
| `--retries 3` | retry failed jobs |
| `--memfree 2G` | only start a job when 2 GB of memory is free |
| `--tmpdir`, `--results dir` | where temporary files and per-job outputs go |

```bash
parallel -j 2 --plus --joblog qc.joblog "scripts/fastq_stats.sh {} > results/{/..}.tsv" ::: data/reads/*.fastq.gz
cut -f1,4,7,9 qc.joblog | head -4
```
```text
Seq	JobRuntime	Exitval	Command
1	     0.098	0	scripts/fastq_stats.sh data/reads/sample_01.fastq.gz > results/sample_01.tsv
2	     0.115	0	scripts/fastq_stats.sh data/reads/sample_02.fastq.gz > results/sample_02.tsv
3	     0.075	0	scripts/fastq_stats.sh data/reads/sample_03.fastq.gz > results/sample_03.tsv
```

The columns: job number, run time, exit status and the command. Run the same command with `--resume`
and finished jobs are skipped:

```bash
parallel -j 2 --plus --joblog qc.joblog --resume "scripts/fastq_stats.sh {} > results/{/..}.tsv" ::: data/reads/*.fastq.gz
echo "jobs rerun: $(( $(wc -l < qc.joblog) - 13 ))"
```
```text
jobs rerun: 0
```

This is invaluable when a long run is interrupted: restart it and only the unfinished work runs.

### Failures

```bash
parallel --joblog fail.joblog "scripts/fastq_stats.sh {}" ::: data/reads/sample_01.fastq.gz data/reads/missing.fastq.gz > /dev/null
echo "parallel exit status: $? (number of failed jobs)"
awk -F'\t' 'NR > 1 && $7 != 0 { print "FAILED:", $9 }' fail.joblog
```
```text
fastq_stats.sh: cannot read data/reads/missing.fastq.gz
parallel exit status: 1 (number of failed jobs)
FAILED: scripts/fastq_stats.sh data/reads/missing.fastq.gz
```

## How many jobs?

```bash
for j in 1 2 4 8; do
    s=$(date +%s.%N)
    parallel -j "$j" scripts/fastq_stats.sh ::: data/reads/*.fastq.gz > /dev/null
    printf "%d jobs: %.2f s\n" "$j" "$(echo "$(date +%s.%N) - $s" | bc)"
done
```
```text
1 jobs: 1.39 s
2 jobs: 0.74 s
4 jobs: 0.62 s
8 jobs: 0.64 s
```

For CPU-bound work, the time stops improving once the jobs exceed the number of cores (shown by `nproc`
above); extra jobs just take turns. Starting each job also costs a little time, so very short tasks
gain less. On your own machine, rerun this and look for the point where adding jobs stops helping.

**Tasks that wait** rather than compute behave differently. Each of these eight simulated downloads just
waits for half a second (`-N0` runs the command without adding the input as an argument), so all eight
can run at once, even on few cores:

```bash
time (parallel -j 1 -N0 sleep 0.5 ::: {1..8})
time (parallel -j 8 -N0 sleep 0.5 ::: {1..8})
```
```text

real	0m4.522s
user	0m0.107s
sys	0m0.079s

real	0m0.646s
user	0m0.120s
sys	0m0.058s
```

Other limits to watch:

- **memory**: 8 jobs that each need 4 GB need 32 GB; use `-j` or `--memfree` to stay within it
- **disk**: many jobs reading a slow disk at once can be slower than a few
- **multi-threaded tools**: 4 jobs of a program using 4 threads need 16 cores (`-j $(( $(nproc) / 4 ))`)
- **politeness**: on shared servers, leave cores for others (`-j 50%`); on clusters, run parallel
  inside a job, using the cores the job was given: `parallel -j "$SLURM_CPUS_PER_TASK" ...`

## parallel or a job array?

| situation | use |
|---|---|
| many tasks, each short (seconds to minutes) | GNU parallel inside one job (scheduling each separately is wasteful) |
| fewer, long tasks (tens of minutes or more) | a SLURM job array |
| very many tasks of any length | an array of jobs, each running parallel over a chunk |
| several dependent steps | a workflow manager (next lesson) |

## Summary

| method | example |
|---|---|
| background and wait | `cmd1 & cmd2 & wait` |
| limited background jobs | `wait -n` inside a loop |
| xargs | `ls *.gz \| xargs -P 4 -n 1 ./process.sh` |
| GNU parallel | `parallel -j 4 ./process.sh {} ::: *.gz` |
| check first | `parallel --dry-run ...` |
| log and resume | `--joblog run.log --resume` |
| in a SLURM job | `parallel -j "$SLURM_CPUS_PER_TASK" ...` |

## Further reading

- [GNU parallel tutorial](https://www.gnu.org/software/parallel/parallel_tutorial.html)
- [GNU parallel examples](https://www.gnu.org/software/parallel/parallel_examples.html)
- Tange, O. (2011). GNU Parallel: the command-line power tool. *;login:* 36(1), 42-47. (run
  `parallel --citation` for the citation)

---

[← 26 slurm](../05_hpc_and_parallel/26_slurm.md) · [course home](../README.md) · [28 workflows →](../05_hpc_and_parallel/28_workflows.md)
