# 03 · Looking inside files

**You will learn:** how to view files of any size, check how big they are, count lines, compare files,
look inside compressed files, and check that a file has not changed.

## cat: print a whole file

```bash
cat data/sites.tsv
```
```text
site	region	lab	latitude	longitude
East	Eastern	Lab-3	0.45	33.20
North	Northern	Lab-1	2.77	32.30
South	Southern	Lab-2	-0.61	30.65
West	Western	Lab-4	0.67	30.27
```

`cat` prints everything, so use it only for short files. `cat -n` numbers the lines; `cat -A` shows
hidden characters (tabs as `^I`, line ends as `$`), which is very useful for diagnosing odd files:

```bash
cat -A data/sites.tsv | head -3
```
```text
site^Iregion^Ilab^Ilatitude^Ilongitude$
East^IEastern^ILab-3^I0.45^I33.20$
North^INorthern^ILab-1^I2.77^I32.30$
```

## head and tail: the start and the end

```bash
head data/samples.csv
```
```text
sample_id,site,collected,type,result,ct_value
S0001,South,2024-11-26,urine,negative,
S0002,South,2024-07-11,swab,negative,
S0003,North,2024-04-18,stool,positive,16.5
S0004,South,2024-04-09,urine,,
S0005,North,2024-11-23,swab,negative,
S0006,North,2024-02-26,swab,positive,16.6
S0007,East,2024-10-09,stool,negative,
S0008,East,2024-08-14,urine,negative,
S0009,North,2024-08-16,swab,negative,
```

```bash
head -n 3 data/samples.csv
tail -n 3 data/samples.csv
```
```text
sample_id,site,collected,type,result,ct_value
S0001,South,2024-11-26,urine,negative,
S0002,South,2024-07-11,swab,negative,
S0238,South,2024-04-21,blood,negative,
S0239,West,2024-06-05,swab,,
S0240,West,2024-04-08,blood,negative,
```

`head` and `tail` show 10 lines unless told otherwise. `tail -n +2` starts at line 2, a common way to
skip a header row:

```bash
tail -n +2 data/samples.csv | head -3
```
```text
S0001,South,2024-11-26,urine,negative,
S0002,South,2024-07-11,swab,negative,
S0003,North,2024-04-18,stool,positive,16.5
```

### Following a growing file

`tail -f` keeps the file open and prints new lines as they are written. It is the standard way to
watch a log while a program runs (stop with Ctrl + C):

```bash
tail -f data/logs/pipeline.log
```

## less: page through large files

```bash
less data/logs/access.log
```

| key | action |
|---|---|
| Space, b | page down, page up |
| ↑ ↓ | line by line |
| `g`, `G` | start, end of file |
| `/word` then `n`, `N` | search forward, next match, previous match |
| `-S` (typed inside less) | turn off line wrapping, for wide tables |
| `q` | quit |

`less` opens even huge files instantly because it reads only what is on screen. Never open a 10 GB
file in a text editor; use `less`.

## wc: counting

```bash
wc data/samples.csv
```
```text
 241  241 9379 data/samples.csv
```

The three numbers are lines, words and bytes. Usually you want only one:

```bash
wc -l data/samples.csv
wc -l data/weather/*.csv
```
```text
241 data/samples.csv
  366 data/weather/station_alpha.csv
  366 data/weather/station_bravo.csv
  366 data/weather/station_charlie.csv
  366 data/weather/station_delta.csv
  366 data/weather/station_echo.csv
 1830 total
```

With several files, `wc` also prints a total. The samples file has 241 lines: one header and 240
records.

## file, stat: what is it?

`file` identifies a file's type from its contents, not its name:

```bash
file data/samples.csv data/reads/sample_01.fastq.gz data/messy/windows_export.csv data/project/run.sh
```
```text
data/samples.csv:              CSV ASCII text
data/reads/sample_01.fastq.gz: gzip compressed data, was "sample_01.fastq", max compression, original size modulo 2^32 828118
data/messy/windows_export.csv: CSV ASCII text
data/project/run.sh:           Bourne-Again shell script, ASCII text executable
```

