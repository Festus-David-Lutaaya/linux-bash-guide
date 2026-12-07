# 25 · High-performance computing: how a cluster works

**You will learn:** what an HPC cluster is and how it differs from your laptop; login and compute nodes;
the scheduler; the different storage areas and their rules; environment modules; and how to work
considerately on a shared system.

## Why a cluster?

You need a cluster when work is too big, too long or too numerous for one computer: assembling genomes,
aligning hundreds of samples, simulations, training large models, or simply running the same analysis
on thousands of files.

A cluster is many computers (**nodes**) connected by a fast network, sharing storage, and managed by a
**scheduler** that hands out resources fairly.

```text
              your laptop
                   │  ssh
                   ▼
        ┌─────────────────────┐
        │     login node(s)   │  edit, compile, submit jobs, small tests
        └──────────┬──────────┘
                   │  scheduler (SLURM, PBS, SGE ...)
     ┌─────────────┼──────────────┬──────────────┐
     ▼             ▼              ▼              ▼
 compute node  compute node   compute node   GPU node      the real work runs here
 (e.g. 64 cores, 256 GB RAM each)
     └─────────────┴──────┬───────┴──────────────┘
                          ▼
            shared file systems: /home  /project  /scratch
```

## Login nodes and compute nodes

When you `ssh` to a cluster, you arrive on a **login node**, shared by everyone logged in. It is for
light work: editing scripts, moving files, compiling, submitting and monitoring jobs, and quick tests
of a few seconds.

**Never run heavy analyses on a login node.** It slows the system for everyone, and administrators
routinely kill such processes. Heavy work goes to **compute nodes**, which you reach only through the
scheduler, either as a batch job (lesson 26) or as an interactive session on a compute node.

## The scheduler

You describe what a job needs (cores, memory, time, perhaps GPUs) and the scheduler queues it until
those resources are free, then runs it on a suitable node. It shares the cluster fairly: users who have
recently used a lot wait longer (*fair-share*), and smaller, shorter jobs often start sooner because
they fit into gaps (*backfill*).

| scheduler | submit | queue | cancel |
|---|---|---|---|
| SLURM (most common today) | `sbatch job.sh` | `squeue` | `scancel` |
| PBS / Torque / PBS Pro | `qsub job.sh` | `qstat` | `qdel` |
| SGE / Univa | `qsub job.sh` | `qstat` | `qdel` |
| LSF | `bsub < job.sh` | `bjobs` | `bkill` |

This course uses SLURM; the ideas carry over to the others.

## Resources: what to ask for

| resource | meaning | if you ask for too little | if you ask for too much |
|---|---|---|---|
| **time** (wall time) | maximum run time | the job is killed at the limit | longer wait in the queue |
| **cores** (CPUs) | how many processor cores | slow: the program cannot use more | longer wait; idle cores wasted |
| **memory** | RAM | the job is killed: "out of memory" | longer wait; fewer jobs fit |
| **GPUs** | graphics processors | | very long waits; GPUs are scarce |

Measure first: run one sample with `/usr/bin/time -v` (lesson 19) to see the real time and peak memory,
then request about 20-50% more. Lesson 26 shows how to read the efficiency of finished jobs and adjust.

**A program only uses several cores if it is written to.** Asking for 16 cores for a single-threaded
script just wastes 15. Check the tool's documentation for a `--threads` or `-t` option.

## Storage

Clusters have several storage areas with different sizes, speeds and rules. Names differ between
sites, so read your cluster's documentation; a typical set is:

| area | typical path | size | backed up? | purged? | use for |
|---|---|---|---|---|---|
| home | `/home/$USER` | small (10-50 GB) | yes | no | scripts, configuration, small files |
| project / work | `/project/group` | large, shared with your group | sometimes | no | data and results to keep |
| scratch | `/scratch/$USER` | very large, fast | **no** | **yes**, files unused for 30-90 days | intermediate files during analysis |
| node-local | `$TMPDIR`, `/tmp`, `/local` | the node's own disk, fastest | no | at the end of the job | heavy temporary I/O within a job |

```bash
quota -s                  # your usage and limits (or a site-specific command)
df -h /scratch/$USER      # space on a file system
du -sh ~/* | sort -h      # what fills your home
```

Two rules prevent most disasters: **keep anything important outside scratch**, because it is deleted
without warning; and **do not fill your home folder**, because many programs then fail in confusing ways.

### Many small files hurt

Shared file systems are fast for large files but slow for many small ones. A job writing millions of
tiny files can slow storage for the whole cluster. Bundle them with `tar`, write to node-local
`$TMPDIR` during the job and copy back one archive, and keep folders to at most a few thousand files.

## Software: environment modules

Clusters provide software through **modules**, which add a program's folders to `PATH` when you load
them. Many versions can be installed side by side.

```bash
module avail                     # everything available (can be long)
module avail samtools            # versions of one program
module spider samtools           # search, including dependencies (Lmod clusters)
module load samtools/1.20        # add it to this shell
module list                      # what is loaded
module unload samtools           # remove one
module purge                     # remove all
```

Typical output:

```text
$ module avail samtools
------------------------- /opt/modulefiles -------------------------
   samtools/1.17    samtools/1.19    samtools/1.20 (D)

$ module load samtools/1.20
$ samtools --version | head -1
samtools 1.20
```

`(D)` marks the default version. **Always load an explicit version in job scripts**, so a cluster
update does not silently change your results. If the software you need is not provided, use conda or
mamba in your home or project folder, or an Apptainer container (lessons 20 and 24); ask the support
team if unsure.

## Moving data on and off

Use `rsync` or `scp` (lessons 12 and 21), preferably to a dedicated **data transfer node** if your
cluster has one. For large public datasets, download directly on the cluster with `wget`, `curl` or the
data provider's tool, rather than through your laptop. Some sites offer [Globus](https://www.globus.org/)
for large, resumable transfers between institutions.

## Being a good cluster citizen

1. nothing heavy on login nodes; use jobs
2. request what you need, measured, not the maximum
3. test on one sample with a short job before submitting hundreds
4. use job arrays for many similar tasks, not thousands of separate submissions (lesson 26)
5. clean up scratch when a project ends; keep results in project storage
6. read the cluster's documentation and acknowledge it in publications if asked
7. when stuck, send the support team your job ID, the script and the error message

## Translating a laptop workflow to a cluster

| on a laptop | on a cluster |
|---|---|
| install software with `sudo apt` | `module load`, or conda/mamba, or Apptainer |
| run a script directly | wrap it in a job script and `sbatch` it |
| a loop over 200 samples | a job array with 200 tasks |
| `-t 8` because the laptop has 8 cores | `-t "$SLURM_CPUS_PER_TASK"` |
| data in `~/Documents` | data in project storage; work in scratch |
| watch the terminal | read the job's log file; get email notifications |

## Summary

| idea | remember |
|---|---|
| login node | light work and submitting only |
| compute node | reached through the scheduler |
| resources | time, cores, memory (GPUs): measure, then ask |
| storage | home small and safe; scratch big and purged; project for keeping |
| software | `module load name/version`, conda, or containers |
| etiquette | test small, use arrays, clean up |

## Further reading

- [HPC Carpentry: introduction to high-performance computing](https://carpentries-incubator.github.io/hpc-intro/)
- [Lmod user guide](https://lmod.readthedocs.io/en/latest/010_user.html)
- Your own cluster's user documentation: every site differs in partitions, storage paths and limits.

---

[← 24 deploying](../04_systems_and_remote/24_deploying.md) · [course home](../README.md) · [26 slurm →](../05_hpc_and_parallel/26_slurm.md)
