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
