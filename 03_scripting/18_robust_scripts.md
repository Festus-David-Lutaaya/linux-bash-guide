# 18 · Robust scripts: strict mode, traps, debugging and ShellCheck

**You will learn:** how to make scripts stop on errors instead of carrying on with bad data; how to
clean up temporary files even when something fails; how to find bugs; and a template to start every
script from.

## The problem: Bash carries on after errors

By default, when a command fails, Bash prints the error and runs the next line as if nothing happened:

```bash
cat > fragile.sh << 'EOF'
#!/usr/bin/env bash
cd /folder/that/does/not/exist
echo "now deleting temporary files in $(pwd)"
EOF
bash fragile.sh
```
```text
fragile.sh: line 2: cd: /folder/that/does/not/exist: No such file or directory
now deleting temporary files in /home/learner/course
```

The `cd` failed, yet the script continued in the wrong folder. Had the next line been `rm -rf *`, it
would have deleted the wrong files.

## Strict mode: set -euo pipefail

Put this line near the top of every script:

```bash
set -euo pipefail
```

| setting | effect |
|---|---|
| `-e` (errexit) | stop as soon as a command fails |
| `-u` (nounset) | treat an unset variable as an error, instead of an empty string |
| `-o pipefail` | a pipeline fails if **any** command in it fails, not just the last |

```bash
cat > strict.sh << 'EOF'
#!/usr/bin/env bash
set -euo pipefail
cd /folder/that/does/not/exist
echo "this line is never reached"
EOF
bash strict.sh; echo "exit code: $?"
```
```text
strict.sh: line 3: cd: /folder/that/does/not/exist: No such file or directory
exit code: 1
```

### -u catches typos and missing values

```bash
cat > unset_demo.sh << 'EOF'
#!/usr/bin/env bash
set -euo pipefail
output_dir="results"
echo "cleaning ${outptu_dir}/tmp"
EOF
bash unset_demo.sh; echo "exit code: $?"
```
```text
unset_demo.sh: line 4: outptu_dir: unbound variable
exit code: 1
```

Without `-u`, the typo would make the path `/tmp`. Use `${var:-default}` for variables that are allowed
to be empty, such as optional arguments: `input="${1:-}"`.

### pipefail catches failures inside pipes

```bash
bash -c 'zcat data/missing.fastq.gz | wc -l; echo "exit code: $?"'
bash -c 'set -o pipefail; zcat data/missing.fastq.gz | wc -l; echo "exit code: $?"'
```
```text
gzip: data/missing.fastq.gz: No such file or directory
0
exit code: 0
gzip: data/missing.fastq.gz: No such file or directory
0
exit code: 1
```

Without `pipefail`, the pipeline "succeeded" because `wc` worked and counted zero lines: a silently
wrong result.

### Living with -e

Some commands fail as part of normal use, such as `grep` finding nothing. Handle them explicitly:

```bash
cat > grep_e.sh << 'EOF'
#!/usr/bin/env bash
set -euo pipefail
n=$(grep -c "saliva" data/samples.csv || true)
echo "saliva samples: $n"
if grep -q "stool" data/samples.csv; then echo "stool samples present"; fi
echo "finished"
EOF
bash grep_e.sh
```
```text
saliva samples: 0
stool samples present
finished
```

- `|| true` accepts the failure
- commands tested by `if`, `while`, `&&` and `||` do not trigger `-e`

`(( count++ ))` returns failure when the value was 0, which stops a strict script; use
`count=$(( count + 1 ))` instead.

## Cleaning up with trap

`trap` runs a command when the script exits, for any reason: success, error or Ctrl + C. Combined with
`mktemp`, which creates a unique temporary file or folder, it guarantees clean-up:

```bash
cat > trap_demo.sh << 'EOF'
#!/usr/bin/env bash
set -euo pipefail

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"; echo "cleaned up $tmpdir" >&2' EXIT

echo "working in $tmpdir"
cut -d, -f2 data/samples.csv > "$tmpdir/sites.txt"
sort "$tmpdir/sites.txt" | uniq -c | head -3
false          # simulate a failure halfway through
echo "never reached"
EOF
bash trap_demo.sh; echo "exit code: $?"
```
```text
working in /tmp/tmp.MhKH4fv4BZ
     41 East
     88 North
     70 South
cleaned up /tmp/tmp.MhKH4fv4BZ
exit code: 1
```

The temporary folder was removed even though the script failed. Common signals for `trap`: `EXIT`
(always), `ERR` (a command failed), `INT` (Ctrl + C), `TERM` (killed, for example by a cluster scheduler
at its time limit).

### Reporting where it failed

```bash
cat > err_line.sh << 'EOF'
#!/usr/bin/env bash
set -euo pipefail
trap 'echo "ERROR: line $LINENO: \"$BASH_COMMAND\" exited with status $?" >&2' ERR

echo "step 1"
ls data/samples.csv > /dev/null
echo "step 2"
ls data/samples_2030.csv > /dev/null
echo "step 3"
EOF
bash err_line.sh 2>&1
```
```text
step 1
step 2
ls: cannot access 'data/samples_2030.csv': No such file or directory
ERROR: line 8: "ls data/samples_2030.csv > /dev/null" exited with status 2
```

## Debugging

| technique | how |
|---|---|
| trace every command | `bash -x script.sh` |
| trace one section | `set -x` before it, `set +x` after |
| better trace prefix | `export PS4='+ ${BASH_SOURCE}:${LINENO}: '` |
| check syntax without running | `bash -n script.sh` |
| print values | `echo "DEBUG: var=[$var]" >&2` (brackets reveal spaces) |
| static analysis | `shellcheck script.sh` |

