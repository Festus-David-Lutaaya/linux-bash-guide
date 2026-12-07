# 17 · Functions and command-line options

**You will learn:** how to organise scripts into functions, use local variables and return values,
accept options like `-o output -t 4` with `getopts`, and share functions between scripts.

## Functions

A function is a named group of commands inside a script or shell session:

```bash
greet() {
    echo "Hello, $1"
}
greet "North team"
greet "South team"
```
```text
Hello, North team
Hello, South team
```

Functions receive arguments exactly like scripts: `$1`, `$2`, `$#`, `"$@"`. They must be defined
before they are called.

```bash
count_reads() {
    local file="$1"
    local lines
    lines=$(zcat "$file" | wc -l)
    echo $(( lines / 4 ))
}

for f in data/reads/sample_0[1-3].fastq.gz; do
    echo "$(basename "$f"): $(count_reads "$f") reads"
done
```
```text
sample_01.fastq.gz: 2662 reads
sample_02.fastq.gz: 2936 reads
sample_03.fastq.gz: 2024 reads
```

### local variables

Without `local`, a variable set inside a function changes the variable of the same name everywhere in
the script, a common source of bugs:

```bash
name="outer"
change() { name="changed inside"; }
change
echo "$name"

name="outer"
change_local() { local name="changed inside"; }
change_local
echo "$name"
```
```text
changed inside
outer
```

**Make every variable inside a function `local`.**

### Returning values

A function's **output** (what it echoes) is its result; capture it with `$( )`. Its **return code**
(`return 0` to `return 255`) signals success or failure, just like a command's exit code:

```bash
is_gzip() {
    [[ "$1" == *.gz ]]
}
for f in data/reads/sample_01.fastq.gz data/samples.csv; do
    if is_gzip "$f"; then echo "$f: gzip"; else echo "$f: plain"; fi
done
```
```text
data/reads/sample_01.fastq.gz: gzip
data/samples.csv: plain
```

A function returns the exit code of its last command, so `is_gzip` needs no explicit `return`.

```bash
gc_content() {
    # GC percentage of all sequences in a FASTA file
    grep -v '>' "$1" | tr -d '\n' | awk '{ n = length($0); gc = gsub(/[GCgc]/, ""); printf "%.1f\n", 100 * gc / n }'
}
for f in data/sequences/*.fasta; do
    printf "%-8s %s%%\n" "$(basename "$f" .fasta)" "$(gc_content "$f")"
done
```
```text
geneA    40.7%
geneB    54.9%
geneC    60.8%
geneD    37.5%
geneE    50.1%
geneF    46.1%
```

## A logging function

Almost every script benefits from timestamped messages on standard error:

```bash
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2
}
log "starting analysis"
log "found $(ls data/reads | wc -l) read files"
```
```text
[2026-12-07 20:49:52] starting analysis
[2026-12-07 20:49:52] found 12 read files
```

Because the messages go to stderr, they do not mix with the script's real output, and can be saved
separately (`2> run.log`).

## Command-line options with getopts

Positional arguments (`$1`, `$2`) are fine for one or two values. For more, users expect options:
`-i input -o output -t 4 -v`. `getopts` parses them.

```bash
cat > summarise_reads.sh << 'EOF'
#!/usr/bin/env bash
# Summarise read counts for every FASTQ file in a folder.

usage() {
    cat << USAGE
Usage: $(basename "$0") -i INPUT_DIR [-o OUTPUT] [-m MIN_READS] [-v] [-h]

  -i  folder containing *.fastq.gz files (required)
  -o  output file (default: read_counts.tsv)
  -m  minimum reads; samples below are flagged (default: 2000)
  -v  verbose: report each file as it is counted
  -h  show this help
USAGE
}

input=""
output="read_counts.tsv"
min_reads=2000
verbose=false

while getopts ":i:o:m:vh" opt; do
    case "$opt" in
        i) input="$OPTARG" ;;
        o) output="$OPTARG" ;;
        m) min_reads="$OPTARG" ;;
        v) verbose=true ;;
        h) usage; exit 0 ;;
        :) echo "Error: -$OPTARG needs a value" >&2; usage >&2; exit 1 ;;
        \?) echo "Error: unknown option -$OPTARG" >&2; usage >&2; exit 1 ;;
    esac
done
shift $(( OPTIND - 1 ))     # anything left over is now in "$@"

if [[ -z "$input" ]]; then
    echo "Error: -i is required" >&2; usage >&2; exit 1
fi
if [[ ! -d "$input" ]]; then
    echo "Error: $input is not a folder" >&2; exit 1
fi

echo -e "sample\treads\tstatus" > "$output"
for f in "$input"/*.fastq.gz; do
    name=$(basename "$f" .fastq.gz)
    reads=$(( $(zcat "$f" | wc -l) / 4 ))
    status=ok
    (( reads < min_reads )) && status=low
    $verbose && echo "counted $name: $reads" >&2
    echo -e "$name\t$reads\t$status" >> "$output"
done
echo "wrote $output" >&2
EOF
chmod +x summarise_reads.sh
./summarise_reads.sh -h
```
```text
Usage: summarise_reads.sh -i INPUT_DIR [-o OUTPUT] [-m MIN_READS] [-v] [-h]

  -i  folder containing *.fastq.gz files (required)
  -o  output file (default: read_counts.tsv)
  -m  minimum reads; samples below are flagged (default: 2000)
  -v  verbose: report each file as it is counted
  -h  show this help
```

