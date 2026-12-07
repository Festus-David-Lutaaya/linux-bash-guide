# Capstone worked solution

One complete solution to the [capstone brief](README.md). It reuses scripts built during the course
(`fastq_stats.sh`, `provenance.sh`, the SLURM scripts and the workflow files) and adds one driver
script, `scripts/capstone/run_pipeline.sh`.

## 1. Project set-up

```bash
mkdir -p ~/projects/run-qc && cd ~/projects/run-qc
mkdir -p data scripts results logs
ln -s ~/course/data/reads data/reads
ln -s ~/course/data/logs data/logs
cp -r ~/course/scripts/{capstone,slurm,workflows,fastq_stats.sh,provenance.sh} scripts/
cat > .gitignore << 'EOF'
data/
results/
logs/
*.part
EOF
cat > README.md << 'EOF'
# run-qc

Quality control and reporting for a sequencing run.

    scripts/capstone/run_pipeline.sh -h

Outputs go to results/capstone/: qc_summary.tsv, log_summary.txt, report.md, provenance.txt.
EOF
git init -q
git config user.name "Learner Example"; git config user.email "learner@example.org"
git add README.md .gitignore && git commit -q -m "Set up the run-qc project"
tree -L 2 --noreport
git log --oneline
```
```text
.
├── README.md
├── data
│   ├── logs -> /home/learner/course/data/logs
│   └── reads -> /home/learner/course/data/reads
├── logs
├── results
└── scripts
    ├── capstone
    ├── fastq_stats.sh
    ├── provenance.sh
    ├── slurm
    └── workflows
9e694b2 Set up the run-qc project
```

The raw data stay where they are; the project links to them. Data and results are ignored by git;
the scripts are committed once the pipeline works (below).

## 2-7. The pipeline script

```bash
cd ~/projects/run-qc
cat scripts/capstone/run_pipeline.sh
```
```text
#!/usr/bin/env bash
#
# run_pipeline.sh - capstone solution: quality control and reporting for a sequencing run.
#
# Steps
#   1. validate the inputs and write a checksum manifest
#   2. compute per-sample statistics in parallel
#   3. merge them into one table and flag samples that fail the thresholds
#   4. summarise the processing log (errors and warnings by step and sample)
#   5. write a Markdown report and a provenance record
#
# Usage: run_pipeline.sh [-i READS_DIR] [-l LOG] [-o OUTDIR] [-j JOBS] [-r MIN_READS]
#                        [-q MIN_QUALITY] [-a MAX_ADAPTER_PCT] [-h]

set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
stats_script="$here/../fastq_stats.sh"
provenance_script="$here/../provenance.sh"

# ---------------------------------------------------------------- options
reads_dir="data/reads"
run_log="data/logs/pipeline.log"
outdir="results/capstone"
jobs=$(nproc)
min_reads=2000
min_quality=28
max_adapter=10
adapter="AGATCGGAAGAGC"

usage() {
    cat << USAGE
Usage: $(basename "$0") [options]

  -i DIR   folder of *.fastq.gz files           (default: $reads_dir)
  -l FILE  processing log to summarise          (default: $run_log)
  -o DIR   output folder                        (default: $outdir)
  -j N     parallel jobs                        (default: number of cores)
  -r N     minimum reads per sample             (default: $min_reads)
  -q N     minimum mean base quality            (default: $min_quality)
... (136 more lines)
```

Points to notice, each from a lesson in the course:

| feature | how | lesson |
|---|---|---|
| fails loudly, never silently | `set -euo pipefail` and an `ERR` trap that reports the line | 18 |
| options with defaults and help | `getopts`, `usage()` | 17 |
| a log of the run, on screen and in a file | `log()` with `tee -a` | 06, 17 |
| no matching files is an error, not a loop over a literal `*` | `nullglob` and an array | 16 |
| input integrity | `gzip -t`; a SHA-256 manifest | 03, 12 |
| parallel, with a job log, falling back to xargs | `parallel --joblog`, `xargs -0 -P` | 27 |
| no half-written results | write to `.part`, then `mv` | 18 |
| thresholds and reasons | awk builds the reasons string per sample | 10 |
| version and parameter record | `provenance.sh` | 29 |

### Help

```bash
cd ~/projects/run-qc
scripts/capstone/run_pipeline.sh -h
```
```text
Usage: run_pipeline.sh [options]

  -i DIR   folder of *.fastq.gz files           (default: data/reads)
  -l FILE  processing log to summarise          (default: data/logs/pipeline.log)
  -o DIR   output folder                        (default: results/capstone)
  -j N     parallel jobs                        (default: number of cores)
  -r N     minimum reads per sample             (default: 2000)
  -q N     minimum mean base quality            (default: 28)
  -a PCT   maximum % of reads with adapter      (default: 10)
  -h       show this help
```

### Run

