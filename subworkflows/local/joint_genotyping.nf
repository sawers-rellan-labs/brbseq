// ============================================================
// JOINT_GENOTYPING
// HaplotypeCaller (per sample) → CombineGVCFs → GenotypeGVCFs
// → SelectVariants → VariantFiltration → bcftools PASS
// ============================================================

include { GATK4_HAPLOTYPECALLER }   from '../../modules/local/gatk4_haplotypecaller'
include { GATK4_COMBINEGVCFS }      from '../../modules/local/gatk4_combinegvcfs'
include { GATK4_GENOTYPEGVCFS }     from '../../modules/local/gatk4_genotypegvcfs'
include { GATK4_SELECTVARIANTS }    from '../../modules/local/gatk4_selectvariants'
include { GATK4_VARIANTFILTRATION } from '../../modules/local/gatk4_variantfiltration'
include { BCFTOOLS_PASS }           from '../../modules/local/bcftools_pass'
include { GATK4_COLLECTALLELICCOUNTS } from '../../modules/local/gatk4_collectalleliccounts'

workflow JOINT_GENOTYPING {
    take:
    recal_bams   // (sid, bam, bai)  — one per sample
    reference    // tuple(fasta, fai, dict)

    main:
    GATK4_HAPLOTYPECALLER(recal_bams, reference)

    GATK4_COMBINEGVCFS(
        GATK4_HAPLOTYPECALLER.out.gvcf.collect(),
        GATK4_HAPLOTYPECALLER.out.tbi.collect(),
        reference
    )

    GATK4_GENOTYPEGVCFS(GATK4_COMBINEGVCFS.out.gvcf, reference)
    GATK4_SELECTVARIANTS(GATK4_GENOTYPEGVCFS.out.vcf, reference)
    GATK4_VARIANTFILTRATION(GATK4_SELECTVARIANTS.out.vcf, reference)
    BCFTOOLS_PASS(GATK4_VARIANTFILTRATION.out.vcf)

    // Per-sample allelic counts at the final BRBseq SNP positions
    // (snps_pass.vcf.gz as -L). The cohort VCF is a single emission, so
    // .first() makes it a value channel broadcast to every per-sample BAM.
    ch_sites = BCFTOOLS_PASS.out.vcf
        .combine(BCFTOOLS_PASS.out.tbi)
        .first()
    GATK4_COLLECTALLELICCOUNTS(recal_bams, ch_sites, reference)

    emit:
    raw_vcf       = GATK4_GENOTYPEGVCFS.out.vcf
    filtered_vcf  = GATK4_VARIANTFILTRATION.out.vcf
    pass_vcf      = BCFTOOLS_PASS.out.vcf
    allelic_counts = GATK4_COLLECTALLELICCOUNTS.out.counts
}
