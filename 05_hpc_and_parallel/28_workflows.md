# 28 · Workflow managers: make and Snakemake

**You will learn:** why multi-step analyses need a workflow manager; how `make` rebuilds only what is
out of date; how Snakemake describes a pipeline with rules and wildcards and runs it locally or on a
cluster; and where Nextflow fits.

## The problem

A real analysis has steps that depend on each other: quality control for each sample, then trimming,
alignment, counting, and a summary that needs all samples. Running them by hand, or even with a script,
raises questions a script answers badly:

- one sample's file changed: what must be redone, and what can be kept?
- the run crashed after six hours: how do you continue without starting again?
- the steps for different samples are independent: how do you run them in parallel?
- how do you send each step to the cluster with the right resources?

A **workflow manager** answers these. You describe each step's inputs, outputs and command; it works out
the order, runs independent steps in parallel, skips anything already up to date, and resumes after
failures.

```text
data/reads/sample_01.fastq.gz ──► results/qc/sample_01.tsv ──┐
data/reads/sample_02.fastq.gz ──► results/qc/sample_02.tsv ──┼──► results/qc_summary.tsv
            ...                              ...             │
data/reads/sample_12.fastq.gz ──► results/qc/sample_12.tsv ──┘
```

This is the workflow used in this lesson: one QC step per sample (`scripts/fastq_stats.sh`), then a
merge step (`scripts/slurm/merge.sbatch`, lesson 26).

## make

`make` was created in 1976 to rebuild programs, and is installed almost everywhere. A **Makefile** lists
**rules**:

```text
target: prerequisites
	command        <- indented with a TAB character, not spaces
```

`make` builds a target only if it is missing or **older than any of its prerequisites**: the idea from
lesson 15, applied automatically to a whole chain.

```bash
cat scripts/workflows/Makefile
```
```text
# Quality-control workflow with make. Run from the course workspace (~/course):
#
#   make -f scripts/workflows/Makefile            build everything that is out of date
#   make -f scripts/workflows/Makefile -j 4       ... running up to 4 jobs at once
#   make -f scripts/workflows/Makefile -n         dry run: print the commands only
#   make -f scripts/workflows/Makefile clean      remove the results

SAMPLES := $(patsubst data/reads/%.fastq.gz,%,$(wildcard data/reads/*.fastq.gz))
QC      := $(patsubst %,results/qc/%.tsv,$(SAMPLES))

.PHONY: all clean
.DELETE_ON_ERROR:

all: results/qc_summary.tsv

# one QC table per sample; rebuilt when the reads or the script change
results/qc/%.tsv: data/reads/%.fastq.gz scripts/fastq_stats.sh
	@mkdir -p $(@D)
	scripts/fastq_stats.sh $< > $@

# the summary needs every QC table
results/qc_summary.tsv: $(QC) scripts/slurm/merge.sbatch
	OUTDIR=results/qc SUMMARY=$@ bash scripts/slurm/merge.sbatch

clean:
	rm -rf results/qc results/qc_summary.tsv
```

What the parts mean:

| item | meaning |
|---|---|
| `SAMPLES := ...` | a variable: sample names found with `wildcard` and `patsubst` |
| `results/qc/%.tsv: data/reads/%.fastq.gz` | a **pattern rule**: `%` matches any sample name |
| `$<` | the first prerequisite (the input file) |
| `$@` | the target (the output file) |
| `$(@D)` | the target's folder |
| `.PHONY: all clean` | names that are not files |
| `.DELETE_ON_ERROR:` | delete a target if its command fails, so a broken file never looks finished |

The script itself is a prerequisite too, so changing `fastq_stats.sh` reruns the QC.

### Running it

`-n` (dry run) prints what would run:

```bash
make -f scripts/workflows/Makefile -n | head -4
```
```text
mkdir -p results/qc
scripts/fastq_stats.sh data/reads/sample_01.fastq.gz > results/qc/sample_01.tsv
mkdir -p results/qc
scripts/fastq_stats.sh data/reads/sample_02.fastq.gz > results/qc/sample_02.tsv
```

```bash
make -f scripts/workflows/Makefile -j "$(nproc)" > make.log
tail -2 make.log
column -t results/qc_summary.tsv | head -4
```
```text
OUTDIR=results/qc SUMMARY=results/qc_summary.tsv bash scripts/slurm/merge.sbatch
wrote results/qc_summary.tsv: 12 samples, 1 failed
sample     reads  mean_length  mean_quality  pct_reads_q30  gc_percent  status
sample_01  2662   141.0        30.5          93.4           50.0        pass
sample_02  2936   141.6        30.5          94.0           50.1        pass
sample_03  2024   141.0        30.5          92.9           50.1        pass
```

`-j N` runs up to N independent commands at once. Run make again and nothing happens, because
everything is up to date:

```bash
make -f scripts/workflows/Makefile
```
```text
make: Nothing to be done for 'all'.
```

Change one input (here, `touch` just updates its time stamp) and only that sample and the summary are
rebuilt:

```bash
touch data/reads/sample_05.fastq.gz
make -f scripts/workflows/Makefile
```
```text
scripts/fastq_stats.sh data/reads/sample_05.fastq.gz > results/qc/sample_05.tsv
OUTDIR=results/qc SUMMARY=results/qc_summary.tsv bash scripts/slurm/merge.sbatch
wrote results/qc_summary.tsv: 12 samples, 1 failed
```

Make is ideal for small pipelines and for tasks like building documents or installing software (lesson
24). It becomes awkward with many outputs per step, complex sample sheets, conda environments per step or
cluster submission; that is where Snakemake helps.

## Snakemake

[Snakemake](https://snakemake.readthedocs.io/) uses the same idea as make, written in a Python-based
language, with features for scientific pipelines: wildcards in file names, per-rule threads, memory and
software environments, logs, benchmarks, and execution on clusters and clouds without changing the
workflow. Install it with `mamba install -c conda-forge -c bioconda snakemake`.

```bash
cat scripts/workflows/Snakefile
```
```text
# Quality-control workflow with Snakemake. Run from the course workspace (~/course):
#
#   snakemake -s scripts/workflows/Snakefile -n           dry run
#   snakemake -s scripts/workflows/Snakefile --cores 4    run with up to 4 cores
#
# On a SLURM cluster (Snakemake 8 or later, with the slurm executor plugin):
#   snakemake -s scripts/workflows/Snakefile --executor slurm --jobs 50

SAMPLES, = glob_wildcards("data/reads/{sample}.fastq.gz")
MIN_QUALITY = 28

rule all:
    input:
        "results/qc_summary.tsv",

rule qc:
    input:
        "data/reads/{sample}.fastq.gz",
    output:
        "results/qc/{sample}.tsv",
    log:
        "logs/qc/{sample}.log",
    threads: 1
    resources:
        mem_mb=2000,
        runtime=20,
    shell:
        "scripts/fastq_stats.sh {input} > {output} 2> {log}"

rule merge:
    input:
        expand("results/qc/{sample}.tsv", sample=SAMPLES),
    output:
        "results/qc_summary.tsv",
    params:
        min_q=MIN_QUALITY,
    shell:
... (2 more lines)
```

| part | meaning |
|---|---|
| `glob_wildcards(...)` | find the sample names from the files present |
| `rule all` | the final targets; Snakemake works backwards from these |
| `{sample}` | a **wildcard**: filled in from the requested output |
| `expand(...)` | build the list of every sample's output |
| `log:` | where each job's error messages go |
| `threads:`, `resources:` | what each job needs, used for local and cluster scheduling |
| `{input}`, `{output}`, `{params.min_q}` | filled into the shell command |

Snakemake looks at what the final target needs, which rules produce those files, and so on back to
files that exist. Then it runs whatever is missing or out of date.

### Dry run

`-n` shows which jobs would run, without running them. The *Job stats* table summarises it:

```bash
rm -rf results logs
snakemake -s scripts/workflows/Snakefile -n 2>&1 | awk '/^Job stats/ { p = 1 } p && /^$/ { exit } p'
```
```text
Job stats:
job      count
-----  -------
qc          12
merge        1
all          1
total       14
```

Twelve QC jobs (one per sample), one merge, and `all`, which just collects the final target.

### Run

```bash
snakemake -s scripts/workflows/Snakefile --cores "$(nproc)" --quiet 2>&1 | tail -1
tail -3 results/qc_summary.tsv
```
```text
Elapsed time: 0:00:00.969088
sample_10	1974	141.0	30.5	94.0	49.9	pass
sample_11	1774	141.9	20.5	0.0	49.9	FAIL
sample_12	2617	140.7	30.5	93.8	50.0	pass
```

Running again does nothing:

```bash
snakemake -s scripts/workflows/Snakefile --cores 2 2>&1 | tail -1
```
```text
Nothing to be done (all requested files are present and up to date).
```

### What triggers a rerun?

Unlike make, Snakemake does not rerun a job just because an input's time stamp changed: for small files
it checks whether the **content** changed. `touch` alone therefore does nothing here. Adding a read to
one sample changes its content, so only that sample's QC and the merge rerun:

```bash
printf "@extra\nACGTACGT\n+\nIIIIIIII\n" | gzip >> data/reads/sample_03.fastq.gz
snakemake -s scripts/workflows/Snakefile -n 2>&1 | awk '/^Job stats/ { p = 1 } p && /^$/ { exit } p'
snakemake -s scripts/workflows/Snakefile -n 2>&1 | grep -A1 "updated input files"
```
```text
Job stats:
job      count
-----  -------
qc           1
merge        1
all          1
total        3
    updated input files:
        qc
```

(Two gzip files joined end to end form a valid gzip file, so `>>` adds a record.) Snakemake also
reruns jobs whose **parameters** or **shell command** changed. Lowering the quality threshold affects
only the merge step:

```bash
snakemake -s scripts/workflows/Snakefile --cores 2 --quiet > /dev/null 2>&1
sed -i 's/^MIN_QUALITY = 28/MIN_QUALITY = 25/' scripts/workflows/Snakefile
snakemake -s scripts/workflows/Snakefile -n 2>&1 | grep -A1 "params have changed"
```
```text
    params have changed since last execution:
        merge
```

### Useful commands

| command | does |
|---|---|
| `snakemake -n` | dry run |
| `snakemake --cores 8` | run locally with up to 8 cores |
| `snakemake --dag \| dot -Tpng > dag.png` | draw the workflow graph (needs Graphviz) |
| `snakemake --rerun-incomplete` | redo jobs interrupted by a crash |
| `snakemake --keep-going` | carry on with independent jobs when one fails |
| `snakemake --use-conda` | create each rule's conda environment (`conda: "envs/qc.yaml"`) |
| `snakemake --software-deployment-method apptainer` | run rules in containers |
| `snakemake --forcerun merge` | rerun a rule and everything after it |
| `snakemake --report report.html` | an HTML report of the run |

### On a cluster

With Snakemake 8 or later and the SLURM executor plugin
(`pip install snakemake-executor-plugin-slurm`), each job becomes a SLURM job with the threads and
resources declared in its rule:

```bash
snakemake -s Snakefile --executor slurm --jobs 50 \
    --default-resources slurm_partition=short slurm_account=project123
```

Run this inside `tmux` on the login node (Snakemake itself uses almost no resources, and keeps
submitting jobs as their inputs become ready), or submit Snakemake itself as a long, low-resource job.
Settings that never change go in a **profile** (`--profile profiles/slurm`).

## Nextflow

[Nextflow](https://www.nextflow.io/) is the other widely used workflow manager in bioinformatics. It
describes *processes* connected by *channels* of data, and has a large library of community pipelines
([nf-core](https://nf-co.re/)) ready to run on clusters and clouds. The same QC workflow:

```bash
cat scripts/workflows/main.nf
```
```text
// Quality-control workflow in Nextflow (for comparison; not used in the lessons).
//   nextflow run main.nf --reads 'data/reads/*.fastq.gz'
// fastq_stats.sh must be in a bin/ folder next to main.nf, or on PATH.

params.reads = 'data/reads/*.fastq.gz'
params.outdir = 'results'

process QC {
    cpus 1
    memory '2 GB'

    input:
    path reads

    output:
    path "${reads.simpleName}.tsv"

    script:
    """
    fastq_stats.sh ${reads} > ${reads.simpleName}.tsv
    """
}

process MERGE {
    publishDir params.outdir, mode: 'copy'

    input:
    path tables

    output:
    path 'qc_summary.tsv'

    script:
    """
    cat ${tables} | sort -k1,1V > qc_summary.tsv
    """
}

workflow {
    Channel.fromPath(params.reads) | QC | collect | MERGE
... (1 more lines)
```

```bash
nextflow run main.nf -profile slurm -resume
nextflow run nf-core/fetchngs -profile singularity --input ids.csv --outdir results
```

`-resume` reuses results from earlier runs. For standard analyses (RNA-seq, variant calling, and many
more), an existing nf-core pipeline is often better than writing your own.

## Which to choose?

| tool | best for |
|---|---|
| a Bash script | a few steps, run once, little data |
| `make` | small pipelines, documents, builds; available everywhere |
| Snakemake | custom scientific pipelines; Python users; rule-based logic |
| Nextflow / nf-core | large, standard pipelines; cloud and cluster portability |
| CWL, WDL | pipelines shared between platforms (common in large consortia) |

Whatever you use, keep the workflow, its configuration and its environment files in git (lesson 22).

## Summary

| idea | make | Snakemake |
|---|---|---|
| a step | rule: `target: inputs` + command | `rule name:` with `input:`, `output:`, `shell:` |
| many samples | pattern rule with `%` | wildcards `{sample}` |
| dry run | `make -n` | `snakemake -n` |
| parallel | `make -j 4` | `snakemake --cores 4` |
| cluster | (not built in) | `--executor slurm --jobs 50` |
| redo after change | time stamps | content, parameters and code |

## Further reading

- [GNU make manual](https://www.gnu.org/software/make/manual/make.html)
- [Software Carpentry: automation and make](https://swcarpentry.github.io/make-novice/)
- [Snakemake tutorial](https://snakemake.readthedocs.io/en/stable/tutorial/tutorial.html)
- [Snakemake SLURM executor plugin](https://snakemake.github.io/snakemake-plugin-catalog/plugins/executor/slurm.html)
- [Nextflow training](https://training.nextflow.io/) and [nf-core pipelines](https://nf-co.re/pipelines)

---

[← 27 parallel processing](../05_hpc_and_parallel/27_parallel_processing.md) · [course home](../README.md) · [29 performance and reproducibility →](../05_hpc_and_parallel/29_performance_and_reproducibility.md)
