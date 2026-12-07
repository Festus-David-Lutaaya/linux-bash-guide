# 12 · Compressing, archiving, downloading and transferring

**You will learn:** how to compress files and bundle folders into archives, download data from the
internet, copy files between computers, and check that nothing was corrupted on the way.

## Compression: gzip

```bash
cp data/variants.tsv .
ls -l variants.tsv
gzip variants.tsv
ls -l variants.tsv.gz
```
```text
-rw-r--r-- 1 learner learner 21088 Dec  7 20:49 variants.tsv
-rw-r--r-- 1 learner learner 7134 Dec  7 20:49 variants.tsv.gz
```

`gzip` replaces the file with a compressed `.gz` version. Text data often shrinks to a quarter of its
size or less.

```bash
gunzip variants.tsv.gz
ls variants.tsv*
```
```text
variants.tsv
```

| command | does |
|---|---|
| `gzip file` | compress, replacing the original |
| `gzip -k file` | compress, keeping the original |
| `gzip -9` / `-1` | best compression / fastest |
| `gunzip file.gz`, `gzip -d` | decompress |
| `zcat`, `zless`, `zgrep` | read without decompressing (lesson 03) |
| `gzip -t file.gz` | test that a file is not corrupted |
| `pigz -p 8 file` | gzip using 8 CPU cores (much faster on big files) |

Most bioinformatics and data tools read `.gz` files directly, so keep large data compressed.

Other compressors: `bzip2` (`.bz2`, smaller, slower), `xz` (`.xz`, smallest, slowest), `zstd`
(`.zst`, very fast with good compression).

## Archives: tar

`gzip` compresses one file. To bundle a whole folder into one file, use `tar` (tape archive),
usually with compression at the same time, giving a `.tar.gz` (or `.tgz`) file.

| letter | means |
|---|---|
| `c` | create |
| `x` | extract |
| `t` | list contents |
| `z` | gzip compression (`j` bzip2, `J` xz) |
| `f` | the archive file name follows (always last) |
| `v` | verbose: list files as they go |

Create:

```bash
tar -czf sequences.tar.gz data/sequences
ls -lh sequences.tar.gz
```
```text
-rw-r--r-- 1 learner learner 6.3K Dec  7 20:49 sequences.tar.gz
```

List without extracting:

```bash
tar -tzf sequences.tar.gz
```
```text
data/sequences/
data/sequences/geneF.fasta
data/sequences/geneD.fasta
data/sequences/geneA.fasta
data/sequences/geneE.fasta
data/sequences/geneB.fasta
data/sequences/geneC.fasta
```

Extract into another folder with `-C`:

```bash
mkdir -p restored
tar -xzf sequences.tar.gz -C restored
tree restored
```
```text
restored
└── data
    └── sequences
        ├── geneA.fasta
        ├── geneB.fasta
        ├── geneC.fasta
        ├── geneD.fasta
        ├── geneE.fasta
        └── geneF.fasta

3 directories, 6 files
```

Extract only one file:

```bash
tar -xzf sequences.tar.gz -C restored data/sequences/geneA.fasta && echo done
```
```text
done
```

**Check the contents (`-t`) before extracting an archive from someone else**; a badly made archive can
scatter files into the current folder.

Excluding files: `tar -czf project.tar.gz --exclude="*.tmp" --exclude=".git" project/`.

## zip

`zip` is common when sharing with Windows users:

```bash
zip -r -q weather.zip data/weather
unzip -l weather.zip
```
```text
Archive:  weather.zip
  Length      Date    Time    Name
---------  ---------- -----   ----
        0  2026-12-07 20:19   data/weather/
     9126  2026-12-07 20:19   data/weather/station_echo.csv
     9156  2026-12-07 20:19   data/weather/station_bravo.csv
     9178  2026-12-07 20:19   data/weather/station_charlie.csv
     9192  2026-12-07 20:19   data/weather/station_delta.csv
     9206  2026-12-07 20:19   data/weather/station_alpha.csv
---------                     -------
    45858                     6 files
```

`unzip file.zip -d folder` extracts into a folder.

## Downloading: wget and curl

These commands need internet access, so they are shown without output.

```bash
wget https://example.org/data/file.csv.gz              # download into the current folder
wget -O mydata.csv.gz https://example.org/file.csv.gz  # choose the file name
wget -c https://example.org/big_file.tar.gz            # continue an interrupted download
wget -i urls.txt                                       # download every URL listed in a file

curl -O https://example.org/data/file.csv.gz           # save with the remote name
curl -L -o file.csv https://example.org/redirect       # follow redirects, choose the name
curl -s https://api.example.org/samples | jq '.[0]'    # read a web API, format the JSON
```

