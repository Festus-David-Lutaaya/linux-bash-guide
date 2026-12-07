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

```bash run
cat scripts/slurm/hello.sbatch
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

```bash run
cat scripts/slurm/threaded.sbatch
```

Do not confuse `--cpus-per-task` (threads of one program: the usual case) with `--ntasks` (separate
processes, as used by MPI programs that run across several nodes with `srun`).

## Job arrays: many samples, one script

A **job array** runs the same script many times; each copy (task) gets a different
`SLURM_ARRAY_TASK_ID`. It is the standard way to process many samples: one submission, one line in the
queue, and SLURM runs as many tasks at once as resources allow.

```bash run
cat scripts/slurm/qc_array.sbatch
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

```bash run
cat scripts/slurm/submit_pipeline.sh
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

```bash run
ls data/reads/*.fastq.gz > samples.txt
SLURM_ARRAY_TASK_ID=11 bash scripts/slurm/qc_array.sbatch
cat results/qc/sample_11.tsv
```

Run all twelve tasks the way the scheduler would, then the merge step:

```bash run
for i in $(seq 1 "$(wc -l < samples.txt)"); do
    SLURM_ARRAY_TASK_ID=$i bash scripts/slurm/qc_array.sbatch > /dev/null
done
bash scripts/slurm/merge.sbatch
column -t results/qc_summary.tsv
```

Sample 11's reads have much lower base quality and fail the check: in a real project you would look at
why before analysing it further. On the cluster, the same scripts run unchanged, with SLURM supplying
the task numbers and resources.

Before submitting hundreds of tasks, also:

```bash run
bash -n scripts/slurm/qc_array.sbatch && echo "syntax OK"
shellcheck scripts/slurm/*.sbatch && echo "shellcheck OK"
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
