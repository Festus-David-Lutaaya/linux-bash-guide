# 10 · Processing columns: awk

**You will learn:** awk, a small programming language for tables of text. With it you can filter rows
on conditions, compute new columns, sum and average by group, reformat output and join files, usually
in one line.

## How awk works

awk reads input one line (a *record*) at a time, splits it into *fields*, and runs your program on each
line:

```text
awk 'pattern { action }' file
```

- **pattern**: which lines to act on (leave out for all lines)
- **action**: what to do, inside `{ }` (leave out to print the line)

| name | means |
|---|---|
| `$0` | the whole line |
| `$1`, `$2`, ... | field 1, 2, ... |
| `$NF` | the last field; `$(NF-1)` the one before |
| `NF` | number of fields on this line |
| `NR` | line number (counting all input) |
| `FNR` | line number within the current file |
| `FS`, `OFS` | input and output field separators |
| `FILENAME` | the current file's name |

By default fields are separated by spaces or tabs. `-F,` sets comma; `-F'\t'` sets tab.

## Printing columns

```bash
awk -F, '{ print $1, $4 }' data/samples.csv | head -3
```
```text
sample_id type
S0001 urine
S0002 swab
```

The comma in `print $1, $4` inserts the output separator (a space by default). Set it with `OFS`:

```bash
awk -F, -v OFS='\t' '{ print $4, $1 }' data/samples.csv | head -3
```
```text
type	sample_id
urine	S0001
swab	S0002
```

Unlike `cut`, awk can reorder columns. `$NF` is handy when lines have different numbers of fields:

```bash
awk '{ print $NF }' data/logs/access.log | head -3
```
```text
0.174
0.064
0.026
```

That is the last field of the access log: the response time in seconds.

## Filtering rows with patterns

Any condition can be a pattern:

```bash
awk -F, '$5 == "positive"' data/samples.csv | head -3
```
```text
S0003,North,2024-04-18,stool,positive,16.5
S0006,North,2024-02-26,swab,positive,16.6
S0010,North,2024-10-15,swab,positive,22.0
```

```bash
awk -F, '$6 != "" && $6 < 20' data/samples.csv
```
```text
S0003,North,2024-04-18,stool,positive,16.5
S0006,North,2024-02-26,swab,positive,16.6
S0012,North,2024-05-23,stool,positive,18.6
S0031,East,2024-04-25,swab,positive,17.0
S0037,North,2024-02-15,urine,positive,17.8
S0044,West,2024-10-06,blood,positive,18.5
S0052,East,2024-01-08,blood,positive,16.2
S0063,West,2024-02-28,swab,positive,16.3
S0076,North,2024-08-12,swab,positive,18.9
S0131,West,2024-01-06,swab,positive,18.9
S0132,East,2024-08-31,swab,positive,19.2
S0152,West,2024-09-09,swab,positive,16.2
S0153,North,2024-02-08,urine,positive,19.5
S0154,West,2024-02-23,swab,positive,16.6
S0191,South,2024-01-11,swab,positive,17.0
S0202,North,2024-02-16,swab,positive,16.2
S0208,North,2024-11-02,swab,positive,19.9
```

Comparison operators: `==`, `!=`, `<`, `<=`, `>`, `>=`. Combine with `&&` (and), `||` (or), `!` (not).
`~` tests a regular expression, `!~` its opposite:

```bash
awk -F, '$3 ~ /^2024-0[1-3]/ && $4 == "swab"' data/samples.csv | head -3
```
```text
S0006,North,2024-02-26,swab,positive,16.6
S0040,West,2024-03-07,swab,positive,22.2
S0058,East,2024-03-21,swab,negative,
```

That shows swabs collected in the first three months of 2024.

Skipping the header with `NR > 1`, or printing a range of lines:

```bash
awk -F, 'NR > 1 && $2 == "East"' data/samples.csv | wc -l
awk 'NR >= 3 && NR <= 5' data/samples.csv
```
```text
41
S0002,South,2024-07-11,swab,negative,
S0003,North,2024-04-18,stool,positive,16.5
S0004,South,2024-04-09,urine,,
```

High-quality variants in one gene (`variants.tsv` is tab-separated: chromosome, position, reference,
alternative, quality, depth, gene, effect):

```bash
head -3 data/variants.tsv
```
```text
chrom	pos	ref	alt	qual	depth	gene	effect
chr4	21294535	C	T	37.9	141	HBB	synonymous
chr9	69995116	C	G	83.5	88	TP53	intron
```

