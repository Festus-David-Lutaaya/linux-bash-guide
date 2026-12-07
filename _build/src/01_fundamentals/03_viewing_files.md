# 03 · Looking inside files

**You will learn:** how to view files of any size, check how big they are, count lines, compare files,
look inside compressed files, and check that a file has not changed.

## cat: print a whole file

```bash run
cat data/sites.tsv
```

`cat` prints everything, so use it only for short files. `cat -n` numbers the lines; `cat -A` shows
hidden characters (tabs as `^I`, line ends as `$`), which is very useful for diagnosing odd files:

```bash run
cat -A data/sites.tsv | head -3
```

## head and tail: the start and the end

```bash run
head data/samples.csv
```

```bash run
head -n 3 data/samples.csv
tail -n 3 data/samples.csv
```

`head` and `tail` show 10 lines unless told otherwise. `tail -n +2` starts at line 2, a common way to
skip a header row:

```bash run
tail -n +2 data/samples.csv | head -3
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

```bash run
wc data/samples.csv
```

The three numbers are lines, words and bytes. Usually you want only one:

```bash run
wc -l data/samples.csv
wc -l data/weather/*.csv
```

With several files, `wc` also prints a total. The samples file has 241 lines: one header and 240
records.

## file, stat: what is it?

`file` identifies a file's type from its contents, not its name:

```bash run
file data/samples.csv data/reads/sample_01.fastq.gz data/messy/windows_export.csv data/project/run.sh
```

`file` knows the reads are compressed and the script is a Bash script, whatever their names say.

One file hides a problem that `file` may not mention. `cat -A` reveals it:

```bash run
cat -A data/messy/windows_export.csv
cat -A data/sites.tsv | head -2
```

Each line of the export ends `^M$` instead of `$`. That file came from Windows, which ends lines with
two characters (`\r\n`, shown as `^M$`) instead of Linux's one (`\n`). Some Linux tools then
misbehave; lesson 09 fixes it. The `^I` marks in `sites.tsv` are tabs.

`stat` gives full details:

```bash run
stat data/samples.csv
```

## Sizes: du and df

`du` (disk usage) reports how much space files and folders take; `-h` gives readable units, `-s` a
single total:

```bash run
du -sh data
du -sh data/*
```

Finding what fills a disk:

```bash run
du -h data | sort -h | tail -5
```

`df -h` shows free space on each drive:

```bash run
df -h ~ | head -3
```

On shared servers and clusters, check space before writing large outputs: a full disk stops everyone's
work.

## Compressed files

Large data files are usually compressed with gzip (`.gz`). There is no need to decompress them just to
look:

```bash run
zcat data/reads/sample_01.fastq.gz | head -8
```

This is FASTQ, a sequencing format: four lines per read (name, sequence, `+`, quality scores).

| tool | for `.gz` files |
|---|---|
| `zcat` | like `cat` |
| `zless` | like `less` |
| `zgrep` | like `grep` (lesson 07) |
| `gunzip -c` | the same as `zcat` |

Counting reads: lines divided by four.

```bash run
zcat data/reads/sample_01.fastq.gz | wc -l
echo $(( $(zcat data/reads/sample_01.fastq.gz | wc -l) / 4 ))
```

`$(( ))` does arithmetic and `$( )` inserts a command's output; both are covered in lesson 13.

## Comparing files: diff

```bash run
printf "apple\nbanana\ncherry\n" > list1.txt
printf "apple\nblueberry\ncherry\ndate\n" > list2.txt
diff list1.txt list2.txt
```

`2c2` means line 2 changed; `3a4` means a line was added after line 3. Lines starting `<` come from the
first file, `>` from the second. `diff -u` gives the "unified" format used by git:

```bash run
diff -u list1.txt list2.txt
rm list1.txt list2.txt
```

## Checksums: has the file changed?

A **checksum** is a short fingerprint calculated from a file's contents. Any change, even one
character, gives a completely different checksum. Data providers publish checksums so you can check a
download is complete and uncorrupted.

```bash run
md5sum data/samples.csv
sha256sum data/samples.csv
```

```bash run
md5sum data/reads/*.fastq.gz > reads.md5
head -3 reads.md5
md5sum -c reads.md5 | tail -3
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
