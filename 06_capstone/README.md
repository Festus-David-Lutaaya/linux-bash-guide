# Capstone project: a reproducible QC pipeline for a sequencing run

The capstone brings the whole course together. You build, from scratch, a command-line pipeline that a
laboratory could use after every sequencing run: it checks the data, computes quality statistics in
parallel, flags problem samples, summarises the processing log, writes a report, and runs both on a
laptop and on an HPC cluster.

## The scenario

A sequencing run has produced 12 compressed read files (`data/reads/*.fastq.gz`). The instrument's
processing software also wrote a log (`data/logs/pipeline.log`). The laboratory wants, after every run:

- confidence that the files arrived complete and uncorrupted
- per-sample statistics: number of reads, read length, base quality, GC content, adapter content
- a clear pass or fail for each sample, with the reason
- a summary of the problems in the processing log
- one short report they can read and archive
- a record of exactly how the results were produced

## Stages

| stage | what to do | lessons |
|---|---|---|
| 1. Project set-up | create a project folder with `data/`, `scripts/`, `results/`, `logs/`; start a git repository with a `.gitignore` and a README | 02, 22 |
| 2. Validate inputs | check every file is a valid gzip file; write a SHA-256 manifest of the inputs | 03, 12 |
| 3. Per-sample statistics | write (or reuse) a script that computes reads, mean length, mean quality, % reads with mean quality ≥ 30, GC % and % reads containing the adapter `AGATCGGAAGAGC` | 07, 10, 13-18 |
| 4. Run in parallel | process all samples in parallel with GNU parallel or `xargs -P`, with a job log | 27 |
| 5. Merge and flag | one table for all samples, with `pass`/`FAIL` and the reasons, using thresholds given as options | 08, 10 |
| 6. Summarise the processing log | messages by level, errors by step, samples most often named in errors and warnings, out-of-memory events | 07, 08 |
| 7. Report and provenance | a Markdown report with the table and log summary; a provenance file with date, versions, parameters and git commit | 06, 29 |
| 8. One command | a single script with options (`-h` for help), strict mode, logging and clear errors | 17, 18 |
| 9. Cluster version | a SLURM array job for stage 3 and a dependent merge job; test them locally | 26 |
| 10. Workflow version | the same pipeline as a Makefile or Snakefile | 28 |

Default thresholds: at least 2,000 reads, mean base quality at least 28, at most 10% of reads with
adapter.

## Deliverables

1. a git repository containing the pipeline, with a meaningful history of commits
2. `run_pipeline.sh` (or similar) that runs stages 2 to 7 with one command and prints help with `-h`
3. the generated `qc_summary.tsv`, `log_summary.txt`, `report.md` and `provenance.txt`
4. a SLURM array script and merge script, with the commands to submit them
5. a Makefile or Snakefile for the same pipeline
6. a README explaining what the pipeline does, how to install and run it, its options, and its outputs
7. every script passes `shellcheck`

## Stretch goals

- tests: a small FASTQ file with known answers, checked by a test script (lesson 24)
- make the pipeline an installable tool with `make install` and a version number (lesson 24)
- run it automatically when a new run folder appears, with cron and `flock` (lesson 23)
- a Dockerfile or Apptainer definition so it runs anywhere (lesson 24)
- an HTML version of the report (for example with `pandoc report.md -o report.html`)

## Worked solution

Try the project yourself first. A complete worked solution, with the full output of every step, is in
[solution.md](solution.md); its script is `scripts/capstone/run_pipeline.sh`.
