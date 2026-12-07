#!/usr/bin/env bash
#SBATCH --job-name=hello
#SBATCH --time=00:05:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=1G
#SBATCH --output=logs/%x_%j.out
#SBATCH --error=logs/%x_%j.err

# A first job: report where and with what resources it ran.
# Submit with:  mkdir -p logs && sbatch hello.sbatch

set -euo pipefail

echo "job ${SLURM_JOB_ID:-local} '${SLURM_JOB_NAME:-hello}' running on $(hostname)"
echo "started:      $(date)"
echo "cpus given:   ${SLURM_CPUS_PER_TASK:-1}"
echo "memory given: ${SLURM_MEM_PER_NODE:-unknown} MB"
echo "working dir:  $(pwd)"
sleep 30
echo "finished:     $(date)"
