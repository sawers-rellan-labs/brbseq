process BCFTOOLS_PASS {

    input:
    tuple path(vcf), path(tbi)

    output:
    path "snps_pass.vcf.gz",     emit: vcf
    path "snps_pass.vcf.gz.tbi", emit: tbi

    script:
    """
    bcftools view --apply-filters .,PASS ${vcf} | bgzip -c > snps_pass.vcf.gz
    tabix -p vcf snps_pass.vcf.gz
    """
}
