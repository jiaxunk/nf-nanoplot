process NANOPLOT {
    tag "$meta.id"
    label 'process_medium'
    container 'quay.io/biocontainers/nanoplot:1.42.0--pyhdfd78af_0'

    publishDir "${params.outdir}/NanoPlot", mode: params.publish_dir_mode, saveAs: { filename -> filename.equals('versions.yml') ? null : filename }

    input:
    tuple val(meta), path(file_input), val(input_type)

    output:
    tuple val(meta), path("${meta.id}_NanoPlot-report.html") , emit: html
    tuple val(meta), path("${meta.id}_*.png")                , emit: pngs, optional: true
    tuple val(meta), path("${meta.id}_NanoStats.txt")        , emit: stats
    path "versions.yml"                                      , emit: versions

    script:
    def args = ""
    if (input_type == "fastq") {
        args = "--fastq ${file_input}"
    } else if (input_type == "bam") {
        args = "--bam ${file_input}"
    } else if (input_type == "summary") {
        args = "--summary ${file_input}"
    } else {
        error "Unsupported input_type: ${input_type}. Must be fastq, bam, or summary."
    }

    """
    NanoPlot \\
        --threads ${task.cpus} \\
        ${args} \\
        --prefix ${meta.id}_ \\
        --plots hex dot

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        nanoplot: \$(NanoPlot --version | sed -e "s/NanoPlot //g")
    END_VERSIONS
    """
}
