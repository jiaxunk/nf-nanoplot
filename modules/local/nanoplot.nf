process NANOPLOT {
    tag "$meta.id"
    label 'process_medium'
    container 'quay.io/biocontainers/nanoplot:1.44.1--pyhdfd78af_0'

    publishDir "${params.outdir}/NanoPlot", mode: params.publish_dir_mode, enabled: !(params.zip_nanoplot as boolean && params.zip_nanoplot.toString() != 'false'), saveAs: { filename -> filename.equals('versions.yml') ? null : filename }

    input:
    tuple val(meta), path(file_input), val(input_type)

    output:
    tuple val(meta), path("${meta.id}_NanoPlot-report.html") , emit: html
    tuple val(meta), path("${meta.id}_*.png")                , emit: pngs, optional: true
    tuple val(meta), path("${meta.id}_NanoStats.txt")        , emit: stats
    tuple val(meta), path("${meta.id}_*")                    , emit: all_files
    path "versions.yml"                                      , emit: versions

    script:
    def input_files = (file_input instanceof List || file_input instanceof Collection) ? file_input.join(' ') : "${file_input}"
    def args = ""
    if (input_type == "fastq") {
        args = "--fastq ${input_files}"
    } else if (input_type == "bam") {
        args = "--bam ${input_files}"
    } else if (input_type == "summary") {
        args = "--summary ${input_files}"
    } else {
        error "Unsupported input_type: ${input_type}. Must be fastq, bam, or summary."
    }

    """
    NanoPlot \\
        --threads ${task.cpus} \\
        ${args} \\
        --prefix ${meta.id}_ \\
        --plots kde dot

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        nanoplot: \$(NanoPlot --version | sed -e "s/NanoPlot //g")
    END_VERSIONS
    """
}
