process GATK4_GATHERBQSRREPORTS {

    input:
    path recal_tables

    output:
    path "recal.table", emit: table

    script:
    def table_inputs = (recal_tables instanceof List ? recal_tables : [recal_tables])
        .collect { "-I ${it}" }.join(" \\\n        ")
    """
    gatk GatherBQSRReports \\
        ${table_inputs} \\
        -O recal.table
    """
}