```bash
cd ~/projects/run-qc
scripts/capstone/run_pipeline.sh -j "$(nproc)"
```
```text
[2026-12-07 20:51:26] step 1: validating inputs in data/reads
[2026-12-07 20:51:26]   12 files, all intact; manifest written
[2026-12-07 20:51:26] step 2: per-sample statistics with 2 parallel jobs
[2026-12-07 20:51:27]   12 sample tables written
[2026-12-07 20:51:27] step 3: merging and applying thresholds (reads >= 2000, quality >= 28, adapter <= 10%)
[2026-12-07 20:51:27]   12 samples, 5 failed
[2026-12-07 20:51:27] step 4: summarising data/logs/pipeline.log
[2026-12-07 20:51:27] step 5: writing report and provenance
[2026-12-07 20:51:28] done: see results/capstone/report.md
```

### Outputs

```bash
cd ~/projects/run-qc
ls results/capstone results/capstone/logs
column -t -s$'\t' results/capstone/qc_summary.tsv
```
```text
results/capstone:
input_manifest.sha256
log_summary.txt
logs
provenance.txt
qc
qc_summary.tsv
report.md

results/capstone/logs:
parallel.joblog
run.log
sample     reads  mean_length  mean_quality  pct_reads_q30  gc_percent  pct_adapter  status  reasons
sample_01  2662   141.0        30.5          93.4           50.0        8.30         pass    -
sample_02  2936   141.6        30.5          94.0           50.1        7.60         pass    -
sample_03  2024   141.0        30.5          92.9           50.1        8.70         pass    -
sample_04  1679   141.2        30.5          92.9           50.2        8.34         FAIL    low_reads
sample_05  2077   140.9        30.5          93.2           50.0        8.96         pass    -
sample_06  1801   141.5        30.5          93.1           50.2        8.61         FAIL    low_reads
sample_07  1855   140.2        30.5          93.7           50.0        8.52         FAIL    low_reads
sample_08  2233   140.4        30.5          93.2           50.0        7.93         pass    -
sample_09  2650   140.6        30.5          93.8           50.1        7.74         pass    -
sample_10  1974   141.0        30.5          94.0           49.9        8.36         FAIL    low_reads
sample_11  1774   141.9        20.5          0.0            49.9        8.17         FAIL    low_reads;low_quality
sample_12  2617   140.7        30.5          93.8           50.0        7.57         pass    -
```

Five samples fail. Four have fewer reads than the minimum; sample 11 also has much lower base quality
(mean 20.5, and no read with mean quality of 30 or more), which suggests a problem with that sample's
library or sequencing rather than just a small yield. No sample exceeds the adapter threshold.

```bash
cd ~/projects/run-qc
cat results/capstone/log_summary.txt
```
```text
messages by level:
    204 INFO
     67 WARN
     67 DEBUG
     62 ERROR

errors by step:
     14 step align
     11 step count
      7 step trim
      6 step qc

samples named in errors and warnings:
      6 sample_12
      6 sample_10
      5 sample_11
      5 sample_09
      5 sample_04

out-of-memory events: 24
```

The processing log contains 62 errors, most often in the alignment step, and 24 out-of-memory events:
the run's compute jobs probably need more memory (lesson 26).

The report brings it together:

```bash
cd ~/projects/run-qc
cat results/capstone/report.md
```
```text
# Sequencing run QC report

Generated 2026-12-07 20:51 from 12 files in `data/reads`.

Thresholds: at least 2000 reads, mean base quality at least 28, at most 10% of reads with adapter.

## Samples

| sample | reads | mean quality | % reads Q30 | % adapter | status | reasons |
|---|---|---|---|---|---|---|
| sample_01 | 2662 | 30.5 | 93.4 | 8.30 | pass | - |
| sample_02 | 2936 | 30.5 | 94.0 | 7.60 | pass | - |
| sample_03 | 2024 | 30.5 | 92.9 | 8.70 | pass | - |
| sample_04 | 1679 | 30.5 | 92.9 | 8.34 | FAIL | low_reads |
| sample_05 | 2077 | 30.5 | 93.2 | 8.96 | pass | - |
| sample_06 | 1801 | 30.5 | 93.1 | 8.61 | FAIL | low_reads |
| sample_07 | 1855 | 30.5 | 93.7 | 8.52 | FAIL | low_reads |
| sample_08 | 2233 | 30.5 | 93.2 | 7.93 | pass | - |
| sample_09 | 2650 | 30.5 | 93.8 | 7.74 | pass | - |
| sample_10 | 1974 | 30.5 | 94.0 | 8.36 | FAIL | low_reads |
| sample_11 | 1774 | 20.5 | 0.0 | 8.17 | FAIL | low_reads;low_quality |
| sample_12 | 2617 | 30.5 | 93.8 | 7.57 | pass | - |

**5 of 12 samples failed.**

## Processing log

```text
messages by level:
    204 INFO
     67 WARN
     67 DEBUG
     62 ERROR

errors by step:
     14 step align
     11 step count
      7 step trim
      6 step qc

