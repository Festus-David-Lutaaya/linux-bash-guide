# 26 · Running jobs with SLURM

**You will learn:** how to write and submit SLURM batch jobs; monitor, cancel and review them; run
interactive sessions; use job arrays to process many samples; chain jobs with dependencies; request
threads, memory and GPUs correctly; and diagnose failed jobs.

SLURM needs a cluster, so the scheduler's outputs below are typical examples rather than live runs. The
job scripts are in this repository's `scripts/slurm/` folder, and the last part of the lesson runs their
logic locally, which is how you should test any job script before submitting it.

## A first job script

A job script is a Bash script with `#SBATCH` lines at the top. Bash treats them as comments; SLURM reads
them as options.

```bash
cat scripts/slurm/hello.sbatch
```
```text
#!/usr/bin/env bash
#SBATCH --job-name=hello
#SBATCH --time=00:05:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=1G
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# A first job: report where and with what resources it ran.
# Submit with:  mkdir -p logs && sbatch hello.sbatch

set -euo pipefail

echo "job ${SLURM_JOB_ID:-local} '${SLURM_JOB_NAME:-hello}' running on $(hostname)"
echo "started:      $(date)"
echo "cpus given:   ${SLURM_CPUS_PER_TASK:-1}"
echo "memory given: ${SLURM_MEM_PER_NODE:-unknown} MB"
echo "working dir:  $(pwd)"
sleep 30
echo "finished:     $(date)"
```

### Common directives

| directive | meaning |
|---|---|
| `--job-name=qc` | a name, shown in the queue |
| `--time=02:30:00` | wall-time limit (also `1-12:00:00` for 1 day 12 hours) |
| `--cpus-per-task=8` | cores for a multi-threaded program |
| `--mem=16G` | memory for the whole job on the node |
| `--mem-per-cpu=2G` | memory per core (instead of `--mem`) |
| `--partition=short` | which queue (partition) to use; names are site-specific |
| `--account=project123` | which allocation to charge, where required |
| `--output=logs/%x_%j.out` | standard output file: `%x` job name, `%j` job ID |
| `--error=logs/%x_%j.err` | standard error file (omit to combine with output) |
| `--array=1-100%10` | a job array (below) |
| `--dependency=afterok:12345` | start only after job 12345 succeeds |
| `--gres=gpu:1` | one GPU (sometimes `--gpus=1`) |
| `--nodes=1 --ntasks=1` | one task on one node: the normal case |
| `--mail-type=END,FAIL --mail-user=you@example.org` | email when the job ends or fails |

Options can also be given on the command line, where they override the script:
`sbatch --time=00:10:00 --mem=2G hello.sbatch`.

## Submitting and monitoring

```bash
mkdir -p logs            # SLURM does not create the log folder: the job fails if it is missing
sbatch scripts/slurm/hello.sbatch
```

```text
Submitted batch job 4815162
```

```bash
squeue -u $USER
```

```text
  JOBID PARTITION     NAME     USER ST       TIME  NODES NODELIST(REASON)
4815162     short    hello  learner PD       0:00      1 (Priority)
```

| `ST` | state |
|---|---|
| `PD` | pending: waiting for resources (the reason is in brackets) |
| `R` | running |
| `CG` | completing |
| `CD`, `F`, `TO`, `OOM`, `CA` | completed, failed, timed out, out of memory, cancelled (in `sacct`) |

Common pending reasons: `(Priority)` other jobs are ahead; `(Resources)` waiting for a node with enough
free; `(QOSMaxJobsPerUserLimit)` you hit a per-user limit; `(ReqNodeNotAvail)` maintenance.

```bash
squeue -u $USER --start           # estimated start times
scancel 4815162                   # cancel one job
scancel -u $USER                  # cancel all your jobs (careful)
scontrol show job 4815162         # every detail of a job
sinfo -s                          # partitions and how busy they are
```

When the job has finished, read its log:

```bash
cat logs/hello_4815162.out
```

```text
job 4815162 'hello' running on node042
started:      Mon Mar 17 10:02:11 EAT 2025
cpus given:   1
memory given: 1024 MB
working dir:  /home/learner/course
finished:     Mon Mar 17 10:02:41 EAT 2025
```

The job starts in the folder you submitted from, with the environment you had at submission. Load
modules and activate environments **inside** the script, so the job does not depend on your session.

## Accounting: what did the job use?

