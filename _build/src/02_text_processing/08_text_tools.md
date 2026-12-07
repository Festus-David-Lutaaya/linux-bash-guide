# 08 · Cutting, sorting and counting

**You will learn:** the small tools that turn the shell into a data-analysis environment: selecting
columns, sorting, removing duplicates, counting, translating characters, and joining files side by
side or by a shared key.

The examples use `data/samples.csv`:

```bash run
head -4 data/samples.csv
```

## cut: select columns

`-d` sets the delimiter (the character between columns) and `-f` chooses fields:

```bash run
cut -d, -f1,2 data/samples.csv | head -4
cut -d, -f2-4 data/samples.csv | head -3
```

Tab is the default delimiter, so TSV files need no `-d`:

```bash run
cut -f1,3 data/sites.tsv
```

`cut -c` selects characters by position:

```bash run
cut -c1-5 data/samples.csv | head -3
```

**Limit:** `cut` cannot handle quoted fields that contain the delimiter, such as `"Smith, J"`. For those,
use awk carefully, `csvkit`, or Python or R. It also cannot reorder columns (`-f3,1` still prints 1 then
3); awk can.

## sort

| option | does |
|---|---|
| `-n` | numeric order (otherwise 10 sorts before 9) |
| `-r` | reverse |
| `-t ,` | field separator |
| `-k 3` / `-k 3,3` | sort by field 3 (from field 3 to the end / field 3 only) |
| `-u` | keep unique lines only |
| `-h` | human sizes: 2K < 1M < 1G |
| `-V` | version order: `sample_2` before `sample_10` |
| `-s` | stable: keep the original order of ties |
| `-f` | ignore case |

```bash run
printf "10\n9\n100\n2\n" | sort
printf "10\n9\n100\n2\n" | sort -n
```

Sorting CSV data by a column. `tail -n +2` removes the header first:

```bash run
tail -n +2 data/samples.csv | sort -t, -k6,6 -n -r | head -5
```

That shows the samples with the highest CT values (empty values sort as zero, so they fall to the end).

Sorting by two keys: by site, then by date within each site:

```bash run
tail -n +2 data/samples.csv | sort -t, -k2,2 -k3,3 | head -5
```

Natural sorting of names with numbers:

```bash run
printf "sample_10\nsample_2\nsample_1\n" | sort
printf "sample_10\nsample_2\nsample_1\n" | sort -V
```

### Keeping the header

A common trick: print the header, then sort the rest:

```bash run
(head -1 data/samples.csv; tail -n +2 data/samples.csv | sort -t, -k3,3) | head -4
```

The brackets run the commands together, so their outputs flow as one into the pipe.

## uniq: duplicates and counting

`uniq` removes *adjacent* duplicate lines, so **always sort first**.

```bash run
cat data/text/todo.txt
```

```bash run
sort data/text/todo.txt | uniq
```

| option | shows |
|---|---|
| `-c` | each line with its count |
| `-d` | only lines that are duplicated |
| `-u` | only lines that appear once |

```bash run
sort data/text/todo.txt | uniq -d
```

### The frequency table pattern

`sort | uniq -c | sort -rn` is one of the most useful pipelines in the shell:

```bash run
cut -d, -f4 data/samples.csv | tail -n +2 | sort | uniq -c | sort -rn
```

Counts of two columns together: site and result.

```bash run
tail -n +2 data/samples.csv | cut -d, -f2,5 | sort | uniq -c
```

Lines with nothing after the comma are samples without a result.

## wc, nl, head, tail recap

```bash run
nl data/text/todo.txt | head -3
```

`nl` numbers lines (like `cat -n`).

## tr: translate or delete characters

`tr` works on single characters, reading standard input only:

```bash run
echo "Blood Sample" | tr 'a-z' 'A-Z'
echo "sample_01,sample_02" | tr ',' '\n'
echo "too   many    spaces" | tr -s ' '
echo "id: 4-2-1" | tr -d '-'
```

| use | command |
|---|---|
| change case | `tr 'a-z' 'A-Z'` or `tr '[:lower:]' '[:upper:]'` |
| replace one character with another | `tr ',' '\t'` |
| squeeze repeats | `tr -s ' '` |
| delete characters | `tr -d '\r'` (removes Windows line endings) |
| keep only some characters | `tr -cd 'ACGT'` (delete everything except ACGT) |

