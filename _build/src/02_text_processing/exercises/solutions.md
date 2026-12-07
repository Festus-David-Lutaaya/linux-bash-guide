# Level 2 solutions: text processing

[Exercises](exercises.md). One possible solution for each.

**1.** Keep ERROR lines, extract `step <name>`, count:

```bash run
grep "\[ERROR\]" data/logs/pipeline.log | grep -o -E "step [a-z]+" | sort | uniq -c | sort -rn
```

**2.** The path is field 7 when the line is split on spaces:

```bash run
awk '{ print $7 }' data/logs/access.log | sort | uniq -c | sort -rn | head -5
```

**3.** The status is field 9:

```bash run
awk '{ print $9 }' data/logs/access.log | sort | uniq -c | sort -rn
```

**4.** The hour is the second part of field 4 when split on `:`:

```bash run
awk '{ split($4, t, ":"); print t[2] }' data/logs/access.log | sort | uniq -c | sort -rn | head -3
```

**5.**

```bash run
awk '$NF > 2' data/logs/access.log > slow_requests.log
wc -l < slow_requests.log
awk '{ print $7 }' slow_requests.log | sort | uniq -c
```

Almost all slow requests are downloads, which take longer by nature.

**6.**

```bash run
awk -F, 'NR > 1 && $5 != "" { n[$2]++; if ($5 == "positive") p[$2]++ }
         END { for (s in n) printf "%s\t%d\t%.1f%%\n", s, n[s], 100 * p[s] / n[s] }' data/samples.csv \
    | sort -t$'\t' -k3 -rn
```

**7.** `tail -q -n +2` prints each file from line 2 without file name headers:

```bash run
{ head -1 data/samples.csv; tail -q -n +2 data/samples.csv data/samples_2025.csv; } > all_samples.csv
wc -l data/samples.csv data/samples_2025.csv all_samples.csv
```

240 + 160 records plus one header = 401 lines.

**8.**

```bash run
tr '\t' ',' < data/sites.tsv | sed -E 's/Lab-([0-9])/LAB0\1/' > sites.csv
cat sites.csv
```

**9.** The month is characters 6-7 of the date:

```bash run
awk -F, 'NR > 1 { rain[substr($1, 6, 2)] += $4 } END { for (m in rain) printf "%s %7.1f\n", m, rain[m] }' \
    data/weather/station_bravo.csv | sort
```

**10.**

```bash run
awk -F'\t' 'NR > 1 && $5 >= 30 && $6 >= 20' data/variants.tsv > good_variants.tsv
cut -f8 good_variants.tsv | sort | uniq -c | sort -rn
awk -F'\t' '$8 == "stop_gained" || $8 == "frameshift" { print $7 }' good_variants.tsv | sort | uniq -c | sort -rn | head -3
```

**11.**

```bash run
for f in data/sequences/*.fasta; do
    awk -v f="$(basename "$f")" '/^>/ { n++; next } { b += length($0) } END { printf "%-12s %2d sequences %6d bases\n", f, n, b }' "$f"
done
```

**12.** Check before deleting, then delete:

```bash run
find data -type f -size +100k | sort | head -3
find data -name "*.tmp"
find data -name "*.tmp" -delete
find data -name "*.tmp" | wc -l
```

**13.** `diff -r` compares folders; no output means identical:

```bash run
tar -czf weather_backup.tar.gz data/weather
tar -tzf weather_backup.tar.gz
mkdir -p restore && tar -xzf weather_backup.tar.gz -C restore
diff -r data/weather restore/data/weather && echo "identical"
```

**14.**

```bash run
grep -o -E "[A-Za-z0-9._-]+@[A-Za-z0-9.-]+\.[a-z]{2,}" data/messy/emails.txt | cut -d@ -f2 | sort -u
```