`file` knows the reads are compressed and the script is a Bash script, whatever their names say.

One file hides a problem that `file` may not mention. `cat -A` reveals it:

```bash
cat -A data/messy/windows_export.csv
cat -A data/sites.tsv | head -2
```
```text
id,name,score^M$
1,alpha,12^M$
2,bravo,15^M$
3,charlie,9^M$
site^Iregion^Ilab^Ilatitude^Ilongitude$
East^IEastern^ILab-3^I0.45^I33.20$
```

Each line of the export ends `^M$` instead of `$`. That file came from Windows, which ends lines with
two characters (`\r\n`, shown as `^M$`) instead of Linux's one (`\n`). Some Linux tools then
misbehave; lesson 09 fixes it. The `^I` marks in `sites.tsv` are tabs.

`stat` gives full details:

```bash
stat data/samples.csv
```
```text
  File: data/samples.csv
  Size: 9379      	Blocks: 24         IO Block: 4096   regular file
Device: 254,0	Inode: 1294507     Links: 1
Access: (0644/-rw-r--r--)  Uid: (30033/ learner)   Gid: (30033/ learner)
Access: 2026-12-07 20:49:50.052904963 +0300
Modify: 2026-12-07 20:19:41.066383336 +0300
Change: 2026-12-07 20:49:50.047392229 +0300
 Birth: 2026-12-07 20:49:50.041399599 +0300
```

## Sizes: du and df

`du` (disk usage) reports how much space files and folders take; `-h` gives readable units, `-s` a
single total:

```bash
du -sh data
du -sh data/*
```
```text
4.4M	data
324K	data/logs
24K	data/messy
72K	data/project
3.8M	data/reads
12K	data/samples.csv
8.0K	data/samples_2025.csv
36K	data/sequences
4.0K	data/sites.tsv
20K	data/text
24K	data/variants.tsv
64K	data/weather
```

Finding what fills a disk:

```bash
du -h data | sort -h | tail -5
```
```text
64K	data/weather
72K	data/project
324K	data/logs
3.8M	data/reads
4.4M	data
```

`df -h` shows free space on each drive:

```bash
df -h ~ | head -3
```
```text
Filesystem      Size  Used Avail Use% Mounted on
/dev/vda        252G   24G   19G  56% /
```

On shared servers and clusters, check space before writing large outputs: a full disk stops everyone's
work.

## Compressed files

Large data files are usually compressed with gzip (`.gz`). There is no need to decompress them just to
look:

```bash
zcat data/reads/sample_01.fastq.gz | head -8
```
```text
@sample_01.1 read=1
TTTTAGTTAGAAGCTGGCCCACTTCGAAGAACTTCCGCCCCGTTACACAGTAGTAGCACTACGCAAAGGTTTGTAATTCTATAATGTTGCTAAATGGGTTAACGCCTCGTGGACCTTTTCCACCAAGATTCAACCACGGCTGGGGTGACC
+
?DEBEAAEA9C>DDDBC<FI=AHA:?CDCGEAD<C?AF?CD@A;DD@;EA:A>ACBF?I@?B:<=GA@A=:=;>CB>CA:AD:;=:B=?>@;9FBA:9D5AA9?@58E>@=98@;B?D9BA@;8EG;?E:A8?<7;:;7;<==;B;<:9<
@sample_01.2 read=2
CGCCAGTTCCTGCTTCTTTGGGAGGAGCGTCCACAGCTCTTCGAGATTTCACCTAGCAGAGTGTATCCAGGTGAACTGACTGCCGGGCGCGGTATACATCATCCGTGGTGGCAAAAGTAATGCGCACGACAGATCGGAAGAGCACACGTC
+
BJEEEA;A=@H?F=B@BH>FEAC@ECFGG><C?FDEAHC<:FBDCA@<;EAFE?BEEBDB:A<A?;ADB;<D;>=ACDB;??>@>D>:>9?>F><?B@>=C7@9C?D6C=EC<=B;;ACA:B<@G<:=@@B?:=;E<<3:?<76?F8<><
```