Converting a CSV file to tab-separated:

```bash run
tr ',' '\t' < data/samples.csv | head -3
```

Base composition of a DNA sequence, a typical small bioinformatics task. `grep -v ">"` drops the name
lines, `tr -d '\n'` joins the sequence lines, `fold -w1` puts one letter per line:

```bash run
grep -v ">" data/sequences/geneA.fasta | tr -d '\n' | fold -w1 | sort | uniq -c
```

Word frequencies in a text: one word per line, lower case, count:

```bash run
tr -cs 'A-Za-z' '\n' < data/text/report.txt | tr 'A-Z' 'a-z' | sort | uniq -c | sort -rn | head -5
```

`tr -cs 'A-Za-z' '\n'` turns every run of non-letters into a single newline.

## paste: combine side by side

```bash run
paste <(cut -d, -f1 data/samples.csv | head -3) <(cut -d, -f4 data/samples.csv | head -3)
```

`paste -d,` uses a comma between columns. `paste -s` joins all lines of a file into one line:

```bash run
ls data/sequences | paste -sd, -
```

The `-` means "read standard input".

## join: combine by a shared key

`join` merges two files on a common column, like a database join or a spreadsheet lookup. **Both files
must be sorted on the key.**

Adding each sample's region from `sites.tsv`, joined on site name:

```bash run
tail -n +2 data/sites.tsv | sort -k1,1 > sites_sorted.tsv
tail -n +2 data/samples.csv | tr ',' '\t' | sort -t$'\t' -k2,2 > samples_by_site.tsv
join -t$'\t' -1 2 -2 1 samples_by_site.tsv sites_sorted.tsv | head -4
```

| option | means |
|---|---|
| `-t` | delimiter (`$'\t'` is how Bash writes a tab character) |
| `-1 2` | key is field 2 of the first file |
| `-2 1` | key is field 1 of the second file |
| `-a 1` | also print unmatched lines from file 1 (a left join) |

The joined key is printed first. For anything more complex, awk (lesson 10) or Python and R are
easier.

## comm: compare two sorted lists

```bash run
cut -d, -f4 data/samples.csv | tail -n +2 | sort -u > types_2024.txt
printf "blood\nsaliva\nswab\n" > types_wanted.txt
comm types_2024.txt types_wanted.txt
```

Column 1: only in the first file. Column 2: only in the second. Column 3: in both. Hide columns with
`-1`, `-2`, `-3`; for example, `comm -12` prints only lines in both.

```bash run
comm -13 types_2024.txt types_wanted.txt
```

## column: tidy display

```bash run
head -5 data/samples.csv | column -t -s,
```

`column -t` lines up columns for reading. It is for viewing, not for files other programs will read.

## datamash: statistics in the shell

`datamash` (install with `sudo apt install datamash`) computes group statistics directly:

```bash run
tail -n +2 data/weather/station_alpha.csv | datamash -t, -R 2 count 2 mean 2 min 2 max 2 sum 4
```

Mean CT value by sample type, for positive samples:

```bash run
grep positive data/samples.csv | sort -t, -k4,4 | datamash -t, -R 2 -g 4 count 6 mean 6 | column -t -s,
```

`-g 4` groups by column 4; the input must be sorted by the group column.

## Summary

| tool | does |
|---|---|
| `cut -d, -f2,4` | select columns |
| `sort -t, -k3,3n -r -u -V` | sort |
| `uniq -c`, `-d`, `-u` | count, duplicates, singles (after sort) |
| `sort \| uniq -c \| sort -rn` | frequency table |
| `tr`, `tr -d`, `tr -s` | translate, delete, squeeze characters |
| `paste`, `paste -sd,` | side by side; join lines |
| `join -t, -1 k -2 k` | merge on a key |
| `comm` | compare sorted lists |
| `column -t` | align columns for display |
| `datamash` | group statistics |

## Further reading

- [GNU coreutils manual](https://www.gnu.org/software/coreutils/manual/coreutils.html)
- [GNU datamash](https://www.gnu.org/software/datamash/)
- [csvkit](https://csvkit.readthedocs.io/): command-line tools that understand quoted CSV
