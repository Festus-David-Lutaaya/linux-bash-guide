# 08 · Cutting, sorting and counting

**You will learn:** the small tools that turn the shell into a data-analysis environment: selecting
columns, sorting, removing duplicates, counting, translating characters, and joining files side by
side or by a shared key.

The examples use `data/samples.csv`:

```bash
head -4 data/samples.csv
```
```text
sample_id,site,collected,type,result,ct_value
S0001,South,2024-11-26,urine,negative,
S0002,South,2024-07-11,swab,negative,
S0003,North,2024-04-18,stool,positive,16.5
```

## cut: select columns

`-d` sets the delimiter (the character between columns) and `-f` chooses fields:

```bash
cut -d, -f1,2 data/samples.csv | head -4
cut -d, -f2-4 data/samples.csv | head -3
```
```text
sample_id,site
S0001,South
S0002,South
S0003,North
site,collected,type
South,2024-11-26,urine
South,2024-07-11,swab
```

Tab is the default delimiter, so TSV files need no `-d`:

```bash
cut -f1,3 data/sites.tsv
```
```text
site	lab
East	Lab-3
North	Lab-1
South	Lab-2
West	Lab-4
```

`cut -c` selects characters by position:

```bash
cut -c1-5 data/samples.csv | head -3
```
```text
sampl
S0001
S0002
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

```bash
printf "10\n9\n100\n2\n" | sort
printf "10\n9\n100\n2\n" | sort -n
```
```text
10
100
2
9
2
9
10
100
```

Sorting CSV data by a column. `tail -n +2` removes the header first:

```bash
tail -n +2 data/samples.csv | sort -t, -k6,6 -n -r | head -5
```
```text
S0222,West,2024-09-04,swab,positive,33.8
S0074,South,2024-08-31,swab,positive,33.3
S0068,North,2024-10-08,blood,positive,33.0
S0021,South,2024-04-27,swab,positive,32.8
S0156,East,2024-10-28,urine,positive,32.6
```

That shows the samples with the highest CT values (empty values sort as zero, so they fall to the end).

Sorting by two keys: by site, then by date within each site:

```bash
tail -n +2 data/samples.csv | sort -t, -k2,2 -k3,3 | head -5
```
```text
S0084,East,2024-01-05,swab,negative,
S0052,East,2024-01-08,blood,positive,16.2
S0055,East,2024-02-02,urine,negative,
S0229,East,2024-02-07,urine,negative,
S0120,East,2024-02-09,blood,negative,
```

Natural sorting of names with numbers:

```bash
printf "sample_10\nsample_2\nsample_1\n" | sort
printf "sample_10\nsample_2\nsample_1\n" | sort -V
```
```text
sample_1
sample_10
sample_2
sample_1
sample_2
sample_10
```

### Keeping the header

A common trick: print the header, then sort the rest:

```bash
(head -1 data/samples.csv; tail -n +2 data/samples.csv | sort -t, -k3,3) | head -4
```
```text
sample_id,site,collected,type,result,ct_value
S0097,South,2024-01-01,blood,,
S0220,North,2024-01-01,urine,negative,
S0176,North,2024-01-03,blood,negative,
```

The brackets run the commands together, so their outputs flow as one into the pipe.

## uniq: duplicates and counting

`uniq` removes *adjacent* duplicate lines, so **always sort first**.

```bash
cat data/text/todo.txt
```
```text
buy reagents
book the server
email the field team
back up the data
update the report
book the server
renew the licence
back up the data
```

```bash
sort data/text/todo.txt | uniq
```
```text
back up the data
book the server
buy reagents
email the field team
renew the licence
update the report
```

| option | shows |
|---|---|
| `-c` | each line with its count |
| `-d` | only lines that are duplicated |
| `-u` | only lines that appear once |

```bash
sort data/text/todo.txt | uniq -d
```
```text
back up the data
book the server
```

### The frequency table pattern

`sort | uniq -c | sort -rn` is one of the most useful pipelines in the shell:

```bash
cut -d, -f4 data/samples.csv | tail -n +2 | sort | uniq -c | sort -rn
```
```text
     97 swab
     84 blood
     42 urine
     17 stool
```

Counts of two columns together: site and result.

```bash
tail -n +2 data/samples.csv | cut -d, -f2,5 | sort | uniq -c
```
```text
      1 East,
     30 East,negative
     10 East,positive
      5 North,
     59 North,negative
     24 North,positive
      3 South,
     55 South,negative
     12 South,positive
      1 West,
     28 West,negative
     12 West,positive
```

Lines with nothing after the comma are samples without a result.

## wc, nl, head, tail recap

```bash
nl data/text/todo.txt | head -3
```
```text
     1	buy reagents
     2	book the server
     3	email the field team