```bash
./summarise_reads.sh -i data/reads -o counts.tsv -m 2200
column -t counts.tsv | head -6
```
```text
wrote counts.tsv
sample     reads  status
sample_01  2662   ok
sample_02  2936   ok
sample_03  2024   low
sample_04  1679   low
sample_05  2077   low
```

```bash
./summarise_reads.sh -o counts.tsv; echo "exit code: $?"
./summarise_reads.sh -i data/reads -x; echo "exit code: $?"
```
```text
Error: -i is required
Usage: summarise_reads.sh -i INPUT_DIR [-o OUTPUT] [-m MIN_READS] [-v] [-h]

  -i  folder containing *.fastq.gz files (required)
  -o  output file (default: read_counts.tsv)
  -m  minimum reads; samples below are flagged (default: 2000)
  -v  verbose: report each file as it is counted
  -h  show this help
exit code: 1
Error: unknown option -x
Usage: summarise_reads.sh -i INPUT_DIR [-o OUTPUT] [-m MIN_READS] [-v] [-h]

  -i  folder containing *.fastq.gz files (required)
  -o  output file (default: read_counts.tsv)
  -m  minimum reads; samples below are flagged (default: 2000)
  -v  verbose: report each file as it is counted
  -h  show this help
exit code: 1
```

### How the getopts string works

In `":i:o:m:vh"`:

- each letter is an allowed option
- a letter followed by `:` takes a value, which arrives in `$OPTARG`
- the leading `:` lets your script handle errors itself (the `:)` and `\?)` cases)

`getopts` handles single-letter options only. For long options such as `--input`, write a
`while [[ $# -gt 0 ]]; do case "$1" in ...` loop with `shift`:

```bash
cat > long_opts.sh << 'EOF'
#!/usr/bin/env bash
threads=1; output=out.txt
while [[ $# -gt 0 ]]; do
    case "$1" in
        -t|--threads) threads="$2"; shift 2 ;;
        -o|--output)  output="$2"; shift 2 ;;
        -h|--help)    echo "Usage: $0 [--threads N] [--output FILE] FILES..."; exit 0 ;;
        --)           shift; break ;;
        -*)           echo "Unknown option: $1" >&2; exit 1 ;;
        *)            break ;;
    esac
done
echo "threads=$threads output=$output files: $*"
EOF
chmod +x long_opts.sh
./long_opts.sh --threads 8 -o result.txt a.csv b.csv
```
```text
threads=8 output=result.txt files: a.csv b.csv
```

`shift 2` drops the option and its value, so `$1` moves on to the next argument.

## Sharing functions: source

Functions used by several scripts can live in one file that each script **sources** (reads into
itself):

```bash
mkdir -p lib
cat > lib/common.sh << 'EOF'
# Shared helper functions. Source this file; do not run it.

log() { echo "[$(date '+%H:%M:%S')] $*" >&2; }

die() { log "ERROR: $*"; exit 1; }

require_file() { [[ -s "$1" ]] || die "missing or empty file: $1"; }
EOF

cat > use_lib.sh << 'EOF'
#!/usr/bin/env bash
source "$(dirname "$0")/lib/common.sh"
require_file data/samples.csv
log "samples file found"
require_file data/absent.csv
log "this line is never reached"
EOF
chmod +x use_lib.sh
./use_lib.sh; echo "exit code: $?"
```
```text
[20:49:52] samples file found
[20:49:52] ERROR: missing or empty file: data/absent.csv
exit code: 1
```

`source file` (or `. file`) runs the file *in the current shell*, so its functions and variables
become available. `$(dirname "$0")` finds the library relative to the script, wherever it is called
from.

## Summary

| task | syntax |
|---|---|
| define, call | `name() { ...; }`, `name arg1 arg2` |
| arguments | `$1`, `"$@"`, `$#` inside the function |
| local variables | `local x="$1"` |
| result | `echo` it, capture with `$(name ...)` |
| success / failure | `return 0`, `return 1` |
| options | `while getopts ":a:b" opt; do case ...; done; shift $((OPTIND-1))` |
| long options | `while [[ $# -gt 0 ]]; do case "$1" in ... shift ...` |
| share functions | `source lib/common.sh` |

## Further reading

- [Bash manual: shell functions](https://www.gnu.org/software/bash/manual/html_node/Shell-Functions.html)
- [Bash FAQ 35: handling command-line options](https://mywiki.wooledge.org/BashFAQ/035)

---

[← 16 loops](../03_scripting/16_loops.md) · [course home](../README.md) · [18 robust scripts →](../03_scripting/18_robust_scripts.md)
