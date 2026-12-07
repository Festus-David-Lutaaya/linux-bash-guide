# Level 5 solutions: HPC, parallel processing and workflows

[Exercises](exercises.md). One possible solution for each.

**1.**

```bash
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
```text
syntax OK
job local with 1 cpus: data/reads/sample_02.fastq.gz
sample_02	2936	141.6	30.5	94.0	50.1
```

On the cluster: `sbatch practice/one_sample.sbatch data/reads/sample_02.fastq.gz`.
`fastq_stats.sh` uses one core, so in practice 1 CPU would be enough: the request should match what
the program can use.

**2.**

```bash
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
```text
sample_05	2077	140.9	30.5	93.2	50.0
```

**3.** *(written)*

```bash
array=$(sbatch --parsable --array=1-$(wc -l < samples.txt)%3 practice/all_samples.sbatch)
sbatch --dependency=afterok:"$array" scripts/slurm/merge.sbatch
sacct -j "$array" --format=JobID,State,Elapsed,MaxRSS,ReqMem     # after the jobs finish
seff "$array"_1                                                  # one task's efficiency
```

**4.**

```bash
rain() { awk -F, -v s="$(basename "$1" .csv)" 'NR > 1 { t += $4 } END { printf "%s\t%.1f\n", s, t }' "$1"; }
export -f rain
parallel -k --joblog rain.joblog rain ::: data/weather/*.csv
parallel -k --joblog rain.joblog --resume rain ::: data/weather/*.csv
echo "jobs in the log: $(( $(wc -l < rain.joblog) - 1 ))"
```
```text
station_alpha	1623.5
station_bravo	1999.9
station_charlie	748.5
station_delta	1586.8
station_echo	1905.2
jobs in the log: 5
```

The second run printed nothing: every job was already in the log.

**5.**

```bash
ls data/weather/*.csv | xargs -P 4 -I {} bash -c 'rain "$1"' _ {} | sort
```
```text
station_alpha	1623.5
station_bravo	1999.9
station_charlie	748.5
station_delta	1586.8
station_echo	1905.2
```

xargs does not keep the input order, hence `sort`. The function is available because it was exported
in task 4.

**6.**

```bash
t() { local s; s=$(date +%s.%N); "$@" > /dev/null; echo "$(date +%s.%N) - $s" | bc; }
t1=$(t parallel -j 1 scripts/fastq_stats.sh ::: data/reads/*.fastq.gz)
tn=$(t parallel -j "$(nproc)" scripts/fastq_stats.sh ::: data/reads/*.fastq.gz)
awk -v a="$t1" -v b="$tn" -v c="$(nproc)" 'BEGIN { printf "1 job: %.2f s, %d jobs: %.2f s, speed-up %.1fx\n", a, c, b, a / b }'
```
```text
1 job: 1.55 s, 2 jobs: 0.94 s, speed-up 1.6x
```

The ideal speed-up equals the number of cores; real speed-ups are lower because of start-up costs and
because tasks have different lengths.

**7.**

```bash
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
```text
sample_11
make: Nothing to be done for 'all'.
scripts/fastq_stats.sh data/reads/sample_01.fastq.gz > results/qc/sample_01.tsv
wrote results/qc_summary.tsv: 12 samples, 1 failed
awk -F'\t' '$7 == "FAIL" { print $1 }' results/qc_summary.tsv > results/low_quality.txt
```

In a Makefile, `$$` writes a literal `$` (for awk); a recipe line must start with a tab, which is why
the rule is appended with a here document typed with a real tab.

**8.**

```bash
find results -type f -print0 | sort -z | xargs -0 sha256sum > results_manifest.sha256
rm -rf results
make -s -f practice/Makefile -j 2 > /dev/null
sha256sum -c --quiet results_manifest.sha256 && echo "all results identical"
```
```text
all results identical
```
