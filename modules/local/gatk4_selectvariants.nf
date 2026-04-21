process GATK4_SELECTVARIANTS {

    input:
    tuple path(vcf), path(tbi)
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple path("biallelic_snps.vcf.gz"), path("biallelic_snps.vcf.gz.tbi"), emit: vcf

    script:
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 1}g" SelectVariants \\
        -R ${fasta} \\
        -V ${vcf} \\
        -select-type SNP \\
        --restrict-alleles-to BIALLELIC \\
        -O biallelic_snps.vcf.gz
    """
}