`wget` is built for downloading files; `curl` is more general and is the usual tool for web APIs.
Always download large public datasets on the server where you will analyse them, not to your laptop.

## Copying between computers

### scp

`scp` copies over SSH (lesson 21), using the same `user@host:path` form as SSH logins:

```bash
scp results.csv user@server.example.org:~/project/           # local to remote
scp user@server.example.org:~/project/plot.png .             # remote to local
scp -r data/ user@server.example.org:~/project/              # a whole folder
```

### rsync

`rsync` is better for anything large or repeated: it copies only what has changed, can resume, and
shows progress. It works between folders on one machine too, which we can demonstrate:

```bash
rsync -av data/weather/ backup_weather/
```
```text
sending incremental file list
created directory backup_weather
./
station_alpha.csv
station_bravo.csv
station_charlie.csv
station_delta.csv
station_echo.csv

sent 46,252 bytes  received 151 bytes  92,806.00 bytes/sec
total size is 45,858  speedup is 0.99
```

Run it again: nothing is copied, because nothing changed.

```bash
rsync -av data/weather/ backup_weather/
```
```text
sending incremental file list

sent 172 bytes  received 12 bytes  368.00 bytes/sec
total size is 45,858  speedup is 249.23
```

Change one file and only that file is transferred:

```bash
echo "2026-01-01,25.0,15.0,0.0" >> data/weather/station_echo.csv
rsync -av data/weather/ backup_weather/
```
```text
sending incremental file list
station_echo.csv

sent 9,378 bytes  received 35 bytes  18,826.00 bytes/sec
total size is 45,883  speedup is 4.87
```

| option | does |
|---|---|
| `-a` | archive: recurse, keep permissions and times |
| `-v`, `--progress`, `-h` | report files, show progress, readable sizes |
| `-z` | compress during transfer (useful over slow networks) |
| `-n` (`--dry-run`) | show what *would* happen; nothing is copied |
| `--delete` | delete files in the destination that are gone from the source |
| `--exclude="*.tmp"` | skip files |
| `-P` | `--partial --progress`: keep partial files to resume |

**The trailing slash matters.** `rsync -a data/weather/ dest/` copies the *contents* of weather into
dest; `rsync -a data/weather dest/` creates `dest/weather/`.

Over the network, the remote side uses the same `user@host:path` form:

```bash
rsync -avzP data/ user@cluster.example.org:/scratch/user/project/data/
rsync -avz --dry-run --delete results/ backup_server:~/backups/results/
```

Use `--dry-run` with `--delete` every time first: a mistake can delete the wrong side's files.

## Checking transfers with checksums

After copying data between machines, compare checksums (lesson 03):

```bash
cd data/reads && md5sum *.fastq.gz > ../../reads.md5 && cd ~/course
mkdir -p transferred && cp data/reads/*.fastq.gz transferred/
cd transferred && md5sum -c ../reads.md5 | tail -3 && cd ~/course
```
```text
sample_10.fastq.gz: OK
sample_11.fastq.gz: OK
sample_12.fastq.gz: OK
```

Corrupt one file and the check catches it:

```bash
cd transferred
printf "X" | dd of=sample_12.fastq.gz bs=1 seek=100 conv=notrunc status=none
md5sum -c --quiet ../reads.md5
cd ~/course
```
```text
sample_12.fastq.gz: FAILED
md5sum: WARNING: 1 computed checksum did NOT match
```

`--quiet` prints only failures. Many data providers publish an `md5sum.txt` or `checksums.sha256` file
for exactly this check.

## Summary

| task | command |
|---|---|
| compress, decompress | `gzip -k file`, `gunzip file.gz` |
| archive a folder | `tar -czf out.tar.gz folder/` |
| list, extract | `tar -tzf a.tar.gz`, `tar -xzf a.tar.gz -C dest/` |
| zip | `zip -r out.zip folder/`, `unzip out.zip` |
| download | `wget URL`, `curl -LO URL` |
| copy to/from a server | `scp`, `rsync -avzP src/ user@host:dest/` |
| verify | `md5sum *.gz > list.md5`, `md5sum -c list.md5` |

## Further reading

- [GNU tar manual](https://www.gnu.org/software/tar/manual/)
- [rsync manual](https://download.samba.org/pub/rsync/rsync.1)
- [curl tutorial](https://curl.se/docs/tutorial.html)

---

[← 11 find and xargs](../02_text_processing/11_find_and_xargs.md) · [course home](../README.md) · [13 variables and quoting →](../03_scripting/13_variables_and_quoting.md)
