# 13 · Variables, quoting and expansions

**You will learn:** how to store values in variables, the quoting rules that prevent most shell bugs,
parameter expansions that cut and change text without extra programs, arithmetic, arrays, and reading
input.

## Variables

```bash
project="sample_survey"
threads=4
echo "$project uses $threads threads"
```
```text
sample_survey uses 4 threads
```

Rules:

- **no spaces around `=`**: `name = value` runs a command called `name`
- names use letters, digits and `_`, and cannot start with a digit
- read a variable with `$name` or `${name}`
- by convention, your own variables are lower case; UPPER CASE is used for environment variables such
  as `HOME` and `PATH`

```bash
name = "test"
```
```text
bash: name: command not found
```

Braces mark where a name ends:

```bash
sample="S0001"
echo "$sample_backup.csv"
echo "${sample}_backup.csv"
```
```text
.csv
S0001_backup.csv
```

The first line printed only `.csv`, because Bash looked for a variable called `sample_backup`, which
does not exist. An unset variable is silently empty; lesson 18 shows how to make that an error.

## Command substitution

```bash
n_files=$(ls data/reads | wc -l)
today=$(date +%F)
echo "$n_files read files on $today"
```
```text
12 read files on 2026-12-07
```

The older form uses backticks, `` `command` ``; prefer `$( )`, which can be nested and is easier to
read.

## Quoting: the most important rule in Bash

| quotes | `$var` and `$(cmd)` inside | spaces |
|---|---|---|
| none | expanded, then **split into words and wildcards expanded** | separate words |
| `"double"` | expanded, kept as one piece | kept |
| `'single'` | **not** expanded: everything literal | kept |

```bash
file="Field notes 2025.txt"
echo '$file'
echo "$file"
```
```text
$file
Field notes 2025.txt
```

Why it matters: without quotes, a value with spaces becomes several arguments.

```bash
cd data/messy
file="Field notes 2025.txt"
ls -l $file
```
```text
ls: cannot access 'Field': No such file or directory
ls: cannot access 'notes': No such file or directory
ls: cannot access '2025.txt': No such file or directory
```

```bash
ls -l "$file"
cd ~/course
```
```text
-rw-r--r-- 1 learner learner 54 Dec  7 20:19 Field notes 2025.txt
```

**Rule: always put variables in double quotes** (`"$file"`, `"$@"`, `"$(cmd)"`), unless you have a
specific reason not to. This one habit prevents most shell bugs.

Wildcards are also expanded in unquoted variables:

```bash
pattern="data/*.tsv"
echo $pattern
echo "$pattern"
```
```text
data/sites.tsv data/variants.tsv
data/*.tsv
```

### Escaping

A backslash removes the special meaning of the next character:

```bash
echo "The price is \$5 and a quote looks like \""
echo 'It'"'"'s awkward to put a single quote in single quotes'
echo "It's easier in double quotes"
```
```text
The price is $5 and a quote looks like "
It's awkward to put a single quote in single quotes
It's easier in double quotes
```

`$'...'` lets you write special characters such as tab and newline:

```bash
printf '%s\n' $'col1\tcol2'
```
```text
col1	col2
```

## Parameter expansion: working with text in variables

Bash can trim and change variable values directly, with no extra programs. These are used constantly
for file names:

```bash
path="/home/learner/course/data/reads/sample_07.fastq.gz"
echo "${path##*/}"
echo "${path%/*}"
echo "${path%.gz}"
echo "${path%%.*}"
```
```text
sample_07.fastq.gz
/home/learner/course/data/reads
/home/learner/course/data/reads/sample_07.fastq
/home/learner/course/data/reads/sample_07
```

| expansion | result | remembers as |
|---|---|---|
| `${var#pattern}` | remove the **shortest** match from the **start** | `#` is left of `$` on the keyboard |
| `${var##pattern}` | remove the **longest** match from the start | |
| `${var%pattern}` | remove the shortest match from the **end** | `%` is right of `$` |
| `${var%%pattern}` | remove the longest match from the end | |

The usual uses:

```bash
file="sample_07.fastq.gz"
base="${file%%.*}"
echo "$base"
echo "${base}.trimmed.fastq.gz"
echo "${file#sample_}"
```
```text
sample_07
sample_07.trimmed.fastq.gz
07.fastq.gz
```

`basename` and `dirname` do the same jobs as separate commands:

```bash
basename /home/learner/course/data/sites.tsv
basename /home/learner/course/data/sites.tsv .tsv
dirname /home/learner/course/data/sites.tsv
```
```text
sites.tsv
sites
/home/learner/course/data
```

### More expansions

| expansion | gives |
|---|---|
| `${#var}` | length |
| `${var:2:5}` | 5 characters starting at position 2 (from 0) |
| `${var/old/new}`, `${var//old/new}` | replace first, all |
| `${var^^}`, `${var,,}` | upper case, lower case |
| `${var:-default}` | the value, or `default` if unset or empty |
| `${var:=default}` | as above, and also assign it |
| `${var:?message}` | stop with an error message if unset or empty |