```

`nl` numbers lines (like `cat -n`).

## tr: translate or delete characters

`tr` works on single characters, reading standard input only:

```bash
echo "Blood Sample" | tr 'a-z' 'A-Z'
echo "sample_01,sample_02" | tr ',' '\n'
echo "too   many    spaces" | tr -s ' '
echo "id: 4-2-1" | tr -d '-'
```
```text
BLOOD SAMPLE
sample_01
sample_02
too many spaces
id: 421
```

| use | command |
|---|---|
| change case | `tr 'a-z' 'A-Z'` or `tr '[:lower:]' '[:upper:]'` |
| replace one character with another | `tr ',' '\t'` |
| squeeze repeats | `tr -s ' '` |
| delete characters | `tr -d '\r'` (removes Windows line endings) |
| keep only some characters | `tr -cd 'ACGT'` (delete everything except ACGT) |

Converting a CSV file to tab-separated:

```bash
tr ',' '\t' < data/samples.csv | head -3
```
```text
sample_id	site	collected	type	result	ct_value
S0001	South	2024-11-26	urine	negative	
S0002	South	2024-07-11	swab	negative	
```

Base composition of a DNA sequence, a typical small bioinformatics task. `grep -v ">"` drops the name
lines, `tr -d '\n'` joins the sequence lines, `fold -w1` puts one letter per line:

```bash
grep -v ">" data/sequences/geneA.fasta | tr -d '\n' | fold -w1 | sort | uniq -c
```
```text
    879 A
    590 C
    647 G
    925 T
```

Word frequencies in a text: one word per line, lower case, count:

```bash
tr -cs 'A-Za-z' '\n' < data/text/report.txt | tr 'A-Z' 'a-z' | sort | uniq -c | sort -rn | head -5
```
```text
     89 quality
     88 season
     80 survey
     77 script
     76 error
```

`tr -cs 'A-Za-z' '\n'` turns every run of non-letters into a single newline.

## paste: combine side by side

```bash
paste <(cut -d, -f1 data/samples.csv | head -3) <(cut -d, -f4 data/samples.csv | head -3)
```
```text
sample_id	type
S0001	urine
S0002	swab
```

`paste -d,` uses a comma between columns. `paste -s` joins all lines of a file into one line:

```bash
ls data/sequences | paste -sd, -
```
```text
geneA.fasta,geneB.fasta,geneC.fasta,geneD.fasta,geneE.fasta,geneF.fasta
```

The `-` means "read standard input".

## join: combine by a shared key

`join` merges two files on a common column, like a database join or a spreadsheet lookup. **Both files
must be sorted on the key.**

Adding each sample's region from `sites.tsv`, joined on site name:

```bash
tail -n +2 data/sites.tsv | sort -k1,1 > sites_sorted.tsv
tail -n +2 data/samples.csv | tr ',' '\t' | sort -t$'\t' -k2,2 > samples_by_site.tsv
join -t$'\t' -1 2 -2 1 samples_by_site.tsv sites_sorted.tsv | head -4
```
```text
East	S0007	2024-10-09	stool	negative		Eastern	Lab-3	0.45	33.20
East	S0008	2024-08-14	urine	negative		Eastern	Lab-3	0.45	33.20
East	S0014	2024-11-15	swab	negative		Eastern	Lab-3	0.45	33.20
East	S0018	2024-05-12	swab	negative		Eastern	Lab-3	0.45	33.20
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

```bash
cut -d, -f4 data/samples.csv | tail -n +2 | sort -u > types_2024.txt
printf "blood\nsaliva\nswab\n" > types_wanted.txt
comm types_2024.txt types_wanted.txt
```
```text
		blood
	saliva
stool
		swab
urine
```

Column 1: only in the first file. Column 2: only in the second. Column 3: in both. Hide columns with
`-1`, `-2`, `-3`; for example, `comm -12` prints only lines in both.

```bash
comm -13 types_2024.txt types_wanted.txt
```
```text
saliva
```

## column: tidy display

```bash
head -5 data/samples.csv | column -t -s,
```
```text
sample_id  site   collected   type   result    ct_value
S0001      South  2024-11-26  urine  negative  
S0002      South  2024-07-11  swab   negative  
S0003      North  2024-04-18  stool  positive  16.5
S0004      South  2024-04-09  urine            
```

`column -t` lines up columns for reading. It is for viewing, not for files other programs will read.

## datamash: statistics in the shell

`datamash` (install with `sudo apt install datamash`) computes group statistics directly:

```bash
tail -n +2 data/weather/station_alpha.csv | datamash -t, -R 2 count 2 mean 2 min 2 max 2 sum 4
```
```text
365.00,26.06,19.90,31.50,1623.50
```

Mean CT value by sample type, for positive samples:

```bash
grep positive data/samples.csv | sort -t, -k4,4 | datamash -t, -R 2 -g 4 count 6 mean 6 | column -t -s,
```
```text
blood  15.00  25.91
stool  4.00   19.98
swab   34.00  23.49
urine  5.00   25.48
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

---

[← 07 grep and regex](../02_text_processing/07_grep_and_regex.md) · [course home](../README.md) · [09 sed →](../02_text_processing/09_sed.md)