```bash
awk -F'\t' '$7 == "TP53" && $5 >= 60 && $6 >= 30' data/variants.tsv | head -5
```
```text
chr9	69995116	C	G	83.5	88	TP53	intron
chr6	106489889	T	G	68.1	45	TP53	synonymous
chr21	210140054	A	T	91.9	71	TP53	splice_region
chr1	181976859	C	G	65.4	144	TP53	missense
chr8	234763015	T	A	81.0	75	TP53	synonymous
```

## Calculations

```bash
awk -F, 'NR > 1 { print $1, $2 - $3 }' data/weather/station_alpha.csv | head -3
```
```text
2025-01-01 8.4
2025-01-02 9.3
2025-01-03 10.5
```

That gives the daily temperature range (maximum minus minimum). Arithmetic: `+ - * / %` and `^` (power),
plus functions such as `sqrt()`, `log()`, `exp()`, `int()`.

### printf for formatted output

`printf` controls number formatting: `%s` text, `%d` integer, `%.2f` two decimals, `%8.2f` width 8.
It does not add a newline, so end with `\n`:

```bash
awk -F, 'NR > 1 { printf "%s  range %.1f C\n", $1, $2 - $3 }' data/weather/station_alpha.csv | head -3
```
```text
2025-01-01  range 8.4 C
2025-01-02  range 9.3 C
2025-01-03  range 10.5 C
```

## BEGIN and END

`BEGIN { }` runs before the first line; `END { }` after the last. Together they build summaries:

```bash
awk -F, 'NR > 1 { total += $4; days++ } END { print "days:", days, "total rain:", total, "mm" }' \
    data/weather/station_alpha.csv
```
```text
days: 365 total rain: 1623.5 mm
```

Variables start at 0 (or an empty string) automatically. Mean, minimum and maximum:

```bash
awk -F, '
NR == 2 { min = $2; max = $2 }
NR > 1  { sum += $2; n++
          if ($2 < min) min = $2
          if ($2 > max) max = $2 }
END     { printf "n=%d mean=%.2f min=%.1f max=%.1f\n", n, sum / n, min, max }
' data/weather/station_alpha.csv
```
```text
n=365 mean=26.06 min=19.9 max=31.5
```

Longer awk programs can be spread over lines like that, or saved in a file and run with
`awk -f program.awk data.csv`.

## Grouping with arrays

awk arrays are indexed by any text, which makes group summaries easy. Count per site:

```bash
awk -F, 'NR > 1 { n[$2]++ } END { for (s in n) print s, n[s] }' data/samples.csv
```
```text
South 70
East 41
North 88
West 41
```

The order of `for (s in ...)` is not guaranteed; pipe to `sort` when order matters.

Positivity rate by sample type:

```bash
awk -F, '
NR > 1 && $5 != "" {
    tested[$4]++
    if ($5 == "positive") pos[$4]++
}
END {
    printf "%-8s %6s %5s %8s\n", "type", "tested", "pos", "percent"
    for (t in tested)
        printf "%-8s %6d %5d %7.1f%%\n", t, tested[t], pos[t], 100 * pos[t] / tested[t]
}' data/samples.csv
```
```text
type     tested   pos  percent
stool        16     4    25.0%
blood        81    15    18.5%
urine        40     5    12.5%
swab         93    34    36.6%
```

`%-8s` left-aligns text in 8 characters; `%%` prints a percent sign.

Mean response time and request count per URL path in the access log:

```bash
awk '{ n[$7]++; t[$7] += $NF } END { for (p in n) printf "%-22s %5d %7.3f\n", p, n[p], t[p] / n[p] }' \
    data/logs/access.log | sort -k3 -n -r | head -5
```
```text
/data/download           196   1.653
/about                   120   0.191
/index.html              252   0.189
/api/samples/S0012       227   0.184
/static/style.css        358   0.182
```

Field 7 is the path because the log line splits on spaces (`$6` is `"GET`, `$7` the path).

## Conditions and changing fields

```bash
awk -F, -v OFS=, 'NR == 1 { print $0, "flag"; next }
{
    if ($6 == "")       flag = "none"
    else if ($6 < 25)   flag = "high_load"
    else                flag = "low_load"
    print $0, flag
}' data/samples.csv | head -6
```
```text
sample_id,site,collected,type,result,ct_value,flag
S0001,South,2024-11-26,urine,negative,,none
S0002,South,2024-07-11,swab,negative,,none
S0003,North,2024-04-18,stool,positive,16.5,high_load
S0004,South,2024-04-09,urine,,,none
S0005,North,2024-11-23,swab,negative,,none
```

(A lower CT value means more of the target was present in the sample, hence "high load".)

`next` skips to the next line. Assigning to a field rebuilds the line with `OFS`:

