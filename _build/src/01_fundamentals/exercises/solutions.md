# Level 1 solutions: fundamentals

The [exercises](exercises.md) with one possible solution each. Other answers can be just as good.

**1.** Current folder; `data/` by size:

```bash run
pwd
ls -lhS data
```

**2.** Count files matching a wildcard:

```bash run
ls data/sequences/*.fasta | wc -l
ls data/weather/*.csv | wc -l
```

**3.** Brace expansion builds the whole structure at once:

```bash run
mkdir -p practice/{docs,raw,results/figures,scripts}
tree practice
```

**4.**

```bash run
cp data/weather/*.csv practice/raw/
mv practice/raw/station_alpha.csv practice/raw/alpha_2025.csv
ls practice/raw
```

**5.**

```bash run
head -n 3 data/samples_2025.csv
tail -n 3 data/samples_2025.csv
tail -n +2 data/samples_2025.csv | wc -l
```

160 samples: the file has 161 lines including the header.

**6.** `ls -S` sorts largest first:

```bash run
ls -lhS data/reads | head -2
```

**7.** `head` keeps lines 1-5, then `tail` keeps the last 4 of those:

```bash run
head -n 5 data/logs/pipeline.log | tail -n 4
```

`sed -n '2,5p' data/logs/pipeline.log` (lesson 09) does the same.

**8.**

```bash run
echo $(( $(zcat data/reads/sample_07.fastq.gz | wc -l) / 4 ))
```

**9.** Removing a file depends on the *folder's* write permission:

```bash run
chmod a-w practice/raw
ls -ld practice/raw
rm practice/raw/station_bravo.csv
chmod u+w practice/raw
ls -ld practice/raw
```

**10.**

```bash run
sha256sum data/reads/*.fastq.gz > reads.sha256
sha256sum -c reads.sha256 | tail -3
```

**11.**

```bash run
ls --help | grep -- "-R"
```

The `--` tells grep that `-R` is the pattern, not an option.

**12.**

```bash run
shopt -s globstar
ls data/project/**/*.csv
```
