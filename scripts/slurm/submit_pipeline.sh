#!/usr/bin/env bash
#
# submit_pipeline.sh - submit the QC array, then a merge job that waits for it.
# Run on the cluster's login node from the project folder.

set -euo pipefail

ls data/reads/*.fastq.gz > samples.txt
n=$(wc -l < samples.txt)
mkdir -p logs results/qc

array_id=$(sbatch --parsable --array=1-"$n"%4 scripts/slurm/qc_array.sbatch)
echo "submitted QC array job $array_id with $n tasks"

merge_id=$(sbatch --parsable --dependency=afterok:"$array_id" scripts/slurm/merge.sbatch)
echo "submitted merge job $merge_id (starts when all of $array_id succeed)"

echo "watch with:  squeue -u $USER"
