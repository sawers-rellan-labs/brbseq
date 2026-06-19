// Per-sample allelic counts at the cohort's SNP positions.
// Reproduces the wideseq pipeline's invocation verbatim: GATK
// CollectAllelicCounts with only -I/-R/-L/-O and otherwise GATK
// defaults (--minimum-base-quality 20, default read filters). Produces
// the REF_COUNT/ALT_COUNT TSV used downstream (e.g. RTIGER), counted
// straight from the BAM pileup — NOT HaplotypeCaller's AD field.
process GATK4_COLLECTALLELICCOUNTS {
    tag "${sample_id}"

    input:
    tuple val(sample_id), path(bam), path(bai)
    tuple path(sites_vcf), path(sites_tbi)
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple val(sample_id), path("${sample_id}.allelicCounts.tsv"), emit: counts

    script:
    """
    gatk CollectAllelicCounts \\
        -I ${bam} \\
        -R ${fasta} \\
        -L ${sites_vcf} \\
        -O ${sample_id}.allelicCounts.tsv
    """
}
