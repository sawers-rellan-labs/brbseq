// ============================================================
// ALIGN_PREPROCESS
// STAR → AddOrReplaceReadGroups → MarkDuplicates → SplitNCigarReads
// ============================================================

include { STAR_ALIGN }                   from '../../modules/local/star_align'
include { GATK4_ADDORREPLACEREADGROUPS } from '../../modules/local/gatk4_addorreplacereadgroups'
include { GATK4_MARKDUPLICATES }         from '../../modules/local/gatk4_markduplicates'
include { GATK4_SPLITNCIGARREADS }       from '../../modules/local/gatk4_splitncigarreads'

workflow ALIGN_PREPROCESS {
    take:
    samples       // tuple(sample_id, library_id, fq1, fq2)
    star_index    // path
    gtf           // path
    reference     // tuple(fasta, fai, dict)

    main:
    STAR_ALIGN(samples, star_index, gtf)
    GATK4_ADDORREPLACEREADGROUPS(STAR_ALIGN.out.bam)
    GATK4_MARKDUPLICATES(GATK4_ADDORREPLACEREADGROUPS.out.bam)
    GATK4_SPLITNCIGARREADS(GATK4_MARKDUPLICATES.out.bam, reference)

    emit:
    bam              = GATK4_SPLITNCIGARREADS.out.bam   // (sid, lid, bam, bai)
    star_log         = STAR_ALIGN.out.log
    markdup_metrics  = GATK4_MARKDUPLICATES.out.metrics
}
