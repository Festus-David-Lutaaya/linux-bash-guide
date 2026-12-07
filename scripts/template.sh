#!/usr/bin/env bash
#
# template.sh - starting point for new scripts.
#
# Copy this file, rename it, then replace the description, the options and
# the main section. As an example, it counts the values in one column of a
# CSV file.
#
# Usage: template.sh -i INPUT [-o OUTPUT] [-c COLUMN] [-h]

set -euo pipefail

# ---------------------------------------------------------------- helpers
script_name=$(basename "$0")

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2; }
die() { log "ERROR: $*"; exit 1; }

usage() {
    cat << EOF
Usage: $script_name -i INPUT [-o OUTPUT] [-c COLUMN] [-h]

Count the values in one column of a CSV file (the header row is skipped).

  -i  input CSV file (required)
  -o  output file (default: standard output)
  -c  column number to count (default: 4)
  -h  show this help and exit
EOF
}

# ---------------------------------------------------------------- options
input=""
output=""
column=4

while getopts ":i:o:c:h" opt; do
    case "$opt" in
        i) input="$OPTARG" ;;
        o) output="$OPTARG" ;;
        c) column="$OPTARG" ;;
        h) usage; exit 0 ;;
        :) usage >&2; die "option -$OPTARG needs a value" ;;
        \?) usage >&2; die "unknown option -$OPTARG" ;;
    esac
done
shift $(( OPTIND - 1 ))

[[ -n "$input" ]] || { usage >&2; die "-i is required"; }
[[ -s "$input" ]] || die "input file is missing or empty: $input"
[[ "$column" =~ ^[0-9]+$ ]] || die "column must be a number, got: $column"

# ---------------------------------------------------------------- temporary files
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

# ---------------------------------------------------------------- main
log "counting column $column of $input"

tail -n +2 "$input" | cut -d, -f"$column" | sort | uniq -c | sort -rn > "$tmpdir/counts.txt"

if [[ -n "$output" ]]; then
    mv "$tmpdir/counts.txt" "$output"
    log "wrote $output"
else
    cat "$tmpdir/counts.txt"
fi
