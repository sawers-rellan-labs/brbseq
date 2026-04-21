// ApplyBQSR also acts as the per-sample library-merge step.
// Multiple per-library split BAMs (sharing one RGSM) collapse into a
// single per-sample recalibrated BAM, mirroring the bash pipeline's
// `apply_BQSR.sh` arguments_file pattern.
process GATK4_APPLYBQSR {
    tag "${sample_id}"

    input:
    tuple val(sample_id), path(bams), path(bais)
    path recal_table
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple val(sample_id),
          path("${sample_id}_recal.bam"),
          path("${sample_id}_recal.bai"), emit: bam

    script:
    def bam_inputs = (bams instanceof List ? bams : [bams])
        .collect { "-I ${it}" }.join(" \\\n        ")
    """
    gatk ApplyBQSR \\
        -R ${fasta} \\
        ${bam_inputs} \\
        --bqsr-recal-file ${recal_table} \\
        -O ${sample_id}_recal.bam
    """
}
