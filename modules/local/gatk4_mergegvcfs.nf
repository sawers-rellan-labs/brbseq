// Gather the per-chromosome GVCFs of one sample (from the HaplotypeCaller
// scatter) into a single per-sample GVCF, ready for CombineGVCFs.
process GATK4_MERGEGVCFS {
    tag "${sample_id}"

    input:
    tuple val(sample_id), path(gvcfs), path(tbis)

    output:
    path "${sample_id}.g.vcf.gz",     emit: gvcf
    path "${sample_id}.g.vcf.gz.tbi", emit: tbi

    script:
    def inputs = gvcfs.collect { "-I ${it}" }.join(" \\\n        ")
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 1}g" MergeVcfs \\
        ${inputs} \\
        -O ${sample_id}.g.vcf.gz
    """
}
