#!/usr/bin/env bash
#
# fastq_stats.sh - summary statistics for one FASTQ file (plain or .gz).
#
# Usage: fastq_stats.sh FILE.fastq[.gz]
#
# Prints one tab-separated line:
#   sample  reads  mean_length  mean_quality  pct_reads_q30  gc_percent
# where pct_reads_q30 is the percentage of reads whose mean base quality is 30 or more.

set -euo pipefail

file="${1:?usage: fastq_stats.sh FILE.fastq[.gz]}"
[[ -r "$file" ]] || { echo "fastq_stats.sh: cannot read $file" >&2; exit 1; }

name=$(basename "$file")
name="${name%.gz}"; name="${name%.fastq}"; name="${name%.fq}"

if [[ "$file" == *.gz ]]; then reader=(gzip -cd --); else reader=(cat --); fi

"${reader[@]}" "$file" | awk -v name="$name" '
BEGIN { for (i = 33; i <= 126; i++) score[sprintf("%c", i)] = i - 33 }
NR % 4 == 2 { n++; bases += length($0); gc += gsub(/[GCgc]/, "&") }
NR % 4 == 0 {
    L = length($0); s = 0
    for (i = 1; i <= L; i++) s += score[substr($0, i, 1)]
    q += s / L
    if (s / L >= 30) good++
}
END {
    if (n == 0) { printf "%s\t0\tNA\tNA\tNA\tNA\n", name; exit }
    printf "%s\t%d\t%.1f\t%.1f\t%.1f\t%.1f\n", name, n, bases / n, q / n, 100 * good / n, 100 * gc / bases
}'
