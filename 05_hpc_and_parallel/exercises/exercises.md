# Level 5 exercises: HPC, parallel processing and workflows

Covers lessons 25 to 29. Work in `~/course`. Scheduler commands cannot run without a cluster, so test job
scripts locally as shown in lesson 26. [Solutions](solutions.md).

1. Write `practice/one_sample.sbatch`: a SLURM job for one sample, named `qc_one`, with 4 CPUs, 8 GB of
   memory and a 1-hour limit, logs in `logs/`. It takes the FASTQ file as its first argument and runs
   `scripts/fastq_stats.sh` on it. Check its syntax and run it locally.

2. Turn it into `practice/all_samples.sbatch`, a job array over `samples.txt` with at most 3 tasks
   running at once. Run task 5 locally.

3. *(written)* Give the commands to submit the array, then a merge job (`scripts/slurm/merge.sbatch`)
   that starts only if every task succeeds, and to check later how much memory each task used.

4. With GNU parallel, compute the total rain for each weather station, keeping the input order and
   recording a job log. Then rerun with `--resume` and show nothing reran.

5. Do the same as task 4 with `xargs -P` instead.

6. Time `scripts/fastq_stats.sh` on all reads with 1 job and with as many jobs as you have cores.
   Calculate the speed-up.

7. Add a rule to a copy of `scripts/workflows/Makefile` that writes `results/low_quality.txt`, the
   names of the samples whose status is `FAIL`. Run it, run it again (nothing happens), then show it
   rebuilds after one sample's reads change.

8. Write a checksum manifest of everything in `results/`, delete `results/`, rebuild it with make, and
   verify that the rebuilt files are identical.
