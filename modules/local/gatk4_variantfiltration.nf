process GATK4_VARIANTFILTRATION {

    input:
    tuple path(vcf), path(tbi)
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple path("filtered_snps.vcf.gz"), path("filtered_snps.vcf.gz.tbi"), emit: vcf

    script:
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 1}g" VariantFiltration \\
        -R ${fasta} \\
        -V ${vcf} \\
        --window 35 \\
        --cluster 3 \\
        -filter "QD < 2.0"  --filter-name "QD2" \\
        -filter "FS > 30.0" --filter-name "FS30" \\
        -filter "SOR > 3.0" --filter-name "SOR3" \\
        -filter "MQ < 40.0" --filter-name "MQ40" \\
        -O filtered_snps.vcf.gz
    """
}
