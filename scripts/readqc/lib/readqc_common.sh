# shellcheck shell=bash
# Functions used by readqc. Sourced, not run.

# sample name from a file path: data/reads/sample_01.fastq.gz -> sample_01
rq_name() {
    local b
    b=$(basename "$1")
    b="${b%.gz}"; b="${b%.fastq}"; b="${b%.fq}"
    echo "$b"
}

# print a file's contents, decompressing if needed
rq_open() {
    case "$1" in
        *.gz) gzip -cd -- "$1" ;;
        *)    cat -- "$1" ;;
    esac
}

# one summary line for one FASTQ file
rq_stats() {
    local file="$1" adapter="$2" min_reads="$3"
    if [[ ! -r "$file" ]]; then
        echo "readqc: cannot read $file" >&2
        return 1
    fi
    rq_open "$file" | awk -v name="$(rq_name "$file")" -v ad="$adapter" -v min="$min_reads" '
        NR % 4 == 2 { n++; len += length($0); if (index($0, ad)) a++ }
        END {
            if (n == 0) { printf "%s\t0\tNA\tNA\tempty\n", name; exit }
            printf "%s\t%d\t%.1f\t%.2f\t%s\n", name, n, len / n, 100 * a / n, (n < min ? "low" : "ok")
        }'
}
