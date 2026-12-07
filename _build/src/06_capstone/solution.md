# Capstone worked solution

One complete solution to the [capstone brief](README.md). It reuses scripts built during the course
(`fastq_stats.sh`, `provenance.sh`, the SLURM scripts and the workflow files) and adds one driver
script, `scripts/capstone/run_pipeline.sh`.

## 1. Project set-up

```bash run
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

The raw data stay where they are; the project links to them. Data and results are ignored by git;
the scripts are committed once the pipeline works (below).

## 2-7. The pipeline script

```bash run
cd ~/projects/run-qc
cat scripts/capstone/run_pipeline.sh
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

```bash run
cd ~/projects/run-qc
scripts/capstone/run_pipeline.sh -h
```

### Run

```bash run
cd ~/projects/run-qc
scripts/capstone/run_pipeline.sh -j "$(nproc)"
```

### Outputs

```bash run
cd ~/projects/run-qc
ls results/capstone results/capstone/logs
column -t -s$'\t' results/capstone/qc_summary.tsv
```

Five samples fail. Four have fewer reads than the minimum; sample 11 also has much lower base quality
(mean 20.5, and no read with mean quality of 30 or more), which suggests a problem with that sample's
library or sequencing rather than just a small yield. No sample exceeds the adapter threshold.

```bash run
cd ~/projects/run-qc
cat results/capstone/log_summary.txt
```

The processing log contains 62 errors, most often in the alignment step, and 24 out-of-memory events:
the run's compute jobs probably need more memory (lesson 26).

The report brings it together:

```bash run
cd ~/projects/run-qc
cat results/capstone/report.md
```

```bash run
cd ~/projects/run-qc
cat results/capstone/provenance.txt
```

### Rerunning with different thresholds

```bash run
cd ~/projects/run-qc
scripts/capstone/run_pipeline.sh -r 1800 -q 25 -o results/lenient 2> /dev/null
awk -F'\t' 'NR > 1 && $8 == "FAIL" { print $1, $9 }' results/lenient/qc_summary.tsv
```

### Errors are caught

```bash run
cd ~/projects/run-qc
scripts/capstone/run_pipeline.sh -i data/nothing_here -o results/test 2>&1 | tail -1
echo "exit status: ${PIPESTATUS[0]}"
mkdir -p broken && cp data/reads/sample_01.fastq.gz broken/ && head -c 5000 data/reads/sample_02.fastq.gz > broken/sample_02.fastq.gz
scripts/capstone/run_pipeline.sh -i broken -o results/test 2>&1 | tail -1
rm -rf broken results/test
```

A truncated file (as from an interrupted download) is caught before any analysis runs.

### Reproducibility check

```bash run
cd ~/projects/run-qc
cut -f1-9 results/capstone/qc_summary.tsv | md5sum > /tmp/first.md5
scripts/capstone/run_pipeline.sh -o results/capstone 2> /dev/null
cut -f1-9 results/capstone/qc_summary.tsv | md5sum | diff - /tmp/first.md5 && echo "identical results on rerun"
```

### Quality checks on the code

```bash run
cd ~/projects/run-qc
shellcheck scripts/capstone/run_pipeline.sh scripts/fastq_stats.sh scripts/provenance.sh scripts/slurm/*.sbatch && echo "shellcheck: no problems"
git add -A && git commit -q -m "Add the QC pipeline" && git tag -a v1.0 -m "First complete version"
git log --oneline --decorate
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

```bash run
cd ~/projects/run-qc
ls data/reads/*.fastq.gz > samples.txt
for i in $(seq 1 "$(wc -l < samples.txt)"); do
    SLURM_ARRAY_TASK_ID=$i STATS_SCRIPT=scripts/fastq_stats.sh bash scripts/slurm/qc_array.sbatch > /dev/null
done
bash scripts/slurm/merge.sbatch
grep -c pass results/qc_summary.tsv
```

The quality-only check in `merge.sbatch` fails only sample 11; the full pipeline also applies the read
count and adapter thresholds.

## 10. Workflow version

The same QC step and merge as a Makefile (`scripts/workflows/Makefile`, lesson 28):

```bash run
cd ~/projects/run-qc
rm -rf results/qc results/qc_summary.tsv
make -s -f scripts/workflows/Makefile -j "$(nproc)" | tail -1
make -f scripts/workflows/Makefile
```

## What to take away

The finished pipeline is short, but every part of it uses something from the course: file handling
and permissions, pipes and text tools, awk for the calculations, scripting with strict mode and options,
parallel execution, git, provenance, cluster job arrays and a workflow manager. The same structure
works for most data-processing tasks: validate, process in parallel, merge, check, report, record.