```bash
id="S0042"
echo "${#id} ${id:1} ${id:0:1}"
result="positive"; site="North site"
echo "${result^^} ${site// /_}"
echo "threads: ${THREADS:-1}"
THREADS=8
echo "threads: ${THREADS:-1}"
```
```text
5 0042 S
POSITIVE North_site
threads: 1
threads: 8
```

`${THREADS:-1}` is how scripts provide defaults that users can override.

## Arithmetic

Bash does whole-number arithmetic in `$(( ))`:

```bash
a=17; b=5
echo $(( a + b )) $(( a - b )) $(( a * b )) $(( a / b )) $(( a % b )) $(( a ** 2 ))
(( a++ ))
echo "$a"
```
```text
22 12 85 3 2 289
18
```

Inside `(( ))`, the `$` before variable names is optional. **Division drops decimals.** For decimals,
use `awk` or `bc`:

```bash
echo $(( 7 / 2 ))
awk 'BEGIN { printf "%.2f\n", 7 / 2 }'
echo "scale=3; 7 / 2" | bc
```
```text
3
3.50
3.500
```

```bash
lines=$(zcat data/reads/sample_03.fastq.gz | wc -l)
reads=$(( lines / 4 ))
echo "sample_03 has $reads reads"
```
```text
sample_03 has 2024 reads
```

## Arrays

An array holds a list of values:

```bash
sites=("North" "South" "East" "West")
echo "${sites[0]}"
echo "${sites[@]}"
echo "${#sites[@]} sites"
sites+=("Central")
echo "${sites[-1]}"
```
```text
North
North South East West
4 sites
Central
```

| syntax | gives |
|---|---|
| `arr=(a b c)` | create |
| `${arr[0]}` | first item (counting from 0) |
| `"${arr[@]}"` | all items, each kept separate (always quote) |
| `${#arr[@]}` | number of items |
| `arr+=(d)` | append |
| `${!arr[@]}` | the indices |

An array from files or command output:

```bash
files=(data/sequences/*.fasta)
echo "${#files[@]} FASTA files; first: ${files[0]}"
mapfile -t ids < <(cut -d, -f1 data/samples.csv | tail -n +2 | head -5)
echo "${ids[@]}"
```
```text
6 FASTA files; first: data/sequences/geneA.fasta
S0001 S0002 S0003 S0004 S0005
```

Associative arrays use text keys (Bash 4+):

```bash
declare -A region=([North]="Northern" [South]="Southern")
echo "${region[North]}"
for k in "${!region[@]}"; do echo "$k -> ${region[$k]}"; done
```
```text
Northern
South -> Southern
North -> Northern
```

## Reading input: read

`read` takes a line from standard input into variables:

```bash
read -r first second rest <<< "alpha bravo charlie delta"
echo "$first | $second | $rest"
```
```text
alpha | bravo | charlie delta
```

```bash
IFS=, read -r id site date type result ct <<< "S0003,North,2024-04-18,stool,positive,16.5"
echo "$id from $site was $result (CT $ct)"
```
```text
S0003 from North was positive (CT 16.5)
```

`IFS` (internal field separator) sets the character that splits fields; `-r` keeps backslashes as they
are and should always be used.

Asking the user a question in a script:

```bash
read -r -p "Output folder: " outdir
read -r -s -p "Password: " pw        # -s hides what is typed
```

## Shell variables and environment variables

A normal variable exists only in the current shell. `export` makes it an **environment variable**,
visible to programs started from this shell:

```bash
greeting="hello"
bash -c 'echo "child sees: [$greeting]"'
export greeting
bash -c 'echo "child sees: [$greeting]"'
```
```text
child sees: []
child sees: [hello]
```

```bash
echo "$HOME | $USER | $SHELL"
```
```text
/home/learner | learner | /bin/bash
```

Setting a variable for a single command: `THREADS=8 ./run.sh`. Lesson 20 covers the environment in
detail.

## Summary

| task | syntax |
|---|---|
| set, use | `x=5`, `"$x"`, `"${x}_suffix"` |
| command output | `"$(command)"` |
| quoting | `"..."` expands variables; `'...'` keeps everything literal |
| strip path, extension | `${f##*/}`, `${f%.*}`, `${f%%.*}` |
| default value | `${x:-default}` |
| arithmetic | `$(( a * b ))`; decimals with `awk` or `bc` |
| arrays | `a=(x y)`, `"${a[@]}"`, `${#a[@]}` |
| read input | `read -r var`, `IFS=, read -r a b` |
| export | `export VAR=value` |

## Further reading

- [Bash manual: shell parameter expansion](https://www.gnu.org/software/bash/manual/html_node/Shell-Parameter-Expansion.html)
- [Quotes (Greg's wiki)](https://mywiki.wooledge.org/Quotes)
- [Bash pitfalls](https://mywiki.wooledge.org/BashPitfalls)

---

[← 12 archives and transfer](../02_text_processing/12_archives_and_transfer.md) · [course home](../README.md) · [14 first scripts →](../03_scripting/14_first_scripts.md)
