#!/usr/bin/env bash
# Minimal tests for readqc: run with  make test
set -euo pipefail

cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fails=0

check() {   # check DESCRIPTION EXPECTED ACTUAL
    if [[ "$2" == "$3" ]]; then echo "  pass: $1"
    else echo "  FAIL: $1 (expected '$2', got '$3')"; fails=$(( fails + 1 )); fi
}

printf '@r1\nACGTACGTAC\n+\nIIIIIIIIII\n@r2\nACGTAGATCGGAAGAGCTT\n+\nIIIIIIIIIIIIIIIIIII\n' > "$tmp/t.fastq"
gzip -c "$tmp/t.fastq" > "$tmp/t2.fastq.gz"

out=$(bin/readqc -m 5 "$tmp/t.fastq" | tail -1)
check "counts reads"              "2"     "$(cut -f2 <<< "$out")"
check "mean length"               "14.5"  "$(cut -f3 <<< "$out")"
check "adapter percentage"        "50.00" "$(cut -f4 <<< "$out")"
check "low read flag"             "low"   "$(cut -f5 <<< "$out")"
check "reads gzip input"          "2"     "$(bin/readqc "$tmp/t2.fastq.gz" | tail -1 | cut -f2)"
check "version matches VERSION"   "readqc $(cat VERSION)" "$(bin/readqc --version)"
if bin/readqc "$tmp/missing.fastq" > /dev/null 2>&1; then rc=0; else rc=$?; fi
check "fails on a missing file"   "1"     "$rc"

if (( fails > 0 )); then echo "$fails test(s) failed"; exit 1; fi
echo "all tests passed"
