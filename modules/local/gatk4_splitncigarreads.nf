process GATK4_SPLITNCIGARREADS {
    tag "${sample_id}:${library_id}"

    input:
    tuple val(sample_id), val(library_id), path(bam), path(bai)
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple val(sample_id), val(library_id),
          path("${library_id}_split.bam"),
          path("${library_id}_split.bai"), emit: bam

    script:
    """
    gatk SplitNCigarReads \\
        --use-original-qualities \\
        -R ${fasta} \\
        -I ${bam} \\
        -O ${library_id}_split.bam
    """
}
