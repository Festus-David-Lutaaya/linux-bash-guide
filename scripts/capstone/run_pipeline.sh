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
  -a PCT   maximum % of reads with adapter      (default: $max_adapter)
  -h       show this help
USAGE
}

while getopts ":i:l:o:j:r:q:a:h" opt; do
    case "$opt" in
        i) reads_dir="$OPTARG" ;;
        l) run_log="$OPTARG" ;;
        o) outdir="$OPTARG" ;;
        j) jobs="$OPTARG" ;;
        r) min_reads="$OPTARG" ;;
        q) min_quality="$OPTARG" ;;
        a) max_adapter="$OPTARG" ;;
        h) usage; exit 0 ;;
        :) echo "Error: -$OPTARG needs a value" >&2; exit 1 ;;
        \?) echo "Error: unknown option -$OPTARG" >&2; usage >&2; exit 1 ;;
    esac
done

mkdir -p "$outdir/qc" "$outdir/logs"
run_record="$outdir/logs/run.log"
: > "$run_record"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$run_record" >&2; }
die() { log "ERROR: $*"; exit 1; }
trap 'die "failed at line $LINENO: $BASH_COMMAND"' ERR

# ---------------------------------------------------------------- 1. validate inputs
log "step 1: validating inputs in $reads_dir"
[[ -d "$reads_dir" ]] || die "no such folder: $reads_dir"
[[ -x "$stats_script" ]] || die "cannot find $stats_script"

shopt -s nullglob
files=("$reads_dir"/*.fastq.gz)
shopt -u nullglob
(( ${#files[@]} > 0 )) || die "no .fastq.gz files in $reads_dir"

for f in "${files[@]}"; do
    gzip -t "$f" 2> /dev/null || die "corrupt gzip file: $f"
done
sha256sum "${files[@]}" > "$outdir/input_manifest.sha256"
log "  ${#files[@]} files, all intact; manifest written"

# ---------------------------------------------------------------- 2. per-sample statistics
log "step 2: per-sample statistics with $jobs parallel jobs"

sample_qc() {   # sample_qc FILE OUTDIR STATS_SCRIPT ADAPTER
    local file="$1" out="$2" stats="$3" adapter="$4" name
    name=$(basename "$file" .fastq.gz)
    {
        "$stats" "$file" | tr -d '\n'
        gzip -cd "$file" | awk -v ad="$adapter" 'NR % 4 == 2 { n++; if (index($0, ad)) a++ }
            END { printf "\t%.2f\n", 100 * a / n }'
    } > "$out/qc/$name.tsv.part"
    mv "$out/qc/$name.tsv.part" "$out/qc/$name.tsv"
}
export -f sample_qc

if command -v parallel > /dev/null; then
    parallel -j "$jobs" --joblog "$outdir/logs/parallel.joblog" --halt now,fail=1 \
        sample_qc {} "$outdir" "$stats_script" "$adapter" ::: "${files[@]}"
else
    # shellcheck disable=SC2016  # the single quotes are intentional: $1 etc. belong to the inner bash
    printf '%s\0' "${files[@]}" | xargs -0 -P "$jobs" -I {} \
        bash -c 'sample_qc "$1" "$2" "$3" "$4"' _ {} "$outdir" "$stats_script" "$adapter"
fi
log "  $(find "$outdir/qc" -name '*.tsv' | wc -l) sample tables written"

# ---------------------------------------------------------------- 3. merge and flag
log "step 3: merging and applying thresholds (reads >= $min_reads, quality >= $min_quality, adapter <= $max_adapter%)"
summary="$outdir/qc_summary.tsv"
{
    printf "sample\treads\tmean_length\tmean_quality\tpct_reads_q30\tgc_percent\tpct_adapter\tstatus\treasons\n"
    sort -k1,1V "$outdir"/qc/*.tsv | awk -F'\t' -v OFS='\t' \
        -v r="$min_reads" -v q="$min_quality" -v a="$max_adapter" '{
            why = ""
            if ($2 < r) why = why "low_reads;"
            if ($4 < q) why = why "low_quality;"
            if ($7 > a) why = why "adapter;"
            sub(/;$/, "", why)
            print $0, (why == "" ? "pass" : "FAIL"), (why == "" ? "-" : why)
        }'
} > "$summary"
n_fail=$(awk -F'\t' 'NR > 1 && $8 == "FAIL"' "$summary" | wc -l)
log "  $(( $(wc -l < "$summary") - 1 )) samples, $n_fail failed"

# ---------------------------------------------------------------- 4. processing log
log "step 4: summarising $run_log"
log_summary="$outdir/log_summary.txt"
if [[ -f "$run_log" ]]; then
    {
        echo "messages by level:"
        grep -o -E "\[[A-Z]+\]" "$run_log" | tr -d '[]' | sort | uniq -c | sort -rn
        echo
        echo "errors by step:"
        grep "\[ERROR\]" "$run_log" | grep -o -E "step [a-z]+" | sort | uniq -c | sort -rn
        echo
        echo "samples named in errors and warnings:"
        grep -E "\[(ERROR|WARN)\]" "$run_log" | grep -o -E "sample_[0-9]+" | sort | uniq -c | sort -rn | head -5
        echo
        echo "out-of-memory events: $(grep -c 'out of memory' "$run_log" || true)"
    } > "$log_summary"
else
    echo "no processing log found at $run_log" > "$log_summary"
fi

# ---------------------------------------------------------------- 5. report and provenance
log "step 5: writing report and provenance"
bash "$provenance_script" --param reads_dir="$reads_dir" --param min_reads="$min_reads" \
    --param min_quality="$min_quality" --param max_adapter="$max_adapter" > "$outdir/provenance.txt"

report="$outdir/report.md"
{
    echo "# Sequencing run QC report"
    echo
    echo "Generated $(date '+%Y-%m-%d %H:%M') from ${#files[@]} files in \`$reads_dir\`."
    echo
    echo "Thresholds: at least $min_reads reads, mean base quality at least $min_quality, at most $max_adapter% of reads with adapter."
    echo
    echo "## Samples"
    echo
    echo "| sample | reads | mean quality | % reads Q30 | % adapter | status | reasons |"
    echo "|---|---|---|---|---|---|---|"
    awk -F'\t' 'NR > 1 { printf "| %s | %d | %.1f | %.1f | %.2f | %s | %s |\n", $1, $2, $4, $5, $7, $8, $9 }' "$summary"
    echo
    echo "**$n_fail of ${#files[@]} samples failed.**"
    echo
    echo "## Processing log"
    echo
    echo '```text'
    cat "$log_summary"
    echo '```'
} > "$report"

log "done: see $report"
