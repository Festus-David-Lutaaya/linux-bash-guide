# 29 · Performance and reproducibility

**You will learn:** how to find where time goes, the habits that make shell work much faster, how to
handle large files, and how to make an analysis that you and others can rerun and trust months later.

## Measure first

Do not guess what is slow. Time each step:

```bash run
time (zcat data/reads/*.fastq.gz > /dev/null)
time (zcat data/reads/*.fastq.gz | awk 'NR % 4 == 2 { n++ } END { print n }')
```

For a fair comparison, run each version several times (the first run is often slower, while files are
read into memory), or use [hyperfine](https://github.com/sharkdp/hyperfine), which does this for you:
`hyperfine 'command one' 'command two'`.

`/usr/bin/time -v` adds peak memory (lesson 19). Inside a script, time each step with `$SECONDS`:

```bash run
start=$SECONDS
sleep 1
echo "step took $(( SECONDS - start )) s"
```

## The biggest wins

### 1. One awk instead of a Bash loop over lines

Bash loops are slow for processing data line by line, especially when they start a program on every
line. The same calculation, three ways:

```bash run
f=data/variants.tsv
time (n=0; while IFS=$'\t' read -r chrom pos ref alt qual depth gene effect; do
    if [[ $(echo "$qual > 50" | bc) -eq 1 ]]; then n=$(( n + 1 )); fi
done < <(tail -n +2 "$f"); echo "$n")
```

```bash run
time (n=0; while IFS=$'\t' read -r chrom pos ref alt qual depth gene effect; do
    if (( ${qual%.*} >= 50 )) && [[ "$qual" != "50.0" ]]; then n=$(( n + 1 )); fi
done < <(tail -n +2 data/variants.tsv); echo "$n")
```

```bash run
time (awk -F'\t' 'NR > 1 && $5 > 50 { n++ } END { print n }' data/variants.tsv)
```

The first version starts `bc` 500 times; the second does integer comparisons with a workaround for the
decimals; awk does the whole job in one process, correctly, and is far faster. With millions of lines
the difference is minutes against hours. **Use Bash to run programs; use awk (or Python, R) to process
data.**

### 2. LC_ALL=C for sort and grep

Text tools follow the locale's rules for letters and accents, which is slow. When you only need byte
order (IDs, numbers, ASCII text), setting `LC_ALL=C` is much faster:

```bash run
zcat data/reads/*.fastq.gz | awk 'NR % 4 == 2' > all_seqs.txt
for i in 1 2 3; do cat all_seqs.txt; done > big_seqs.txt
wc -l big_seqs.txt
time (LC_ALL=C.UTF-8 sort big_seqs.txt > /dev/null)
time (LC_ALL=C sort big_seqs.txt > /dev/null)
```

The gain depends on the data and the locale; with real-world locales such as `en_US.UTF-8` it is often
several times. Note that sort order can differ between locales for letters with accents or mixed case,
so use the same setting throughout one analysis.

### 3. Give sort memory and cores

```bash
sort -S 4G --parallel=8 -T /scratch/$USER/tmp huge.tsv > sorted.tsv
```

`-S` sets the memory buffer, `--parallel` the threads, and `-T` where temporary files go (a fast disk
with enough space, not a small `/tmp`).

### 4. Stream instead of writing intermediate files

Each intermediate file is written to disk and read back. Pipes (lesson 06) keep data flowing in memory:

```bash
# slower: three passes over the disk
zcat reads.fastq.gz > reads.fastq
awk 'NR % 4 == 2' reads.fastq > seqs.txt
sort seqs.txt | uniq -c > counts.txt

# faster: one pass
zcat reads.fastq.gz | awk 'NR % 4 == 2' | sort | uniq -c > counts.txt
```

### 5. Keep big files compressed, and decompress in parallel

Reading a compressed file is often *faster* than reading the uncompressed one, because there is less to
read from disk. `pigz -dc` decompresses with several cores; `zstd` is faster still for files you create
yourself.

### 6. Fewer, larger files

Thousands of tiny files are slow everywhere, especially on cluster file systems (lesson 25). Combine
them, or keep them in an archive.

### 7. Stop early when you can

`head` stops reading as soon as it has enough lines, which also stops the commands before it.
`grep -m 1` stops at the first match; `grep -q` at any match.

```bash run
time (zcat data/reads/*.fastq.gz | head -4 > /dev/null)
```

### 8. Use the right specialised tool

For common formats, tools written in compiled languages are much faster than shell pipelines:
`seqkit` (FASTA/FASTQ), `samtools` and `bcftools` (alignments and variants), `csvtk`, `xsv`/`qsv`
(CSV), `datamash`, `jq` (JSON), and `duckdb` (SQL directly on CSV and Parquet files).

## Reproducibility

A reproducible analysis can be rerun, by you or anyone else, from the raw data to the same results.
The shell makes this natural, if you follow a few rules.

### A project layout

```text
project/
├── README.md            what, why, how to run, where the data came from
├── data/
│   ├── raw/             read-only original data (chmod -R a-w), with checksums
│   └── processed/       produced by scripts, never edited by hand
├── scripts/             numbered steps or a workflow (Makefile, Snakefile)
├── envs/                environment.yml, requirements.txt, container definitions
├── results/             tables and figures, all produced by scripts
├── logs/                run logs
└── .gitignore           data/ and results/ are not in git
```

### Rules

1. **never edit raw data**; make it read-only (lesson 05) and keep its checksums (lesson 03)
2. **every result comes from a script**, not from commands typed and forgotten
3. **scripts are in git**, and results record which commit produced them
4. **software versions are recorded**: conda environment files, `pip freeze`, containers, module versions
5. **parameters are in one place**: options or a config file, not edited inside scripts
6. **random seeds are fixed** for anything random (sampling, simulations, machine learning)
7. **a single command reruns everything**: `make`, `snakemake`, or a `run_all.sh`

### Recording provenance

A short function at the start of each run records what was run, when, where and with what. The
repository's `scripts/provenance.sh` does this:

```bash run
cat scripts/provenance.sh
```

```bash run
mkdir -p logs
bash scripts/provenance.sh --param min_quality=28 --param samples=12 > logs/run_info.txt
cat logs/run_info.txt
```

### Checking results are reproducible

Run the analysis twice from scratch and compare checksums of the outputs. Identical checksums prove the
result does not depend on anything hidden (except, where expected, timestamps or random seeds):

```bash run
rm -rf results && make -s -f scripts/workflows/Makefile -j 2 > /dev/null
md5sum results/qc_summary.tsv > run1.md5
rm -rf results && make -s -f scripts/workflows/Makefile > /dev/null
md5sum -c run1.md5
```

### Manifest of the raw data

```bash run
find data/reads -type f -name "*.fastq.gz" -print0 | sort -z | xargs -0 sha256sum > data_manifest.sha256
head -3 data_manifest.sha256
sha256sum --quiet -c data_manifest.sha256 && echo "all raw files verified"
```

Store the manifest with the project. Anyone receiving the data, including you on a new machine, can
check it with one command.

## Summary

| goal | how |
|---|---|
| find slow steps | `time`, `$SECONDS`, `/usr/bin/time -v`, hyperfine |
| process data quickly | awk or a specialised tool, not Bash loops |
| faster sorting and searching | `LC_ALL=C`, `sort -S --parallel -T` |
| less disk I/O | pipes; compressed files; fewer, larger files |
| reproducible results | raw data read-only, scripts in git, versions recorded, one command to rerun |
| proof | checksums of raw data and of results |

## Further reading

- [Good enough practices in scientific computing (Wilson et al., 2017)](https://doi.org/10.1371/journal.pcbi.1005510)
- [Ten simple rules for reproducible computational research (Sandve et al., 2013)](https://doi.org/10.1371/journal.pcbi.1003285)
- [The Turing Way: guide to reproducible research](https://book.the-turing-way.org/)
- [hyperfine](https://github.com/sharkdp/hyperfine)
