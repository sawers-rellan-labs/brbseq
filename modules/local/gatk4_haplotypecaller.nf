// HaplotypeCaller scattered by chromosome: one GVCF per (sample, chromosome).
// Gathered back to one GVCF per sample by GATK4_MERGEGVCFS. The BAM may carry
// several read groups, all sharing one RGSM = ${sample_id}.
// PairHMM threads kept low (= task.cpus): under a slot cap, extra threads give
// sub-linear speedup and just drain slots — scatter provides the parallelism.
process GATK4_HAPLOTYPECALLER {
    tag "${sample_id}:${chromosome}"

    input:
    tuple val(sample_id), path(bam), path(bai), val(chromosome)
    tuple path(fasta), path(fai), path(dict)

    output:
    tuple val(sample_id),
          path("${sample_id}.${chromosome}.g.vcf.gz"),
          path("${sample_id}.${chromosome}.g.vcf.gz.tbi"), emit: gvcf

    script:
    """
    gatk --java-options "-Xmx${task.memory.toGiga() - 1}g" HaplotypeCaller \\
        -R ${fasta} \\
        -I ${bam} \\
        --intervals ${chromosome} \\
        --native-pair-hmm-threads ${task.cpus} \\
        --dont-use-soft-clipped-bases \\
        --stand-call-conf 20.0 \\
        -ERC GVCF \\
        -O ${sample_id}.${chromosome}.g.vcf.gz
    """
}
