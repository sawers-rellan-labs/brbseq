process STAR_ALIGN {
    tag "${sample_id}:${library_id}"

    input:
    tuple val(sample_id), val(library_id), path(fastq_1), path(fastq_2)
    path star_index
    path gtf

    output:
    tuple val(sample_id), val(library_id),
          path("${library_id}Aligned.sortedByCoord.out.bam"), emit: bam
    path "${library_id}Log.final.out", emit: log

    script:
    def reads = fastq_2 ? "${fastq_1} ${fastq_2}" : "${fastq_1}"
    """
    STAR \\
        --runThreadN ${task.cpus} \\
        --genomeDir ${star_index} \\
        --sjdbGTFfile ${gtf} \\
        --readFilesCommand zcat \\
        --readFilesIn ${reads} \\
        --outSAMtype BAM SortedByCoordinate \\
        --outFileNamePrefix ${library_id} \\
        --outReadsUnmapped Fastx
    """
}