... (9 more lines)
```

```bash
cd ~/projects/run-qc
cat results/capstone/provenance.txt
```
```text
run_date:    2026-12-07T20:51:27+03:00
user:        learner
host:        vm
folder:      /home/learner/projects/run-qc
git_commit:  9e694b2 (uncommitted changes)
param:       reads_dir=data/reads
param:       min_reads=2000
param:       min_quality=28
param:       max_adapter=10
versions:
  bash       5.2.21(1)-release
  awk        GNU Awk 5.2.1, API 3.2, PMA Avon 8-g1, (GNU MPFR 4.2.1, GNU MP 6.3.0)
  sort       sort (GNU coreutils) 9.4
  parallel   GNU parallel 20231122
  snakemake  9.27.2
  python3    Python 3.13.18
```

### Rerunning with different thresholds

```bash
cd ~/projects/run-qc
scripts/capstone/run_pipeline.sh -r 1800 -q 25 -o results/lenient 2> /dev/null
awk -F'\t' 'NR > 1 && $8 == "FAIL" { print $1, $9 }' results/lenient/qc_summary.tsv
```
```text
sample_04 low_reads
sample_11 low_reads;low_quality
```

### Errors are caught

```bash
cd ~/projects/run-qc
scripts/capstone/run_pipeline.sh -i data/nothing_here -o results/test 2>&1 | tail -1
echo "exit status: ${PIPESTATUS[0]}"
mkdir -p broken && cp data/reads/sample_01.fastq.gz broken/ && head -c 5000 data/reads/sample_02.fastq.gz > broken/sample_02.fastq.gz
scripts/capstone/run_pipeline.sh -i broken -o results/test 2>&1 | tail -1
rm -rf broken results/test
```
```text
[2026-12-07 20:51:30] ERROR: no such folder: data/nothing_here
exit status: 1
[2026-12-07 20:51:31] ERROR: corrupt gzip file: broken/sample_02.fastq.gz
```

A truncated file (as from an interrupted download) is caught before any analysis runs.

### Reproducibility check

```bash
cd ~/projects/run-qc
cut -f1-9 results/capstone/qc_summary.tsv | md5sum > /tmp/first.md5
scripts/capstone/run_pipeline.sh -o results/capstone 2> /dev/null
cut -f1-9 results/capstone/qc_summary.tsv | md5sum | diff - /tmp/first.md5 && echo "identical results on rerun"
```
```text
identical results on rerun
```

### Quality checks on the code

```bash
cd ~/projects/run-qc
shellcheck scripts/capstone/run_pipeline.sh scripts/fastq_stats.sh scripts/provenance.sh scripts/slurm/*.sbatch && echo "shellcheck: no problems"
git add -A && git commit -q -m "Add the QC pipeline" && git tag -a v1.0 -m "First complete version"
git log --oneline --decorate
```
```text
shellcheck: no problems
d1380c3 (HEAD -> main, tag: v1.0) Add the QC pipeline
9e694b2 Set up the run-qc project
```

## 9. Cluster version

The per-sample step runs as a SLURM job array, and the merge as a job that waits for it
(`scripts/slurm/qc_array.sbatch`, `merge.sbatch` and `submit_pipeline.sh`, explained in lesson 26).
On the cluster:

```bash
bash scripts/slurm/submit_pipeline.sh
```

```text
submitted QC array job 4815300 with 12 tasks
submitted merge job 4815301 (starts when all of 4815300 succeed)
watch with:  squeue -u learner
```

Tested locally with the variables SLURM would set:

```bash
cd ~/projects/run-qc
ls data/reads/*.fastq.gz > samples.txt
for i in $(seq 1 "$(wc -l < samples.txt)"); do
    SLURM_ARRAY_TASK_ID=$i STATS_SCRIPT=scripts/fastq_stats.sh bash scripts/slurm/qc_array.sbatch > /dev/null
done
bash scripts/slurm/merge.sbatch
grep -c pass results/qc_summary.tsv
```
```text
wrote results/qc_summary.tsv: 12 samples, 1 failed
11
```

The quality-only check in `merge.sbatch` fails only sample 11; the full pipeline also applies the read
count and adapter thresholds.

## 10. Workflow version

The same QC step and merge as a Makefile (`scripts/workflows/Makefile`, lesson 28):

```bash
cd ~/projects/run-qc
rm -rf results/qc results/qc_summary.tsv
make -s -f scripts/workflows/Makefile -j "$(nproc)" | tail -1
make -f scripts/workflows/Makefile
```
```text
wrote results/qc_summary.tsv: 12 samples, 1 failed
make: Nothing to be done for 'all'.
```

## What to take away

The finished pipeline is short, but every part of it uses something from the course: file handling
and permissions, pipes and text tools, awk for the calculations, scripting with strict mode and options,
parallel execution, git, provenance, cluster job arrays and a workflow manager. The same structure
works for most data-processing tasks: validate, process in parallel, merge, check, report, record.
