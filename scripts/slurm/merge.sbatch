#!/usr/bin/env bash
#SBATCH --job-name=qc_merge
#SBATCH --time=00:05:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=1G
#SBATCH --output=logs/%x_%j.out

# Combine the per-sample QC tables into one summary, flagging poor samples.
# Run after the array job:  sbatch --dependency=afterok:<array_job_id> merge.sbatch

set -euo pipefail

outdir="${OUTDIR:-results/qc}"
summary="${SUMMARY:-results/qc_summary.tsv}"
min_q="${MIN_MEAN_QUALITY:-28}"

{
    printf "sample\treads\tmean_length\tmean_quality\tpct_reads_q30\tgc_percent\tstatus\n"
    cat "$outdir"/*.tsv | sort -k1,1V | awk -F'\t' -v OFS='\t' -v q="$min_q" '{ print $0, ($4 >= q ? "pass" : "FAIL") }'
} > "$summary"

echo "wrote $summary: $(( $(wc -l < "$summary") - 1 )) samples, $(grep -c 'FAIL$' "$summary" || true) failed"
