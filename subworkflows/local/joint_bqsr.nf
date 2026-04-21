// ============================================================
// JOINT_BQSR
// Scatter BaseRecalibrator across chromosomes (each chr sees
// every per-library split BAM). Gather one combined recal table.
// ApplyBQSR runs once per sample, taking all of that sample's
// per-library BAMs as multiple `-I` inputs and emitting a single
// merged recalibrated BAM. Mirrors the bash pipeline's
// arguments_file pattern in `apply_BQSR.sh`.
// ============================================================

include { GATK4_BASERECALIBRATOR }   from '../../modules/local/gatk4_baserecalibrator'
include { GATK4_GATHERBQSRREPORTS }  from '../../modules/local/gatk4_gatherbqsrreports'
include { GATK4_APPLYBQSR }          from '../../modules/local/gatk4_applybqsr'

workflow JOINT_BQSR {
    take:
    split_bams    // (sid, lid, bam, bai) — per-library
    chromosomes   // queue of chr strings
    reference     // tuple(fasta, fai, dict)
    known_sites   // tuple(vcf, tbi)

    main:
    // BaseRecalibrator scatter: every chromosome sees every library BAM
    ch_all_bams = split_bams.map { sid, lid, bam, bai -> bam }.collect()
    ch_all_bais = split_bams.map { sid, lid, bam, bai -> bai }.collect()

    ch_scatter = chromosomes
        .combine(ch_all_bams)
        .combine(ch_all_bais)

    GATK4_BASERECALIBRATOR(ch_scatter, reference, known_sites)
    GATK4_GATHERBQSRREPORTS(GATK4_BASERECALIBRATOR.out.table.collect())

    // Group per-library BAMs by sample_id so ApplyBQSR collapses
    // libraries into one recalibrated BAM per biological sample.
    ch_bams_by_sample = split_bams
        .map { sid, lid, bam, bai -> tuple(sid, bam, bai) }
        .groupTuple()   // -> tuple(sid, [bam1, bam2, ...], [bai1, bai2, ...])

    GATK4_APPLYBQSR(ch_bams_by_sample, GATK4_GATHERBQSRREPORTS.out.table, reference)

    emit:
    bam = GATK4_APPLYBQSR.out.bam   // (sid, bam, bai)  — one per sample
}
