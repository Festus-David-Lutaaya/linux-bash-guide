# 16 · Repeating work: loops

**You will learn:** how to repeat commands for every file, sample or line with `for` and `while` loops;
how to read files line by line correctly; and the patterns used to process many files safely.

## for loops

```text
for variable in list; do
    commands using "$variable"
done
```

```bash
for site in North South East West; do
    echo "site: $site"
done
```
```text
site: North
site: South
site: East
site: West
```

### Looping over files

Use a wildcard to give the list. This is the most common loop in data work:

```bash
for f in data/weather/*.csv; do
    days=$(tail -n +2 "$f" | wc -l)
    echo "$(basename "$f" .csv): $days days"
done
```
```text
station_alpha: 365 days
station_bravo: 365 days
station_charlie: 365 days
station_delta: 365 days
station_echo: 365 days
```

**Never loop over `$(ls)`**: names with spaces break apart. A wildcard keeps each name whole:

```bash
cd data/messy
for f in $(ls); do echo "[$f]"; done | head -4
```
```text
[Field]
[notes]
[2025.txt]
[config.ini]
```

```bash
for f in *; do echo "[$f]"; done
cd ~/course
```
```text
[Field notes 2025.txt]
[config.ini]
[emails.txt]
[phone_list.txt]
[windows_export.csv]
```

### Producing new files from each input

Naming outputs after inputs with parameter expansion (lesson 13):

```bash
mkdir -p counts
for f in data/reads/*.fastq.gz; do
    name=$(basename "$f" .fastq.gz)
    reads=$(( $(zcat "$f" | wc -l) / 4 ))
    echo -e "$name\t$reads" > "counts/${name}.txt"
done
ls counts | head -3
cat counts/*.txt | sort -k2 -n | head -3
```
```text
sample_01.txt
sample_02.txt
sample_03.txt
sample_04	1679
sample_11	1774
sample_06	1801
```

### Ranges and sequences

```bash
for i in {1..5}; do printf "%s " "$i"; done; echo
for i in {0..20..5}; do printf "%s " "$i"; done; echo
for i in $(seq -w 1 12); do printf "sample_%s " "$i"; done; echo
for (( i = 0; i < 3; i++ )); do echo "iteration $i"; done
```
```text
1 2 3 4 5 
0 5 10 15 20 
sample_01 sample_02 sample_03 sample_04 sample_05 sample_06 sample_07 sample_08 sample_09 sample_10 sample_11 sample_12 
iteration 0
iteration 1
iteration 2
```

`seq -w` pads with zeros so the numbers match file names like `sample_01`. The last form is a C-style
loop.

### Looping over an array

```bash
genes=(geneA geneC geneE)
for g in "${genes[@]}"; do
    echo "$g: $(grep -c '>' "data/sequences/$g.fasta") sequences"
done
```
```text
geneA: 4 sequences
geneC: 5 sequences
geneE: 6 sequences
```

## When a wildcard matches nothing

If no files match, the loop runs once with the pattern itself as the value:

```bash
for f in data/*.xlsx; do echo "processing $f"; done
```
```text
processing data/*.xlsx
```

Two fixes: turn on `nullglob` so an unmatched pattern becomes nothing, or check inside the loop.

```bash
shopt -s nullglob
for f in data/*.xlsx; do echo "processing $f"; done
echo "loop finished"
shopt -u nullglob
for f in data/*.xlsx; do [[ -e "$f" ]] || continue; echo "processing $f"; done
```
```text
loop finished
```

## while loops

`while` repeats as long as a command succeeds:

```bash
count=3
while (( count > 0 )); do
    echo "countdown $count"
    (( count-- ))
done
```
```text
countdown 3
countdown 2
countdown 1
```

`until` is the opposite: it repeats until the command succeeds. Waiting for a file to appear, with a
limit:

```bash
tries=0
until [[ -f results/done.txt ]] || (( tries >= 60 )); do
    sleep 10
    (( tries++ ))
done
```

## Reading a file line by line

The correct pattern is `while IFS= read -r line`:

```bash
while IFS= read -r line; do
    echo "todo: $line"
done < data/text/todo.txt
```
```text
todo: buy reagents
todo: book the server
todo: email the field team
todo: back up the data
todo: update the report
todo: book the server
todo: renew the licence
todo: back up the data
```

- `IFS=` keeps leading and trailing spaces
- `-r` keeps backslashes
- `< file` after `done` feeds the file to the whole loop

**Do not use `for line in $(cat file)`**: it splits on every space, not on lines.

### Reading columns

Set `IFS` to the delimiter and give `read` one variable per column; the last variable takes whatever is
left:

```bash
tail -n +2 data/sites.tsv | while IFS=$'\t' read -r site region lab lat lon; do
    echo "$site is served by $lab (lat $lat)"
done
```
```text
East is served by Lab-3 (lat 0.45)
North is served by Lab-1 (lat 2.77)
South is served by Lab-2 (lat -0.61)
West is served by Lab-4 (lat 0.67)
```

