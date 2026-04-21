// MarkDuplicates via the GATK4-bundled Picard.
process GATK4_MARKDUPLICATES {
    tag "${sample_id}:${library_id}"

    input:
    tuple val(sample_id), val(library_id), path(bam)

    output:
    tuple val(sample_id), val(library_id),
          path("${library_id}_dedup.bam"),
          path("${library_id}_dedup.bai"), emit: bam
    path "${library_id}.metrics.txt", emit: metrics

    script:
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 1}g" MarkDuplicates \\
        -I  ${bam} \\
        -O  ${library_id}_dedup.bam \\
        -M  ${library_id}.metrics.txt \\
        --CREATE_INDEX true \\
        --VALIDATION_STRINGENCY SILENT
    """
}
