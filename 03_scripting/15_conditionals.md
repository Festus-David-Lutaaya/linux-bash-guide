# 15 · Making decisions: if, tests and case

**You will learn:** how to run commands only when a condition is true, the tests available for files,
text and numbers, and `case` for choosing between many options.

## if

```text
if condition; then
    commands
elif other_condition; then
    commands
else
    commands
fi
```

The condition is **any command**: `if` runs the `then` part when the command exits with 0 (success).

```bash
if grep -q "ERROR" data/logs/pipeline.log; then
    echo "the log contains errors"
fi
```
```text
the log contains errors
```

## Tests: [[ ]]

`[[ ... ]]` is Bash's test command. It is safer and more capable than the older `[ ... ]` (also called
`test`), which you will see in older scripts. **Spaces inside the brackets are required.**

### File tests

| test | true if |
|---|---|
| `-e path` | exists |
| `-f path` | is a regular file |
| `-d path` | is a directory |
| `-s path` | exists and is not empty |
| `-r`, `-w`, `-x` | readable, writable, executable |
| `-L path` | is a symbolic link |
| `a -nt b` | a is newer than b |

```bash
for p in data/sites.tsv data/reads data/project/tmp_001.tmp data/nothing.csv; do
    if [[ -d "$p" ]]; then
        echo "$p: directory"
    elif [[ -s "$p" ]]; then
        echo "$p: file with data"
    elif [[ -e "$p" ]]; then
        echo "$p: empty file"
    else
        echo "$p: does not exist"
    fi
done
```
```text
data/sites.tsv: file with data
data/reads: directory
data/project/tmp_001.tmp: empty file
data/nothing.csv: does not exist
```

A typical use: only redo work if the output is missing or older than the input:

```bash
input=data/samples.csv
output=site_counts.txt
if [[ ! -e "$output" || "$input" -nt "$output" ]]; then
    echo "creating $output"
    cut -d, -f2 "$input" | sort | uniq -c > "$output"
else
    echo "$output is up to date"
fi
```
```text
creating site_counts.txt
```

Run it again and it skips the work. This is the idea behind `make` (lesson 28).

```bash
if [[ ! -e "$output" || "$input" -nt "$output" ]]; then echo "creating"; else echo "$output is up to date"; fi
```
```text
site_counts.txt is up to date
```

### Text tests

| test | true if |
|---|---|
| `-z "$s"` | the string is empty |
| `-n "$s"` | the string is not empty |
| `"$a" == "$b"`, `!=` | equal, not equal |
| `"$s" == pat*` | matches a wildcard pattern (right side unquoted) |
| `"$s" =~ regex` | matches a regular expression |
| `"$a" < "$b"` | sorts before (alphabetically) |

```bash
file="sample_07.fastq.gz"
if [[ "$file" == *.gz ]]; then echo "compressed"; fi
if [[ "$file" =~ ^sample_([0-9]+) ]]; then echo "sample number ${BASH_REMATCH[1]}"; fi
```
```text
compressed
sample number 07
```

`BASH_REMATCH` holds the parts captured by the regular expression's brackets.

```bash
answer=""
if [[ -z "$answer" ]]; then echo "no answer given"; fi
```
```text
no answer given
```

### Number tests

| test | means |
|---|---|
| `-eq`, `-ne` | equal, not equal |
| `-lt`, `-le` | less than, less or equal |
| `-gt`, `-ge` | greater than, greater or equal |

Or use arithmetic `(( ))` with the usual symbols:

```bash
reads=$(( $(zcat data/reads/sample_04.fastq.gz | wc -l) / 4 ))
min_reads=2000
if [[ $reads -lt $min_reads ]]; then
    echo "sample_04: $reads reads, below $min_reads: flag for re-sequencing"
else
    echo "sample_04: $reads reads, OK"
fi
if (( reads >= 1500 )); then echo "at least 1500 reads"; fi
```
```text
sample_04: 1679 reads, below 2000: flag for re-sequencing
at least 1500 reads
```