```bash
n_high=0
while IFS=, read -r id site date type result ct; do
    [[ "$result" == "positive" && -n "$ct" ]] || continue
    if awk -v c="$ct" 'BEGIN { exit !(c < 18) }'; then
        echo "$id ($site, $type) CT $ct"
        (( n_high++ ))
    fi
done < <(tail -n +2 data/samples.csv)
echo "$n_high samples with CT below 18"
```
```text
S0003 (North, stool) CT 16.5
S0006 (North, swab) CT 16.6
S0031 (East, swab) CT 17.0
S0037 (North, urine) CT 17.8
S0052 (East, blood) CT 16.2
S0063 (West, swab) CT 16.3
S0152 (West, swab) CT 16.2
S0154 (West, swab) CT 16.6
S0191 (South, swab) CT 17.0
S0202 (North, swab) CT 16.2
10 samples with CT below 18
```

Note `done < <(command)` (process substitution, lesson 06) rather than `command | while ...`. With a pipe,
the loop runs in a separate subshell, so variables set inside it, like `n_high`, are lost afterwards:

```bash
n=0
tail -n +2 data/sites.tsv | while read -r line; do (( n++ )); done
echo "after the pipe loop: n=$n"
n=0
while read -r line; do (( n++ )); done < <(tail -n +2 data/sites.tsv)
echo "after the process substitution loop: n=$n"
```
```text
after the pipe loop: n=0
after the process substitution loop: n=4
```

For row-by-row calculations on large tables, awk (lesson 10) is far faster than a Bash `while` loop:
the loop above calls `awk` once per row. Use loops to run *commands*, and awk to compute.

## break and continue

`continue` skips to the next item; `break` leaves the loop:

```bash
for f in data/reads/sample_0*.fastq.gz; do
    name=$(basename "$f" .fastq.gz)
    [[ "$name" == "sample_03" ]] && { echo "skipping $name"; continue; }
    [[ "$name" == "sample_06" ]] && { echo "stopping at $name"; break; }
    echo "processing $name"
done
```
```text
processing sample_01
processing sample_02
skipping sample_03
processing sample_04
processing sample_05
stopping at sample_06
```

## Nested loops

```bash
for site in North South; do
    for type in blood swab; do
        n=$(awk -F, -v s="$site" -v t="$type" '$2 == s && $4 == t' data/samples.csv | wc -l)
        echo "$site $type: $n"
    done
done
```
```text
North blood: 28
North swab: 36
South blood: 30
South swab: 26
```

## Dry runs: check before you act

Before a loop that renames, moves or deletes, run it with `echo` in front of the action. Nothing
happens; you see the commands it *would* run:

```bash
for f in data/project/*.R; do
    echo mv "$f" "${f%.R}.r"
done
```
```text
mv data/project/analysis_final.R data/project/analysis_final.r
mv data/project/analysis_final_v2.R data/project/analysis_final_v2.r
```

When the output looks right, remove `echo` and run it again.

## Renaming many files

Replacing spaces with underscores in every file name:

```bash
cd data/project
for f in *\ *; do
    mv -v "$f" "${f// /_}"
done
cd ~/course
```
```text
renamed 'draft report.docx' -> 'draft_report.docx'
```

Adding a date prefix:

```bash
for f in data/project/results*.csv; do
    dir=$(dirname "$f"); base=$(basename "$f")
    mv -v "$f" "$dir/2025-03-14_$base"
done
```
```text
renamed 'data/project/results.csv' -> 'data/project/2025-03-14_results.csv'
renamed 'data/project/results_old.csv' -> 'data/project/2025-03-14_results_old.csv'
```

## Summary

| pattern | use |
|---|---|
| `for f in *.csv; do ...; done` | each file |
| `for i in {1..10}`, `$(seq -w 1 12)` | numbers |
| `for x in "${arr[@]}"` | each array item |
| `while IFS= read -r line; do ...; done < file` | each line |
| `while IFS=, read -r a b c; do ...; done < <(cmd)` | each row, keeping variables |
| `continue`, `break` | skip, stop |
| `shopt -s nullglob` | unmatched wildcards become nothing |
| `echo mv ...` first | dry run |

## Further reading

- [Loops (Software Carpentry)](https://swcarpentry.github.io/shell-novice/05-loop.html)
- [Bash FAQ 1: reading a file line by line](https://mywiki.wooledge.org/BashFAQ/001)
- [Bash manual: looping constructs](https://www.gnu.org/software/bash/manual/html_node/Looping-Constructs.html)

---

[← 15 conditionals](../03_scripting/15_conditionals.md) · [course home](../README.md) · [17 functions and options →](../03_scripting/17_functions_and_options.md)
