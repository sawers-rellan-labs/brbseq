// AddOrReplaceReadGroups via the GATK4-bundled Picard.
// Sets RGSM = sample_id so multiple library BAMs sharing a
// sample collapse to one biological sample at HaplotypeCaller.
process GATK4_ADDORREPLACEREADGROUPS {
    tag "${sample_id}:${library_id}"

    input:
    tuple val(sample_id), val(library_id), path(bam)

    output:
    tuple val(sample_id), val(library_id), path("${library_id}_rg.bam"), emit: bam

    script:
    def plate = sample_id.replaceFirst(/_SID.*/, '')   // RGPU = plate (sequencing batch)
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 1}g" AddOrReplaceReadGroups \\
        -I  ${bam} \\
        -O  ${library_id}_rg.bam \\
        -SO coordinate \\
        -RGID ${library_id} \\
        -RGLB ${library_id} \\
        -RGPL illumina \\
        -RGPU ${plate} \\
        -RGSM ${sample_id}
    """
}
