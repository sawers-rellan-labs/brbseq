// ============================================================
// JOINT_GENOTYPING
// HaplotypeCaller (scattered by chromosome, per sample) → MergeVcfs (gather
// per sample) → CombineGVCFs → GenotypeGVCFs → SelectVariants
// → VariantFiltration → bcftools PASS
// ============================================================

include { GATK4_HAPLOTYPECALLER }   from '../../modules/local/gatk4_haplotypecaller'
include { GATK4_MERGEGVCFS }        from '../../modules/local/gatk4_mergegvcfs'
include { GATK4_COMBINEGVCFS }      from '../../modules/local/gatk4_combinegvcfs'
include { GATK4_GENOTYPEGVCFS }     from '../../modules/local/gatk4_genotypegvcfs'
include { GATK4_SELECTVARIANTS }    from '../../modules/local/gatk4_selectvariants'
include { GATK4_VARIANTFILTRATION } from '../../modules/local/gatk4_variantfiltration'
include { BCFTOOLS_PASS }           from '../../modules/local/bcftools_pass'

workflow JOINT_GENOTYPING {
    take:
    recal_bams   // (sid, bam, bai)  — one per sample
    reference    // tuple(fasta, fai, dict)

    main:
    // own chromosome channel (genotype_rnaseq's ch_chromosomes is already
    // consumed by JOINT_BQSR; a queue channel can only be consumed once)
    ch_chr = Channel.of(*params.chromosomes.tokenize(',').collect { it.trim() })

    // scatter: one HaplotypeCaller task per (sample, chromosome)
    ch_hc_in = recal_bams.combine(ch_chr)          // (sid, bam, bai, chr)
    GATK4_HAPLOTYPECALLER(ch_hc_in, reference)

    // gather: regroup the per-chromosome GVCFs by sample, merge to one GVCF/sample
    ch_per_sample = GATK4_HAPLOTYPECALLER.out.gvcf
        .groupTuple()                              // (sid, [gvcf...], [tbi...])
    GATK4_MERGEGVCFS(ch_per_sample)

    GATK4_COMBINEGVCFS(
        GATK4_MERGEGVCFS.out.gvcf.collect(),
        GATK4_MERGEGVCFS.out.tbi.collect(),
        reference
    )

    GATK4_GENOTYPEGVCFS(GATK4_COMBINEGVCFS.out.gvcf, reference)
    GATK4_SELECTVARIANTS(GATK4_GENOTYPEGVCFS.out.vcf, reference)
    GATK4_VARIANTFILTRATION(GATK4_SELECTVARIANTS.out.vcf, reference)
    BCFTOOLS_PASS(GATK4_VARIANTFILTRATION.out.vcf)

    emit:
    raw_vcf      = GATK4_GENOTYPEGVCFS.out.vcf
    filtered_vcf = GATK4_VARIANTFILTRATION.out.vcf
    pass_vcf     = BCFTOOLS_PASS.out.vcf
}
