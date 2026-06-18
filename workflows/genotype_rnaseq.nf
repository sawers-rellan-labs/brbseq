// ============================================================
// GENOTYPE_RNASEQ workflow
// Top-level orchestration: parse samplesheet, stage references,
// run align → BQSR → joint genotyping subworkflows.
// ============================================================

include { ALIGN_PREPROCESS } from '../subworkflows/local/align_preprocess'
include { JOINT_BQSR }       from '../subworkflows/local/joint_bqsr'
include { JOINT_GENOTYPING } from '../subworkflows/local/joint_genotyping'

workflow GENOTYPE_RNASEQ {

    ch_samples = Channel
        .fromPath(params.samplesheet, checkIfExists: true)
        .splitCsv(header: true)
        .map { row ->
            // single-end (BRBseq): fastq_2 is blank -> pass [] so STAR runs SE
            def fq2 = row.fastq_2?.trim() ? file(row.fastq_2, checkIfExists: true) : []
            tuple(row.sample_id, row.library_id,
                  file(row.fastq_1, checkIfExists: true), fq2)
        }

    // Reference and known-sites bundles — kept as tuples so the
    // .fai/.dict and .tbi always stage alongside their primary file.
    ch_reference = Channel.value(
        tuple(file(params.genome,      checkIfExists: true),
              file(params.genome_fai,  checkIfExists: true),
              file(params.genome_dict, checkIfExists: true))
    )
    ch_known_sites = Channel.value(
        tuple(file(params.known_sites,     checkIfExists: true),
              file(params.known_sites_idx, checkIfExists: true))
    )
    ch_star_index = file(params.star_index, checkIfExists: true)
    ch_gtf        = file(params.gtf,        checkIfExists: true)

    ch_chromosomes = Channel.of(*params.chromosomes.tokenize(',').collect { it.trim() })

    ALIGN_PREPROCESS(ch_samples, ch_star_index, ch_gtf, ch_reference)
    JOINT_BQSR(ALIGN_PREPROCESS.out.bam, ch_chromosomes, ch_reference, ch_known_sites)
    JOINT_GENOTYPING(JOINT_BQSR.out.bam, ch_reference)
}