```bash
awk -F, -v OFS=, '{ $4 = toupper($4); print }' data/samples.csv | head -3
```
```text
sample_id,site,collected,TYPE,result,ct_value
S0001,South,2024-11-26,URINE,negative,
S0002,South,2024-07-11,SWAB,negative,
```

## Useful built-in functions

| function | does |
|---|---|
| `length(s)` | length of a string |
| `substr(s, start, n)` | part of a string |
| `toupper(s)`, `tolower(s)` | change case |
| `split(s, arr, sep)` | split a string into an array; returns the number of parts |
| `sub(/re/, new, s)`, `gsub(/re/, new, s)` | replace first, all matches |
| `index(s, t)` | position of t in s |
| `sprintf(fmt, ...)` | format into a string |

Sequence lengths from a FASTA file, where a sequence spans several lines:

```bash
awk '/^>/ { if (name) print name, len; name = substr($1, 2); len = 0; next }
     { len += length($0) }
     END { print name, len }' data/sequences/geneE.fasta
```
```text
geneE_variant1 500
geneE_variant2 325
geneE_variant3 1065
geneE_variant4 650
geneE_variant5 754
geneE_variant6 602
```

Extracting the month from a date and counting samples per month:

```bash
awk -F, 'NR > 1 { split($3, d, "-"); n[d[2]]++ } END { for (m in n) print m, n[m] }' data/samples.csv | sort | head -4
```
```text
01 26
02 22
03 17
04 23
```

## Working with two files: joins

`NR == FNR` is true only while awk reads the **first** file. This lets you load a lookup table first,
then use it on the second file. The files do not need sorting, unlike `join`:

```bash
awk -F'\t' -v OFS=, '
NR == FNR { region[$1] = $2; next }
FNR == 1  { print $0, "region"; next }
          { print $0, region[$2] }
' data/sites.tsv FS=, data/samples.csv | head -4
```
```text
sample_id,site,collected,type,result,ct_value,region
S0001,South,2024-11-26,urine,negative,,Southern
S0002,South,2024-07-11,swab,negative,,Southern
S0003,North,2024-04-18,stool,positive,16.5,Northern
```

`FS=,` between the file names changes the separator for the second file only.

Keeping only samples whose IDs are in a list:

```bash
printf "S0005\nS0042\nS0100\n" > wanted_ids.txt
awk -F, 'NR == FNR { keep[$1]; next } $1 in keep' wanted_ids.txt data/samples.csv
```
```text
S0005,North,2024-11-23,swab,negative,
S0042,North,2024-05-10,blood,negative,
S0100,East,2024-05-26,swab,negative,
```

## Passing shell variables in: -v

Never paste shell variables inside the awk program's quotes; pass them with `-v`:

```bash
min_depth=100
awk -F'\t' -v d="$min_depth" 'NR > 1 && $6 >= d' data/variants.tsv | wc -l
```
```text
237
```

## Processing many files

```bash
awk -F, 'FNR > 1 { rain[FILENAME] += $4 } END { for (f in rain) printf "%-32s %7.1f mm\n", f, rain[f] }' \
    data/weather/*.csv | sort -k2 -n -r
```
```text
data/weather/station_bravo.csv    1999.9 mm
data/weather/station_echo.csv     1905.2 mm
data/weather/station_alpha.csv    1623.5 mm
data/weather/station_delta.csv    1586.8 mm
data/weather/station_charlie.csv   748.5 mm
```

`FNR > 1` skips the header of *each* file.

## Summary

| task | awk |
|---|---|
| columns | `awk -F, '{ print $2, $1 }'` |
| filter rows | `awk -F, '$5 == "positive" && $6 < 25'` |
| skip header | `NR > 1` (one file), `FNR > 1` (many files) |
| totals, means | `{ s += $3 } END { print s / NR }` |
| per group | `{ n[$2]++ } END { for (k in n) print k, n[k] }` |
| formatted output | `printf "%-10s %.2f\n", $1, $2` |
| lookup join | `NR == FNR { a[$1] = $2; next } { print $0, a[$3] }` |
| shell variables | `awk -v x="$var"` |

## Further reading

- [The GNU awk user's guide](https://www.gnu.org/software/gawk/manual/gawk.html)
- [awk one-liners explained](https://catonmat.net/awk-one-liners-explained-part-one)
- [Bioawk](https://github.com/lh3/bioawk): awk extended for FASTA, FASTQ, BED and SAM files

---

[← 09 sed](../02_text_processing/09_sed.md) · [course home](../README.md) · [11 find and xargs →](../02_text_processing/11_find_and_xargs.md)
