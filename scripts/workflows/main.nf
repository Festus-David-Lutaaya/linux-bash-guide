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
}