```bash
cat > buggy.sh << 'EOF'
#!/usr/bin/env bash
for f in data/weather/*.csv; do
    total=$(awk -F, 'NR > 1 { s += $4 } END { print s }' $f)
    if [ $total > 1800 ]; then
        echo "$f is wet"
    fi
done
EOF
bash -n buggy.sh && echo "syntax OK"
bash buggy.sh
ls
```
```text
syntax OK
data/weather/station_alpha.csv is wet
data/weather/station_bravo.csv is wet
data/weather/station_charlie.csv is wet
data/weather/station_delta.csv is wet
data/weather/station_echo.csv is wet
1800
buggy.sh
data
err_line.sh
fragile.sh
grep_e.sh
scripts
strict.sh
trap_demo.sh
unset_demo.sh
```

The syntax is valid and the script reports *every* station as wet; worse, a file appeared whose name
is a number. Inside `[ ]`, `>` is a **redirection**, not a comparison: each test wrote an empty file
named `1800` and was always true. This is exactly the kind of bug ShellCheck finds.

## ShellCheck

[ShellCheck](https://www.shellcheck.net/) reads a script and warns about bugs, unquoted variables and
bad practice, each with an explanation code you can look up. Install it with
`sudo apt install shellcheck`, `brew install shellcheck`, or use the website.

```bash
shellcheck buggy.sh
```
```text

In buggy.sh line 3:
    total=$(awk -F, 'NR > 1 { s += $4 } END { print s }' $f)
                                                         ^-- SC2086 (info): Double quote to prevent globbing and word splitting.

Did you mean: 
    total=$(awk -F, 'NR > 1 { s += $4 } END { print s }' "$f")

In buggy.sh line 4:
    if [ $total > 1800 ]; then
         ^----^ SC2086 (info): Double quote to prevent globbing and word splitting.
                ^-- SC2071 (error): > is for string comparisons. Use -gt instead.

Did you mean: 
    if [ "$total" > 1800 ]; then

For more information:
  https://www.shellcheck.net/wiki/SC2071 -- > is for string comparisons. Use ...
  https://www.shellcheck.net/wiki/SC2086 -- Double quote to prevent globbing ...
```

Fixed version:

```bash
rm -f 1800
cat > fixed.sh << 'EOF'
#!/usr/bin/env bash
set -euo pipefail
for f in data/weather/*.csv; do
    total=$(awk -F, 'NR > 1 { s += $4 } END { printf "%d", s }' "$f")
    if (( total > 1800 )); then
        echo "$(basename "$f" .csv) is wet: ${total} mm"
    fi
done
EOF
shellcheck fixed.sh && echo "shellcheck: no problems"
bash fixed.sh
```
```text
shellcheck: no problems
station_bravo is wet: 1999 mm
station_echo is wet: 1905 mm
```

Most editors (VS Code, vim, emacs) can run ShellCheck automatically as you type.

## A script template

The repository's `scripts/template.sh` puts all of this together. Copy it to start a new script:

```bash
cat scripts/template.sh
```
```text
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
... (27 more lines)
```

```bash
cp scripts/template.sh count_types.sh
bash count_types.sh -h
bash count_types.sh -i data/samples.csv -o types.txt && cat types.txt
```
```text
Usage: count_types.sh -i INPUT [-o OUTPUT] [-c COLUMN] [-h]

Count the values in one column of a CSV file (the header row is skipped).

  -i  input CSV file (required)
  -o  output file (default: standard output)
  -c  column number to count (default: 4)
  -h  show this help and exit
[2026-12-07 20:49:52] counting column 4 of data/samples.csv
[2026-12-07 20:49:52] wrote types.txt
     97 swab
     84 blood
     42 urine
     17 stool
```

## Other good practices

- **make scripts safe to rerun** (*idempotent*): `mkdir -p`, check whether outputs already exist
- **write to a temporary name, then rename**: `sort in > out.tmp && mv out.tmp out`. A half-written file
  never looks finished
- **never hard-code paths** inside the script body; put them in variables or options at the top
- **log what was run**: the date, the arguments and tool versions
- **keep scripts in git** (lesson 22)
- **when a script grows past a few hundred lines** or needs complex data structures, consider Python

## Summary

| tool | use |
|---|---|
| `set -euo pipefail` | stop on errors, unset variables, pipe failures |
| `cmd \|\| true` | allow an expected failure |
| `mktemp`, `mktemp -d` | safe temporary files |
| `trap '...' EXIT` | clean up whatever happens |
| `trap '...' ERR` with `$LINENO` | report where it failed |
| `bash -n`, `bash -x`, `set -x` | check syntax, trace |
| `shellcheck` | find bugs before they happen |

## Further reading

- [ShellCheck wiki: list of checks](https://www.shellcheck.net/wiki/)
- [Bash pitfalls](https://mywiki.wooledge.org/BashPitfalls)
- [Google shell style guide](https://google.github.io/styleguide/shellguide.html)
- [Bash FAQ 105: why doesn't set -e do what I expected?](https://mywiki.wooledge.org/BashFAQ/105)

---

[← 17 functions and options](../03_scripting/17_functions_and_options.md) · [course home](../README.md) · [19 processes and jobs →](../04_systems_and_remote/19_processes_and_jobs.md)
