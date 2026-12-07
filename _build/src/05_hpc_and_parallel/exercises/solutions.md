# Level 5 solutions: HPC, parallel processing and workflows

[Exercises](exercises.md). One possible solution for each.

```bash run hide
mkdir -p practice logs
```

**1.**

```bash run
cat > practice/one_sample.sbatch << 'EOF'
#!/usr/bin/env bash
#SBATCH --job-name=qc_one
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G
#SBATCH --time=01:00:00
#SBATCH --output=logs/%x_%j.out

set -euo pipefail
file="${1:?usage: sbatch one_sample.sbatch FILE.fastq.gz}"
echo "job ${SLURM_JOB_ID:-local} with ${SLURM_CPUS_PER_TASK:-1} cpus: $file" >&2
scripts/fastq_stats.sh "$file"
EOF
bash -n practice/one_sample.sbatch && echo "syntax OK"
bash practice/one_sample.sbatch data/reads/sample_02.fastq.gz
```

On the cluster: `sbatch practice/one_sample.sbatch data/reads/sample_02.fastq.gz`.
`fastq_stats.sh` uses one core, so in practice 1 CPU would be enough: the request should match what
the program can use.

**2.**

```bash run
cat > practice/all_samples.sbatch << 'EOF'
#!/usr/bin/env bash
#SBATCH --job-name=qc_all
#SBATCH --array=1-12%3
#SBATCH --cpus-per-task=1
#SBATCH --mem=2G
#SBATCH --time=00:30:00
#SBATCH --output=logs/%x_%A_%a.out

set -euo pipefail
file=$(sed -n "${SLURM_ARRAY_TASK_ID}p" samples.txt)
mkdir -p results/qc
scripts/fastq_stats.sh "$file" > "results/qc/$(basename "$file" .fastq.gz).tsv"
EOF
ls data/reads/*.fastq.gz > samples.txt
SLURM_ARRAY_TASK_ID=5 bash practice/all_samples.sbatch
cat results/qc/sample_05.tsv
```

**3.** *(written)*

```bash
array=$(sbatch --parsable --array=1-$(wc -l < samples.txt)%3 practice/all_samples.sbatch)
sbatch --dependency=afterok:"$array" scripts/slurm/merge.sbatch
sacct -j "$array" --format=JobID,State,Elapsed,MaxRSS,ReqMem     # after the jobs finish
seff "$array"_1                                                  # one task's efficiency
```

**4.**

```bash run
rain() { awk -F, -v s="$(basename "$1" .csv)" 'NR > 1 { t += $4 } END { printf "%s\t%.1f\n", s, t }' "$1"; }
export -f rain
parallel -k --joblog rain.joblog rain ::: data/weather/*.csv
parallel -k --joblog rain.joblog --resume rain ::: data/weather/*.csv
echo "jobs in the log: $(( $(wc -l < rain.joblog) - 1 ))"
```

The second run printed nothing: every job was already in the log.

**5.**

```bash run
ls data/weather/*.csv | xargs -P 4 -I {} bash -c 'rain "$1"' _ {} | sort
```

xargs does not keep the input order, hence `sort`. The function is available because it was exported
in task 4.

**6.**

```bash run
t() { local s; s=$(date +%s.%N); "$@" > /dev/null; echo "$(date +%s.%N) - $s" | bc; }
t1=$(t parallel -j 1 scripts/fastq_stats.sh ::: data/reads/*.fastq.gz)
tn=$(t parallel -j "$(nproc)" scripts/fastq_stats.sh ::: data/reads/*.fastq.gz)
awk -v a="$t1" -v b="$tn" -v c="$(nproc)" 'BEGIN { printf "1 job: %.2f s, %d jobs: %.2f s, speed-up %.1fx\n", a, c, b, a / b }'
```

The ideal speed-up equals the number of cores; real speed-ups are lower because of start-up costs and
because tasks have different lengths.

**7.**

```bash run
cp scripts/workflows/Makefile practice/Makefile
cat >> practice/Makefile << 'EOF'

results/low_quality.txt: results/qc_summary.tsv
	awk -F'\t' '$$7 == "FAIL" { print $$1 }' $< > $@
EOF
sed -i 's|^all: results/qc_summary.tsv|all: results/qc_summary.tsv results/low_quality.txt|' practice/Makefile
make -s -f practice/Makefile -j 2 > /dev/null
cat results/low_quality.txt
make -f practice/Makefile
printf "@new\nACGT\n+\nIIII\n" | gzip >> data/reads/sample_01.fastq.gz
make -f practice/Makefile | grep -v "^OUTDIR"
```

In a Makefile, `$$` writes a literal `$` (for awk); a recipe line must start with a tab, which is why
the rule is appended with a here document typed with a real tab.

**8.**

```bash run
find results -type f -print0 | sort -z | xargs -0 sha256sum > results_manifest.sha256
rm -rf results
make -s -f practice/Makefile -j 2 > /dev/null
sha256sum -c --quiet results_manifest.sha256 && echo "all results identical"
```
