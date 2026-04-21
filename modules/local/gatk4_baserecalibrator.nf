// Scatter BaseRecalibrator across chromosomes; receives ALL split BAMs jointly.
// One recal table per chromosome — gathered downstream.
process GATK4_BASERECALIBRATOR {
    tag "chr${chromosome}"

    input:
    tuple val(chromosome), path(split_bams), path(split_bais)
    tuple path(fasta), path(fai), path(dict)
    tuple path(known_sites), path(known_sites_idx)

    output:
    path "chr${chromosome}_recal.table", emit: table

    script:
    def bam_inputs = (split_bams instanceof List ? split_bams : [split_bams])
        .collect { "-I ${it}" }.join(" \\\n        ")
    """
    gatk BaseRecalibrator \\
        -R ${fasta} \\
        --known-sites ${known_sites} \\
        --use-original-qualities \\
        --intervals ${chromosome} \\
        ${bam_inputs} \\
        -O chr${chromosome}_recal.table
    """
}
