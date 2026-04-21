#!/usr/bin/env nextflow
nextflow.enable.dsl=2

include { GENOTYPE_RNASEQ } from './workflows/genotype_rnaseq'

if (params.help) {
    log.info """
    |=======================================================
    | GENOTYPE_RNASEQ — GATK4 RNA-seq germline SNP pipeline
    |=======================================================
    |
    | Usage:
    |   nextflow run main.nf -profile lsf \\
    |     --samplesheet     samples.csv \\
    |     --genome          /path/to/Zm-B73-NAM-5.0.fa \\
    |     --genome_fai      /path/to/Zm-B73-NAM-5.0.fa.fai \\
    |     --genome_dict     /path/to/Zm-B73-NAM-5.0.dict \\
    |     --star_index      /path/to/NAM5_CHR/ \\
    |     --gtf             /path/to/Zea_mays.56.gtf \\
    |     --known_sites     /path/to/zea_mays.vcf.gz \\
    |     --known_sites_idx /path/to/zea_mays.vcf.gz.tbi \\
    |     --outdir          ./results
    |
    | Samplesheet (CSV, one row per library; multiple rows can share sample_id
    | and will be merged at ApplyBQSR into one BAM per sample):
    |   sample_id,library_id,fastq_1,fastq_2
    |   3056,L01_S1,/data/L01_S1_R1.fastq.gz,/data/L01_S1_R2.fastq.gz
    |   3056,L02_S1,/data/L02_S1_R1.fastq.gz,/data/L02_S1_R2.fastq.gz
    |
    | Optional parameters:
    |   --intervals     gene interval list (for GenotypeGVCFs scatter)
    |   --chromosomes   comma-separated chr list for BQSR scatter (default: 1..10)
    |   --outdir        output directory (default: ./results)
    """.stripMargin()
    exit 0
}

['samplesheet','genome','genome_fai','genome_dict',
 'star_index','gtf','known_sites','known_sites_idx'].each { p ->
    if (!params[p]) { exit 1, "ERROR: --${p} is required. Run with --help for usage." }
}

workflow {
    GENOTYPE_RNASEQ()
}
