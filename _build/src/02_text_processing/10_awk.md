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

```bash run
awk -F, '{ print $1, $4 }' data/samples.csv | head -3
```

The comma in `print $1, $4` inserts the output separator (a space by default). Set it with `OFS`:

```bash run
awk -F, -v OFS='\t' '{ print $4, $1 }' data/samples.csv | head -3
```

Unlike `cut`, awk can reorder columns. `$NF` is handy when lines have different numbers of fields:

```bash run
awk '{ print $NF }' data/logs/access.log | head -3
```

That is the last field of the access log: the response time in seconds.

## Filtering rows with patterns

Any condition can be a pattern:

```bash run
awk -F, '$5 == "positive"' data/samples.csv | head -3
```

```bash run
awk -F, '$6 != "" && $6 < 20' data/samples.csv
```

Comparison operators: `==`, `!=`, `<`, `<=`, `>`, `>=`. Combine with `&&` (and), `||` (or), `!` (not).
`~` tests a regular expression, `!~` its opposite:

```bash run
awk -F, '$3 ~ /^2024-0[1-3]/ && $4 == "swab"' data/samples.csv | head -3
```

That shows swabs collected in the first three months of 2024.

Skipping the header with `NR > 1`, or printing a range of lines:

```bash run
awk -F, 'NR > 1 && $2 == "East"' data/samples.csv | wc -l
awk 'NR >= 3 && NR <= 5' data/samples.csv
```

High-quality variants in one gene (`variants.tsv` is tab-separated: chromosome, position, reference,
alternative, quality, depth, gene, effect):

```bash run
head -3 data/variants.tsv
```

```bash run
awk -F'\t' '$7 == "TP53" && $5 >= 60 && $6 >= 30' data/variants.tsv | head -5
```

## Calculations

```bash run
awk -F, 'NR > 1 { print $1, $2 - $3 }' data/weather/station_alpha.csv | head -3
```

That gives the daily temperature range (maximum minus minimum). Arithmetic: `+ - * / %` and `^` (power),
plus functions such as `sqrt()`, `log()`, `exp()`, `int()`.

### printf for formatted output

`printf` controls number formatting: `%s` text, `%d` integer, `%.2f` two decimals, `%8.2f` width 8.
It does not add a newline, so end with `\n`:

```bash run
awk -F, 'NR > 1 { printf "%s  range %.1f C\n", $1, $2 - $3 }' data/weather/station_alpha.csv | head -3
```

## BEGIN and END

`BEGIN { }` runs before the first line; `END { }` after the last. Together they build summaries:

```bash run
awk -F, 'NR > 1 { total += $4; days++ } END { print "days:", days, "total rain:", total, "mm" }' \
    data/weather/station_alpha.csv
```

Variables start at 0 (or an empty string) automatically. Mean, minimum and maximum:

```bash run
awk -F, '
NR == 2 { min = $2; max = $2 }
NR > 1  { sum += $2; n++
          if ($2 < min) min = $2
          if ($2 > max) max = $2 }
END     { printf "n=%d mean=%.2f min=%.1f max=%.1f\n", n, sum / n, min, max }
' data/weather/station_alpha.csv
```

Longer awk programs can be spread over lines like that, or saved in a file and run with
`awk -f program.awk data.csv`.

## Grouping with arrays

awk arrays are indexed by any text, which makes group summaries easy. Count per site:

```bash run
awk -F, 'NR > 1 { n[$2]++ } END { for (s in n) print s, n[s] }' data/samples.csv
```

The order of `for (s in ...)` is not guaranteed; pipe to `sort` when order matters.

Positivity rate by sample type:

```bash run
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

`%-8s` left-aligns text in 8 characters; `%%` prints a percent sign.

Mean response time and request count per URL path in the access log:

```bash run
awk '{ n[$7]++; t[$7] += $NF } END { for (p in n) printf "%-22s %5d %7.3f\n", p, n[p], t[p] / n[p] }' \
    data/logs/access.log | sort -k3 -n -r | head -5
```

Field 7 is the path because the log line splits on spaces (`$6` is `"GET`, `$7` the path).

## Conditions and changing fields

```bash run
awk -F, -v OFS=, 'NR == 1 { print $0, "flag"; next }
{
    if ($6 == "")       flag = "none"
    else if ($6 < 25)   flag = "high_load"
    else                flag = "low_load"
    print $0, flag
}' data/samples.csv | head -6
```

(A lower CT value means more of the target was present in the sample, hence "high load".)

`next` skips to the next line. Assigning to a field rebuilds the line with `OFS`:

```bash run
awk -F, -v OFS=, '{ $4 = toupper($4); print }' data/samples.csv | head -3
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

```bash run
awk '/^>/ { if (name) print name, len; name = substr($1, 2); len = 0; next }
     { len += length($0) }
     END { print name, len }' data/sequences/geneE.fasta
```

Extracting the month from a date and counting samples per month:

```bash run
awk -F, 'NR > 1 { split($3, d, "-"); n[d[2]]++ } END { for (m in n) print m, n[m] }' data/samples.csv | sort | head -4
```

## Working with two files: joins

`NR == FNR` is true only while awk reads the **first** file. This lets you load a lookup table first,
then use it on the second file. The files do not need sorting, unlike `join`:

```bash run
awk -F'\t' -v OFS=, '
NR == FNR { region[$1] = $2; next }
FNR == 1  { print $0, "region"; next }
          { print $0, region[$2] }
' data/sites.tsv FS=, data/samples.csv | head -4
```

`FS=,` between the file names changes the separator for the second file only.

Keeping only samples whose IDs are in a list:

```bash run
printf "S0005\nS0042\nS0100\n" > wanted_ids.txt
awk -F, 'NR == FNR { keep[$1]; next } $1 in keep' wanted_ids.txt data/samples.csv
```

## Passing shell variables in: -v

Never paste shell variables inside the awk program's quotes; pass them with `-v`:

```bash run
min_depth=100
awk -F'\t' -v d="$min_depth" 'NR > 1 && $6 >= d' data/variants.tsv | wc -l
```

## Processing many files

```bash run
awk -F, 'FNR > 1 { rain[FILENAME] += $4 } END { for (f in rain) printf "%-32s %7.1f mm\n", f, rain[f] }' \
    data/weather/*.csv | sort -k2 -n -r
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