```bash
sacct -j 4815162 --format=JobID,JobName,State,Elapsed,TotalCPU,MaxRSS,ReqMem,ExitCode
```

```text
JobID           JobName      State    Elapsed   TotalCPU     MaxRSS     ReqMem ExitCode
------------ ---------- ---------- ---------- ---------- ---------- ---------- --------
4815162           hello  COMPLETED   00:00:30  00:00.021                    1G      0:0
4815162.bat+      batch  COMPLETED   00:00:30  00:00.021      1244K                 0:0
```

`seff` (where installed) summarises efficiency:

```bash
seff 4815162
```

```text
Job ID: 4815162
State: COMPLETED (exit code 0)
Cores: 1
CPU Utilized: 00:00:00
CPU Efficiency: 0.07% of 00:00:30 core-walltime
Job Wall-clock time: 00:00:30
Memory Utilized: 1.21 MB
Memory Efficiency: 0.12% of 1.00 GB
```

Low CPU efficiency here is expected (the job mostly slept). For real jobs, aim for high CPU efficiency
and memory use around 60-80% of the request; adjust the next submission accordingly.

## Interactive jobs

For exploring data, debugging or running a notebook, get a shell on a compute node:

```bash
srun --cpus-per-task=4 --mem=8G --time=01:00:00 --pty bash
```

```text
srun: job 4815170 queued and waiting for resources
srun: job 4815170 has been allocated resources
learner@node017:~/course$
```

The prompt now shows a compute node. Everything you type runs there until you `exit`. Some sites use
`salloc` (allocate, then run `srun` commands inside), or provide Open OnDemand, a web portal for
Jupyter and RStudio sessions on compute nodes.

## Multi-threaded jobs

A program that uses threads (most bioinformatics tools with a `--threads` option) needs one task with
several CPUs on one node. Pass the number SLURM gave you to the program:

```bash
cat scripts/slurm/threaded.sbatch
```
```text
#!/usr/bin/env bash
#SBATCH --job-name=compress
#SBATCH --time=01:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=8G
#SBATCH --output=logs/%x_%j.out

# A multi-threaded job: one program using several cores on one node.
# Always use the number of cores the scheduler gave you, never a fixed number.

set -euo pipefail

threads="${SLURM_CPUS_PER_TASK:-1}"
echo "using $threads threads"

# example: compress every .fastq file in a folder with pigz (parallel gzip)
for f in "${1:-data}"/*.fastq; do
    [[ -e "$f" ]] || continue
    pigz -p "$threads" "$f"
done
```

Do not confuse `--cpus-per-task` (threads of one program: the usual case) with `--ntasks` (separate
processes, as used by MPI programs that run across several nodes with `srun`).

## Job arrays: many samples, one script

A **job array** runs the same script many times; each copy (task) gets a different
`SLURM_ARRAY_TASK_ID`. It is the standard way to process many samples: one submission, one line in the
queue, and SLURM runs as many tasks at once as resources allow.

```bash
cat scripts/slurm/qc_array.sbatch
```
```text
#!/usr/bin/env bash
#SBATCH --job-name=qc
#SBATCH --array=1-12%4
#SBATCH --time=00:20:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=2G
#SBATCH --output=logs/%x_%A_%a.out
#SBATCH --error=logs/%x_%A_%a.err

# One array task per sample. Task N processes line N of samples.txt.
#
#   ls data/reads/*.fastq.gz > samples.txt
#   mkdir -p logs results/qc
#   sbatch --array=1-$(wc -l < samples.txt)%4 qc_array.sbatch
#
# %4 means at most 4 tasks run at the same time.
# Outside a cluster, test one task with:  SLURM_ARRAY_TASK_ID=3 bash qc_array.sbatch

set -euo pipefail

task="${SLURM_ARRAY_TASK_ID:?run as an array job, or set SLURM_ARRAY_TASK_ID}"
samples="${SAMPLES:-samples.txt}"
outdir="${OUTDIR:-results/qc}"
stats="${STATS_SCRIPT:-scripts/fastq_stats.sh}"

file=$(sed -n "${task}p" "$samples")
[[ -n "$file" ]] || { echo "no line $task in $samples" >&2; exit 1; }

name=$(basename "$file" .fastq.gz)
mkdir -p "$outdir"

echo "[$(date '+%F %T')] task $task: $name on $(hostname)"
"$stats" "$file" > "$outdir/$name.tsv.part"
mv "$outdir/$name.tsv.part" "$outdir/$name.tsv"
echo "[$(date '+%F %T')] task $task: done"
```

