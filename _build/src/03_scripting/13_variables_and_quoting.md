# 13 · Variables, quoting and expansions

**You will learn:** how to store values in variables, the quoting rules that prevent most shell bugs,
parameter expansions that cut and change text without extra programs, arithmetic, arrays, and reading
input.

## Variables

```bash run
project="sample_survey"
threads=4
echo "$project uses $threads threads"
```

Rules:

- **no spaces around `=`**: `name = value` runs a command called `name`
- names use letters, digits and `_`, and cannot start with a digit
- read a variable with `$name` or `${name}`
- by convention, your own variables are lower case; UPPER CASE is used for environment variables such
  as `HOME` and `PATH`

```bash run
name = "test"
```

Braces mark where a name ends:

```bash run
sample="S0001"
echo "$sample_backup.csv"
echo "${sample}_backup.csv"
```

The first line printed only `.csv`, because Bash looked for a variable called `sample_backup`, which
does not exist. An unset variable is silently empty; lesson 18 shows how to make that an error.

## Command substitution

```bash run
n_files=$(ls data/reads | wc -l)
today=$(date +%F)
echo "$n_files read files on $today"
```

The older form uses backticks, `` `command` ``; prefer `$( )`, which can be nested and is easier to
read.

## Quoting: the most important rule in Bash

| quotes | `$var` and `$(cmd)` inside | spaces |
|---|---|---|
| none | expanded, then **split into words and wildcards expanded** | separate words |
| `"double"` | expanded, kept as one piece | kept |
| `'single'` | **not** expanded: everything literal | kept |

```bash run
file="Field notes 2025.txt"
echo '$file'
echo "$file"
```

Why it matters: without quotes, a value with spaces becomes several arguments.

```bash run
cd data/messy
file="Field notes 2025.txt"
ls -l $file
```

```bash run
ls -l "$file"
cd ~/course
```

**Rule: always put variables in double quotes** (`"$file"`, `"$@"`, `"$(cmd)"`), unless you have a
specific reason not to. This one habit prevents most shell bugs.

Wildcards are also expanded in unquoted variables:

```bash run
pattern="data/*.tsv"
echo $pattern
echo "$pattern"
```

### Escaping

A backslash removes the special meaning of the next character:

```bash run
echo "The price is \$5 and a quote looks like \""
echo 'It'"'"'s awkward to put a single quote in single quotes'
echo "It's easier in double quotes"
```

`$'...'` lets you write special characters such as tab and newline:

```bash run
printf '%s\n' $'col1\tcol2'
```

## Parameter expansion: working with text in variables

Bash can trim and change variable values directly, with no extra programs. These are used constantly
for file names:

```bash run
path="/home/learner/course/data/reads/sample_07.fastq.gz"
echo "${path##*/}"
echo "${path%/*}"
echo "${path%.gz}"
echo "${path%%.*}"
```

| expansion | result | remembers as |
|---|---|---|
| `${var#pattern}` | remove the **shortest** match from the **start** | `#` is left of `$` on the keyboard |
| `${var##pattern}` | remove the **longest** match from the start | |
| `${var%pattern}` | remove the shortest match from the **end** | `%` is right of `$` |
| `${var%%pattern}` | remove the longest match from the end | |

The usual uses:

```bash run
file="sample_07.fastq.gz"
base="${file%%.*}"
echo "$base"
echo "${base}.trimmed.fastq.gz"
echo "${file#sample_}"
```

`basename` and `dirname` do the same jobs as separate commands:

```bash run
basename /home/learner/course/data/sites.tsv
basename /home/learner/course/data/sites.tsv .tsv
dirname /home/learner/course/data/sites.tsv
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

```bash run
id="S0042"
echo "${#id} ${id:1} ${id:0:1}"
result="positive"; site="North site"
echo "${result^^} ${site// /_}"
echo "threads: ${THREADS:-1}"
THREADS=8
echo "threads: ${THREADS:-1}"
```

`${THREADS:-1}` is how scripts provide defaults that users can override.

## Arithmetic

Bash does whole-number arithmetic in `$(( ))`:

```bash run
a=17; b=5
echo $(( a + b )) $(( a - b )) $(( a * b )) $(( a / b )) $(( a % b )) $(( a ** 2 ))
(( a++ ))
echo "$a"
```

Inside `(( ))`, the `$` before variable names is optional. **Division drops decimals.** For decimals,
use `awk` or `bc`:

```bash run
echo $(( 7 / 2 ))
awk 'BEGIN { printf "%.2f\n", 7 / 2 }'
echo "scale=3; 7 / 2" | bc
```

```bash run
lines=$(zcat data/reads/sample_03.fastq.gz | wc -l)
reads=$(( lines / 4 ))
echo "sample_03 has $reads reads"
```

## Arrays

An array holds a list of values:

```bash run
sites=("North" "South" "East" "West")
echo "${sites[0]}"
echo "${sites[@]}"
echo "${#sites[@]} sites"
sites+=("Central")
echo "${sites[-1]}"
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

```bash run
files=(data/sequences/*.fasta)
echo "${#files[@]} FASTA files; first: ${files[0]}"
mapfile -t ids < <(cut -d, -f1 data/samples.csv | tail -n +2 | head -5)
echo "${ids[@]}"
```

Associative arrays use text keys (Bash 4+):

```bash run
declare -A region=([North]="Northern" [South]="Southern")
echo "${region[North]}"
for k in "${!region[@]}"; do echo "$k -> ${region[$k]}"; done
```

## Reading input: read

`read` takes a line from standard input into variables:

```bash run
read -r first second rest <<< "alpha bravo charlie delta"
echo "$first | $second | $rest"
```

```bash run
IFS=, read -r id site date type result ct <<< "S0003,North,2024-04-18,stool,positive,16.5"
echo "$id from $site was $result (CT $ct)"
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

```bash run
greeting="hello"
bash -c 'echo "child sees: [$greeting]"'
export greeting
bash -c 'echo "child sees: [$greeting]"'
```

```bash run
echo "$HOME | $USER | $SHELL"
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
