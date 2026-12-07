# Level 2 solutions: text processing

[Exercises](exercises.md). One possible solution for each.

**1.** Keep ERROR lines, extract `step <name>`, count:

```bash
grep "\[ERROR\]" data/logs/pipeline.log | grep -o -E "step [a-z]+" | sort | uniq -c | sort -rn
```
```text
     14 step align
     11 step count
      7 step trim
      6 step qc
```

**2.** The path is field 7 when the line is split on spaces:

```bash
awk '{ print $7 }' data/logs/access.log | sort | uniq -c | sort -rn | head -5
```
```text
    554 /api/samples
    448 /
    379 /static/app.js
    358 /static/style.css
    252 /index.html
```

**3.** The status is field 9:

```bash
awk '{ print $9 }' data/logs/access.log | sort | uniq -c | sort -rn
```
```text
   2325 200
    246 304
    218 404
    142 403
     69 500
```

**4.** The hour is the second part of field 4 when split on `:`:

```bash
awk '{ split($4, t, ":"); print t[2] }' data/logs/access.log | sort | uniq -c | sort -rn | head -3
```
```text
    193 08
    187 09
    183 07
```

**5.**

```bash
awk '$NF > 2' data/logs/access.log > slow_requests.log
wc -l < slow_requests.log
awk '{ print $7 }' slow_requests.log | sort | uniq -c
```
```text
10
      1 /
      1 /about
      8 /data/download
```

Almost all slow requests are downloads, which take longer by nature.

**6.**

```bash
awk -F, 'NR > 1 && $5 != "" { n[$2]++; if ($5 == "positive") p[$2]++ }
         END { for (s in n) printf "%s\t%d\t%.1f%%\n", s, n[s], 100 * p[s] / n[s] }' data/samples.csv \
    | sort -t$'\t' -k3 -rn
```
```text
West	40	30.0%
North	83	28.9%
East	40	25.0%
South	67	17.9%
```

**7.** `tail -q -n +2` prints each file from line 2 without file name headers:

```bash
{ head -1 data/samples.csv; tail -q -n +2 data/samples.csv data/samples_2025.csv; } > all_samples.csv
wc -l data/samples.csv data/samples_2025.csv all_samples.csv
```
```text
  241 data/samples.csv
  161 data/samples_2025.csv
  401 all_samples.csv
  803 total
```

240 + 160 records plus one header = 401 lines.

**8.**

```bash
tr '\t' ',' < data/sites.tsv | sed -E 's/Lab-([0-9])/LAB0\1/' > sites.csv
cat sites.csv
```
```text
site,region,lab,latitude,longitude
East,Eastern,LAB03,0.45,33.20
North,Northern,LAB01,2.77,32.30
South,Southern,LAB02,-0.61,30.65
West,Western,LAB04,0.67,30.27
```

**9.** The month is characters 6-7 of the date:

```bash
awk -F, 'NR > 1 { rain[substr($1, 6, 2)] += $4 } END { for (m in rain) printf "%s %7.1f\n", m, rain[m] }' \
    data/weather/station_bravo.csv | sort
```
```text
01   214.2
02   194.0
03   171.1
04    94.9
05   113.8
06   125.5
07   138.8
08   292.4
09   148.9
10   163.2
11   191.3
12   151.8
```

**10.**

```bash
awk -F'\t' 'NR > 1 && $5 >= 30 && $6 >= 20' data/variants.tsv > good_variants.tsv
cut -f8 good_variants.tsv | sort | uniq -c | sort -rn
awk -F'\t' '$8 == "stop_gained" || $8 == "frameshift" { print $7 }' good_variants.tsv | sort | uniq -c | sort -rn | head -3
```
```text
    103 intron
     84 synonymous
     66 missense
     37 splice_region
     19 stop_gained
     17 frameshift
      7 MLH1
      7 G6PD
      7 APOE
```

**11.**

```bash
for f in data/sequences/*.fasta; do
    awk -v f="$(basename "$f")" '/^>/ { n++; next } { b += length($0) } END { printf "%-12s %2d sequences %6d bases\n", f, n, b }' "$f"
done
```
```text
geneA.fasta   4 sequences   3041 bases
geneB.fasta   3 sequences   2273 bases
geneC.fasta   5 sequences   3945 bases
geneD.fasta   2 sequences   1082 bases
geneE.fasta   6 sequences   3896 bases
geneF.fasta   3 sequences   2596 bases
```

**12.** Check before deleting, then delete:

```bash
find data -type f -size +100k | sort | head -3
find data -name "*.tmp"
find data -name "*.tmp" -delete
find data -name "*.tmp" | wc -l
```
```text
data/logs/access.log
data/reads/sample_01.fastq.gz
data/reads/sample_02.fastq.gz
data/project/tmp_002.tmp
data/project/tmp_001.tmp
0
```

**13.** `diff -r` compares folders; no output means identical:

```bash
tar -czf weather_backup.tar.gz data/weather
tar -tzf weather_backup.tar.gz
mkdir -p restore && tar -xzf weather_backup.tar.gz -C restore
diff -r data/weather restore/data/weather && echo "identical"
```
```text
data/weather/
data/weather/station_echo.csv
data/weather/station_bravo.csv
data/weather/station_charlie.csv
data/weather/station_delta.csv
data/weather/station_alpha.csv
identical
```

**14.**

```bash
grep -o -E "[A-Za-z0-9._-]+@[A-Za-z0-9.-]+\.[a-z]{2,}" data/messy/emails.txt | cut -d@ -f2 | sort -u
```
```text
example.com
example.net
example.org
lab.example.org
```