The key lines map the task number to a sample: line N of `samples.txt` is task N.

| array option | runs |
|---|---|
| `--array=1-12` | tasks 1 to 12 |
| `--array=1-200%20` | 200 tasks, at most 20 running at once |
| `--array=1,4,9` | only these tasks (for example to rerun failures) |
| `--array=0-90:10` | 0, 10, 20, ... 90 |

In file names, `%A` is the array's job ID and `%a` the task number, so each task gets its own log.

```bash
ls data/reads/*.fastq.gz > samples.txt
mkdir -p logs results/qc
sbatch --array=1-$(wc -l < samples.txt)%4 scripts/slurm/qc_array.sbatch
squeue -u $USER
```

```text
       JOBID PARTITION   NAME     USER ST   TIME  NODES NODELIST(REASON)
4815200_[5-12%4] short     qc  learner PD   0:00      1 (JobArrayTaskLimit)
   4815200_1     short     qc  learner  R   0:04      1 node021
   4815200_2     short     qc  learner  R   0:04      1 node021
   4815200_3     short     qc  learner  R   0:04      1 node022
   4815200_4     short     qc  learner  R   0:04      1 node022
```

Finding and rerunning failed tasks:

```bash
sacct -j 4815200 --format=JobID,State,ExitCode | grep -v COMPLETED
sbatch --array=7,11 scripts/slurm/qc_array.sbatch
```

## Dependencies: pipelines of jobs

`--dependency` makes a job wait for others. `--parsable` makes `sbatch` print only the job ID, so a
script can capture it:

```bash
cat scripts/slurm/submit_pipeline.sh
```
```text
#!/usr/bin/env bash
#
# submit_pipeline.sh - submit the QC array, then a merge job that waits for it.
# Run on the cluster's login node from the project folder.

set -euo pipefail

ls data/reads/*.fastq.gz > samples.txt
n=$(wc -l < samples.txt)
mkdir -p logs results/qc

array_id=$(sbatch --parsable --array=1-"$n"%4 scripts/slurm/qc_array.sbatch)
echo "submitted QC array job $array_id with $n tasks"

merge_id=$(sbatch --parsable --dependency=afterok:"$array_id" scripts/slurm/merge.sbatch)
echo "submitted merge job $merge_id (starts when all of $array_id succeed)"

echo "watch with:  squeue -u $USER"
```

| dependency | starts when the listed jobs |
|---|---|
| `afterok:ID` | all finished successfully |
| `afterany:ID` | all finished, whatever the result |
| `afternotok:ID` | at least one failed (for clean-up or alerts) |
| `after:ID` | have started |
| `singleton` | no other job with the same name of yours is running |

For anything beyond two or three steps, a workflow manager (lesson 28) does this bookkeeping for you.

## GPUs

```bash
#SBATCH --partition=gpu
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G

nvidia-smi                       # inside the job: confirm the GPU is visible
```

## Why did my job fail?

| sign | cause | fix |
|---|---|---|
| state `OUT_OF_MEMORY`, or "oom-kill" in the log | memory limit reached | raise `--mem` after checking `MaxRSS` |
| state `TIMEOUT`, "DUE TO TIME LIMIT" | wall time reached | raise `--time`; make the job resumable |
| fails at once, no log file | the `logs/` folder does not exist | `mkdir -p logs` before `sbatch` |
| `command not found` | module or environment not loaded inside the script | add `module load` or `conda activate` to the script |
| `No such file or directory` | relative path from a different folder | use absolute paths or `cd` in the script |
| `\r: command not found`, `$'\r'` | script edited on Windows | `dos2unix script.sh` or `sed -i 's/\r$//'` |
| pending for days | asking for more than any node has, or a busy partition | check `sinfo`; request less; use another partition |

## Testing job scripts locally

A job script is a normal Bash script, so you can run its logic directly by setting the variables SLURM
would provide. Here, task 11 of the array:

```bash
ls data/reads/*.fastq.gz > samples.txt
SLURM_ARRAY_TASK_ID=11 bash scripts/slurm/qc_array.sbatch
cat results/qc/sample_11.tsv
```
```text
[2026-12-07 20:50:47] task 11: sample_11 on vm
[2026-12-07 20:50:47] task 11: done
sample_11	1774	141.9	20.5	0.0	49.9
```