**`==` and `<` compare as text, not numbers** inside `[[ ]]`: `[[ 10 < 9 ]]` is true, because "1" sorts
before "9". Use `-lt` or `(( ))` for numbers. Neither handles decimals; compare those with awk:

```bash
ct="23.7"
if awk -v x="$ct" 'BEGIN { exit !(x < 25) }'; then echo "CT $ct is below 25"; fi
```
```text
CT 23.7 is below 25
```

### Combining tests

| inside `[[ ]]` | between commands |
|---|---|
| `&&` and, `\|\|` or, `!` not, `( )` grouping | `cmd1 && cmd2`, `cmd1 \|\| cmd2` |

```bash
f=data/samples.csv
if [[ -f "$f" && -r "$f" && "$f" == *.csv ]]; then echo "readable CSV"; fi
```
```text
readable CSV
```

### Short forms

For a single action, `&&` and `||` are often used instead of `if`:

```bash
[[ -d results ]] || mkdir results
[[ -d results ]] && echo "results folder ready"
```
```text
results folder ready
```

## case: one of many options

`case` compares a value against patterns, which is neater than a long chain of `elif`s:

```bash
for f in data/samples.csv data/sites.tsv data/reads/sample_01.fastq.gz data/sequences/geneA.fasta README; do
    case "$f" in
        *.csv)            kind="comma-separated table" ;;
        *.tsv)            kind="tab-separated table" ;;
        *.fastq.gz|*.fq.gz) kind="compressed reads" ;;
        *.fasta|*.fa)     kind="sequences" ;;
        *)                kind="unknown type" ;;
    esac
    echo "$(basename "$f"): $kind"
done
```
```text
samples.csv: comma-separated table
sites.tsv: tab-separated table
sample_01.fastq.gz: compressed reads
geneA.fasta: sequences
README: unknown type
```

Each pattern ends with `)`, each branch with `;;`, `|` separates alternatives, and `*)` catches
everything else. `case` is often used for script commands, such as `./tool.sh start|stop|status`:

```bash
cat > service.sh << 'EOF'
#!/usr/bin/env bash
case "${1:-}" in
    start)  echo "starting" ;;
    stop)   echo "stopping" ;;
    status) echo "running" ;;
    *)      echo "Usage: $0 {start|stop|status}" >&2; exit 1 ;;
esac
EOF
chmod +x service.sh
./service.sh status
./service.sh restart; echo "exit code: $?"
```
```text
running
Usage: ./service.sh {start|stop|status}
exit code: 1
```

## Summary

| need | syntax |
|---|---|
| condition on a command | `if grep -q x file; then ...; fi` |
| file exists / non-empty / folder | `[[ -e f ]]`, `[[ -s f ]]`, `[[ -d d ]]` |
| newer than | `[[ a -nt b ]]` |
| text equal, pattern, regex | `[[ $a == "$b" ]]`, `[[ $f == *.gz ]]`, `[[ $s =~ re ]]` |
| empty / not empty | `[[ -z $s ]]`, `[[ -n $s ]]` |
| numbers | `[[ $n -lt 5 ]]`, `(( n < 5 ))` |
| decimals | `awk -v x="$v" 'BEGIN { exit !(x < 2.5) }'` |
| many options | `case "$x" in a) ...;; *) ...;; esac` |

## Further reading

- [Bash manual: conditional constructs](https://www.gnu.org/software/bash/manual/html_node/Conditional-Constructs.html)
- [Bash manual: conditional expressions](https://www.gnu.org/software/bash/manual/html_node/Bash-Conditional-Expressions.html)
- [Tests and conditionals (Greg's wiki)](https://mywiki.wooledge.org/BashGuide/TestsAndConditionals)

---

[← 14 first scripts](../03_scripting/14_first_scripts.md) · [course home](../README.md) · [16 loops →](../03_scripting/16_loops.md)
