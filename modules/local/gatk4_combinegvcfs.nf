process GATK4_COMBINEGVCFS {

    input:
    path gvcfs
    path tbis
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple path("combined.g.vcf.gz"), path("combined.g.vcf.gz.tbi"), emit: gvcf

    script:
    def gvcf_inputs = (gvcfs instanceof List ? gvcfs : [gvcfs])
        .collect { "-V ${it}" }.join(" \\\n        ")
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 1}g" CombineGVCFs \\
        -R ${fasta} \\
        ${gvcf_inputs} \\
        -O combined.g.vcf.gz
    """
}