This is FASTQ, a sequencing format: four lines per read (name, sequence, `+`, quality scores).

| tool | for `.gz` files |
|---|---|
| `zcat` | like `cat` |
| `zless` | like `less` |
| `zgrep` | like `grep` (lesson 07) |
| `gunzip -c` | the same as `zcat` |

Counting reads: lines divided by four.

```bash
zcat data/reads/sample_01.fastq.gz | wc -l
echo $(( $(zcat data/reads/sample_01.fastq.gz | wc -l) / 4 ))
```
```text
10648
2662
```

`$(( ))` does arithmetic and `$( )` inserts a command's output; both are covered in lesson 13.

## Comparing files: diff

```bash
printf "apple\nbanana\ncherry\n" > list1.txt
printf "apple\nblueberry\ncherry\ndate\n" > list2.txt
diff list1.txt list2.txt
```
```text
2c2
< banana
---
> blueberry
3a4
> date
```

`2c2` means line 2 changed; `3a4` means a line was added after line 3. Lines starting `<` come from the
first file, `>` from the second. `diff -u` gives the "unified" format used by git:

```bash
diff -u list1.txt list2.txt
rm list1.txt list2.txt
```
```text
--- list1.txt	2026-12-07 20:49:50.112904966 +0300
+++ list2.txt	2026-12-07 20:49:50.112904966 +0300
@@ -1,3 +1,4 @@
 apple
-banana
+blueberry
 cherry
+date
```

## Checksums: has the file changed?

A **checksum** is a short fingerprint calculated from a file's contents. Any change, even one
character, gives a completely different checksum. Data providers publish checksums so you can check a
download is complete and uncorrupted.

```bash
md5sum data/samples.csv
sha256sum data/samples.csv
```
```text
b2767db76f2300deb97e0c316d28039b  data/samples.csv
283d15102623add12fb15e21fe88d16c0c04e921342f06fcc57e2e0c99cdb6f2  data/samples.csv
```

```bash
md5sum data/reads/*.fastq.gz > reads.md5
head -3 reads.md5
md5sum -c reads.md5 | tail -3
```
```text
5883ae85a045248e246bcffb3cccaf82  data/reads/sample_01.fastq.gz
b898bdbe06b5da823637b80a9c627df5  data/reads/sample_02.fastq.gz
344ffca3bc7b08f7c3ebb69214a67fe4  data/reads/sample_03.fastq.gz
data/reads/sample_10.fastq.gz: OK
data/reads/sample_11.fastq.gz: OK
data/reads/sample_12.fastq.gz: OK
```

`md5sum -c` re-checks every file against a saved list. Lesson 12 uses this after transferring data.

## Summary

| command | does |
|---|---|
| `cat`, `cat -A` | print a file; show hidden characters |
| `head -n N`, `tail -n N`, `tail -n +2`, `tail -f` | start, end, skip header, follow |
| `less` | page through any size of file |
| `wc -l` | count lines |
| `file`, `stat` | file type, details |
| `du -sh`, `df -h` | space used, space free |
| `zcat`, `zless` | read compressed files |
| `diff`, `diff -u` | compare files |
| `md5sum`, `sha256sum`, `-c` | checksums and checking |

## Further reading

- [less manual](https://man7.org/linux/man-pages/man1/less.1.html)
- [GNU coreutils: md5sum and sha2 utilities](https://www.gnu.org/software/coreutils/manual/html_node/Summarizing-files.html)

---

[← 02 files and directories](../01_fundamentals/02_files_and_directories.md) · [course home](../README.md) · [04 wildcards help and shortcuts →](../01_fundamentals/04_wildcards_help_and_shortcuts.md)
