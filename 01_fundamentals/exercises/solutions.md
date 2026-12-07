# Level 1 solutions: fundamentals

The [exercises](exercises.md) with one possible solution each. Other answers can be just as good.

**1.** Current folder; `data/` by size:

```bash
pwd
ls -lhS data
```
```text
/home/learner/course
total 76K
-rw-r--r-- 1 learner learner  21K Dec  7 20:19 variants.tsv
-rw-r--r-- 1 learner learner 9.2K Dec  7 20:19 samples.csv
-rw-r--r-- 1 learner learner 6.1K Dec  7 20:19 samples_2025.csv
drwxr-xr-x 2 learner learner 4.0K Dec  7 20:19 logs
drwxr-xr-x 2 learner learner 4.0K Dec  7 20:19 messy
drwxr-xr-x 4 learner learner 4.0K Dec  7 20:19 project
drwxr-xr-x 2 learner learner 4.0K Dec  7 20:19 reads
drwxr-xr-x 2 learner learner 4.0K Dec  7 20:19 sequences
drwxr-xr-x 2 learner learner 4.0K Dec  7 20:19 text
drwxr-xr-x 2 learner learner 4.0K Dec  7 20:19 weather
-rw-r--r-- 1 learner learner  160 Dec  7 20:19 sites.tsv
```

**2.** Count files matching a wildcard:

```bash
ls data/sequences/*.fasta | wc -l
ls data/weather/*.csv | wc -l
```
```text
6
5
```

**3.** Brace expansion builds the whole structure at once:

```bash
mkdir -p practice/{docs,raw,results/figures,scripts}
tree practice
```
```text
practice
├── docs
├── raw
├── results
│   └── figures
└── scripts

6 directories, 0 files
```

**4.**

```bash
cp data/weather/*.csv practice/raw/
mv practice/raw/station_alpha.csv practice/raw/alpha_2025.csv
ls practice/raw
```
```text
alpha_2025.csv
station_bravo.csv
station_charlie.csv
station_delta.csv
station_echo.csv
```

**5.**

```bash
head -n 3 data/samples_2025.csv
tail -n 3 data/samples_2025.csv
tail -n +2 data/samples_2025.csv | wc -l
```
```text
sample_id,site,collected,type,result,ct_value
S0241,South,2025-03-05,swab,negative,
S0242,South,2025-01-27,swab,negative,
S0398,South,2025-12-29,swab,positive,31.3
S0399,North,2025-04-02,urine,negative,
S0400,East,2025-06-02,swab,negative,
160
```

160 samples: the file has 161 lines including the header.

**6.** `ls -S` sorts largest first:

```bash
ls -lhS data/reads | head -2
```
```text
total 3.8M
-rw-r--r-- 1 learner learner 428K Dec  7 20:19 sample_02.fastq.gz
```

**7.** `head` keeps lines 1-5, then `tail` keeps the last 4 of those:

```bash
head -n 5 data/logs/pipeline.log | tail -n 4
```
```text
2025-03-14 08:01:05 [INFO] wrote output for sample_12
2025-03-14 08:01:49 [INFO] finished step count
2025-03-14 08:02:55 [INFO] loaded config
2025-03-14 08:03:39 [INFO] loaded config
```

`sed -n '2,5p' data/logs/pipeline.log` (lesson 09) does the same.

**8.**

```bash
echo $(( $(zcat data/reads/sample_07.fastq.gz | wc -l) / 4 ))
```
```text
1855
```

**9.** Removing a file depends on the *folder's* write permission:

```bash
chmod a-w practice/raw
ls -ld practice/raw
rm practice/raw/station_bravo.csv
chmod u+w practice/raw
ls -ld practice/raw
```
```text
dr-xr-xr-x 2 learner learner 4096 Dec  7 20:49 practice/raw
rm: cannot remove 'practice/raw/station_bravo.csv': Permission denied
drwxr-xr-x 2 learner learner 4096 Dec  7 20:49 practice/raw
```

**10.**

```bash
sha256sum data/reads/*.fastq.gz > reads.sha256
sha256sum -c reads.sha256 | tail -3
```
```text
data/reads/sample_10.fastq.gz: OK
data/reads/sample_11.fastq.gz: OK
data/reads/sample_12.fastq.gz: OK
```

**11.**

```bash
ls --help | grep -- "-R"
```
```text
  -R, --recursive            list subdirectories recursively
```

The `--` tells grep that `-R` is the pattern, not an option.

**12.**

```bash
shopt -s globstar
ls data/project/**/*.csv
```
```text
data/project/data/raw_1.csv
data/project/data/raw_2.csv
data/project/results.csv
data/project/results_old.csv
```
