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