Run all twelve tasks the way the scheduler would, then the merge step:

```bash
for i in $(seq 1 "$(wc -l < samples.txt)"); do
    SLURM_ARRAY_TASK_ID=$i bash scripts/slurm/qc_array.sbatch > /dev/null
done
bash scripts/slurm/merge.sbatch
column -t results/qc_summary.tsv
```
```text
wrote results/qc_summary.tsv: 12 samples, 1 failed
sample     reads  mean_length  mean_quality  pct_reads_q30  gc_percent  status
sample_01  2662   141.0        30.5          93.4           50.0        pass
sample_02  2936   141.6        30.5          94.0           50.1        pass
sample_03  2024   141.0        30.5          92.9           50.1        pass
sample_04  1679   141.2        30.5          92.9           50.2        pass
sample_05  2077   140.9        30.5          93.2           50.0        pass
sample_06  1801   141.5        30.5          93.1           50.2        pass
sample_07  1855   140.2        30.5          93.7           50.0        pass
sample_08  2233   140.4        30.5          93.2           50.0        pass
sample_09  2650   140.6        30.5          93.8           50.1        pass
sample_10  1974   141.0        30.5          94.0           49.9        pass
sample_11  1774   141.9        20.5          0.0            49.9        FAIL
sample_12  2617   140.7        30.5          93.8           50.0        pass
```

Sample 11's reads have much lower base quality and fail the check: in a real project you would look at
why before analysing it further. On the cluster, the same scripts run unchanged, with SLURM supplying
the task numbers and resources.

Before submitting hundreds of tasks, also:

```bash
bash -n scripts/slurm/qc_array.sbatch && echo "syntax OK"
shellcheck scripts/slurm/*.sbatch && echo "shellcheck OK"
```
```text
syntax OK
shellcheck OK
```

then submit **one** task (`sbatch --array=1 ...`), check its log and `sacct`, and only then the rest.

## PBS and SGE equivalents

| SLURM | PBS | SGE |
|---|---|---|
| `#SBATCH --time=02:00:00` | `#PBS -l walltime=02:00:00` | `#$ -l h_rt=02:00:00` |
| `#SBATCH --cpus-per-task=8` | `#PBS -l nodes=1:ppn=8` (or `select=1:ncpus=8`) | `#$ -pe smp 8` |
| `#SBATCH --mem=16G` | `#PBS -l mem=16gb` | `#$ -l h_vmem=2G` (per core) |
| `#SBATCH --array=1-10` | `#PBS -J 1-10` (or `-t 1-10`) | `#$ -t 1-10` |
| `$SLURM_ARRAY_TASK_ID` | `$PBS_ARRAY_INDEX` (or `$PBS_ARRAYID`) | `$SGE_TASK_ID` |
| `$SLURM_CPUS_PER_TASK` | `$NCPUS` or `$PBS_NUM_PPN` | `$NSLOTS` |

## Summary

| task | command |
|---|---|
| submit | `sbatch job.sh`, `sbatch --parsable ...` |
| queue | `squeue -u $USER`, `squeue --start` |
| cancel | `scancel ID`, `scancel -u $USER` |
| afterwards | `sacct -j ID --format=...`, `seff ID` |
| interactive | `srun --cpus-per-task=4 --mem=8G --time=1:00:00 --pty bash` |
| many samples | `--array=1-N%M` with `sed -n "${SLURM_ARRAY_TASK_ID}p" samples.txt` |
| chain jobs | `--dependency=afterok:ID` |
| threads | `--cpus-per-task=N`, then `--threads "$SLURM_CPUS_PER_TASK"` |
| test locally | `SLURM_ARRAY_TASK_ID=3 bash job.sbatch` |

## Further reading

- [SLURM quick start user guide](https://slurm.schedmd.com/quickstart.html)
- [sbatch manual](https://slurm.schedmd.com/sbatch.html)
- [SLURM job arrays](https://slurm.schedmd.com/job_array.html)
- [Rosetta stone of workload managers (PDF)](https://slurm.schedmd.com/rosetta.pdf)

---

[← 25 hpc concepts](../05_hpc_and_parallel/25_hpc_concepts.md) · [course home](../README.md) · [27 parallel processing →](../05_hpc_and_parallel/27_parallel_processing.md)
