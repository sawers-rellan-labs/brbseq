// One GVCF per sample. Multi-library samples are already merged
// upstream by GATK4_APPLYBQSR; this BAM may carry several read
// groups, all sharing one RGSM = ${sample_id}.
process GATK4_HAPLOTYPECALLER {
    tag "${sample_id}"

    input:
    tuple val(sample_id), path(bam), path(bai)
    tuple path(fasta), path(fai), path(dict)

    output:
    path "${sample_id}.g.vcf.gz",     emit: gvcf
    path "${sample_id}.g.vcf.gz.tbi", emit: tbi

    script:
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 1}g" HaplotypeCaller \\
        -R ${fasta} \\
        -I ${bam} \\
        --dont-use-soft-clipped-bases \\
        --stand-call-conf 20.0 \\
        --native-pair-hmm-threads ${task.cpus} \\
        -ERC GVCF \\
        -O ${sample_id}.g.vcf.gz
    """
}
