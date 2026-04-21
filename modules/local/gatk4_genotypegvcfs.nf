process GATK4_GENOTYPEGVCFS {

    input:
    tuple path(gvcf), path(tbi)
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple path("raw.vcf.gz"), path("raw.vcf.gz.tbi"), emit: vcf

    script:
    def intervals_arg = params.intervals
        ? "--force-output-intervals ${params.intervals}"
        : ''
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 1}g" GenotypeGVCFs \\
        -R ${fasta} \\
        -V ${gvcf} \\
        ${intervals_arg} \\
        -O raw.vcf.gz
    """
}
