# Level 3 solutions: scripting

[Exercises](exercises.md). One possible solution for each.

```bash run hide
mkdir -p practice
```

**1.**

```bash run
f=/home/learner/course/data/reads/sample_09.fastq.gz
echo "${f%/*}"
echo "${f##*/}"
name="${f##*/}"
echo "${name%%.*}"
```

**2.**

```bash run
cat > practice/station_summary.sh << 'EOF'
#!/usr/bin/env bash
# Summarise one weather station file: days, total rain, wettest day.
# Usage: station_summary.sh FILE

if [[ $# -ne 1 ]]; then
    echo "Usage: $(basename "$0") FILE" >&2
    exit 1
fi
file="$1"
if [[ ! -f "$file" ]]; then
    echo "Error: no such file: $file" >&2
    exit 1
fi

station=$(basename "$file" .csv)
station="${station#station_}"
awk -F, -v s="$station" -v OFS='\t' '
    NR > 1 { days++; total += $4; if ($4 > max) { max = $4; wettest = $1 } }
    END    { printf "%s\t%d\t%.1f\t%s\n", s, days, total, wettest }' "$file"
EOF
chmod +x practice/station_summary.sh
practice/station_summary.sh data/weather/station_alpha.csv
practice/station_summary.sh; echo "exit status: $?"
practice/station_summary.sh data/weather/nowhere.csv; echo "exit status: $?"
```

**3.**

```bash run
{
    printf "station\tdays\ttotal_rain_mm\twettest_day\n"
    for f in data/weather/*.csv; do
        practice/station_summary.sh "$f"
    done
} > practice/station_summary.tsv
column -t practice/station_summary.tsv
```

The braces send the output of the whole group into one file.

**4.**

```bash run
cat > practice/classify.sh << 'EOF'
#!/usr/bin/env bash
# Classify each path given on the command line.
for p in "$@"; do
    if [[ -d "$p" ]]; then
        kind="folder"
    elif [[ ! -e "$p" ]]; then
        kind="missing"
    else
        case "$p" in
            *.csv|*.tsv)        kind="table" ;;
            *.fastq.gz|*.fq.gz) kind="compressed reads" ;;
            *.fasta|*.fa)       kind="FASTA" ;;
            *)                  kind="other file" ;;
        esac
    fi
    printf "%-35s %s\n" "$p" "$kind"
done
EOF
chmod +x practice/classify.sh
practice/classify.sh data data/sites.tsv data/reads/sample_01.fastq.gz data/sequences/geneB.fasta data/text/todo.txt data/nothing.txt
```

**5.**

```bash run
tail -n +2 data/sites.tsv | while IFS=$'\t' read -r site region lab lat lon; do
    echo "$site ($region region) is tested by $lab"
done
```

**6.**

```bash run
n_reads() {
    local lines
    lines=$(zcat "$1" | wc -l)
    echo $(( lines / 4 ))
}
for f in data/reads/*.fastq.gz; do
    n=$(n_reads "$f")
    (( n < 2000 )) && echo "$(basename "$f" .fastq.gz): $n reads"
done
```

**7 and 8.** Both in one script:

```bash run
cat > practice/station_report.sh << 'EOF'
#!/usr/bin/env bash
# Summarise a weather station file.
set -euo pipefail

usage() {
    echo "Usage: $(basename "$0") -i FILE [-t MM] [-h]"
    echo "  -i  weather CSV file (required)"
    echo "  -t  threshold in mm for heavy-rain days (default 20)"
}

input=""
threshold=20
while getopts ":i:t:h" opt; do
    case "$opt" in
        i) input="$OPTARG" ;;
        t) threshold="$OPTARG" ;;
        h) usage; exit 0 ;;
        :) echo "Error: -$OPTARG needs a value" >&2; exit 1 ;;
        \?) echo "Error: unknown option -$OPTARG" >&2; usage >&2; exit 1 ;;
    esac
done
[[ -n "$input" ]] || { usage >&2; exit 1; }
[[ -f "$input" ]] || { echo "Error: no such file: $input" >&2; exit 1; }

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

tail -n +2 "$input" > "$tmp"
days=$(wc -l < "$tmp")
heavy=$(awk -F, -v t="$threshold" '$4 >= t' "$tmp" | wc -l)
total=$(awk -F, '{ s += $4 } END { printf "%.1f", s }' "$tmp")
echo "$(basename "$input" .csv): $days days, $total mm, $heavy days with at least $threshold mm"
EOF
chmod +x practice/station_report.sh
shellcheck practice/station_report.sh && echo "shellcheck: OK"
practice/station_report.sh -i data/weather/station_echo.csv
practice/station_report.sh -i data/weather/station_echo.csv -t 40
```

**9.** Three bugs:

- `wc -l $file` prints the count *and the file name*, so `total` is not a number. Use `wc -l < "$file"`,
  and subtract 1 for the header.
- `$(( n / total * 100 ))` does whole-number division first, so the result is always 0. Multiply first,
  or use awk for decimals.
- `grep -c $type` counts the word anywhere on the line; match the type column exactly. Quotes are also
  missing around the variables.

```bash run
cat > practice/type_share.sh << 'EOF'
#!/usr/bin/env bash
set -euo pipefail
file=data/samples.csv
total=$(( $(wc -l < "$file") - 1 ))
for type in blood swab urine stool; do
    n=$(awk -F, -v t="$type" 'NR > 1 && $4 == t' "$file" | wc -l)
    awk -v t="$type" -v n="$n" -v total="$total" 'BEGIN { printf "%s: %.1f%%\n", t, 100 * n / total }'
done
EOF
shellcheck practice/type_share.sh && bash practice/type_share.sh
```
