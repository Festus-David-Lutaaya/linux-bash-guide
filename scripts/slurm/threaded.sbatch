#!/usr/bin/env bash
#SBATCH --job-name=compress
#SBATCH --time=01:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=8G
#SBATCH --output=logs/%x_%j.out

# A multi-threaded job: one program using several cores on one node.
# Always use the number of cores the scheduler gave you, never a fixed number.

set -euo pipefail

threads="${SLURM_CPUS_PER_TASK:-1}"
echo "using $threads threads"

# example: compress every .fastq file in a folder with pigz (parallel gzip)
for f in "${1:-data}"/*.fastq; do
    [[ -e "$f" ]] || continue
    pigz -p "$threads" "$f"
done
