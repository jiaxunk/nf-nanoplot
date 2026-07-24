#!/usr/bin/env nextflow
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    nf-nanoplot
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Oxford Nanopore Technologies / Long-Read QC Workflow (EPI2ME Compatible)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

nextflow.enable.dsl = 2

// Include local modules
include { NANOPLOT } from './modules/local/nanoplot'
include { MULTIQC  } from './modules/local/multiqc'

workflow NF_NANOPLOT {
    take:
    ch_input // channel: [ val(meta), path(file), val(type) ]

    main:
    // Run NanoPlot QC per sample
    NANOPLOT ( ch_input )

    // Collect stats outputs across all samples and pass to MultiQC
    ch_stats = NANOPLOT.out.stats.map { meta, stats -> stats }.collect()
    MULTIQC ( ch_stats )
}

workflow {
    if (!params.input) {
        error "Missing required parameter '--input'. Please provide path to samplesheet.csv or input file."
    }

    def input_file = file(params.input, checkIfExists: true)

    if (input_file.name.endsWith('.csv')) {
        ch_inputs = Channel.fromPath(params.input)
            .splitCsv(header: true)
            .map { row ->
                def meta = [ id: row.sample_id ]
                if (row.fastq && row.fastq.trim()) {
                    return [ meta, file(row.fastq.trim(), checkIfExists: true), 'fastq' ]
                } else if (row.bam && row.bam.trim()) {
                    return [ meta, file(row.bam.trim(), checkIfExists: true), 'bam' ]
                } else if (row.summary && row.summary.trim()) {
                    return [ meta, file(row.summary.trim(), checkIfExists: true), 'summary' ]
                } else {
                    error "Row for ${row.sample_id} in ${params.input} has no valid fastq, bam, or summary path specified."
                }
            }
    } else {
        def meta = [ id: input_file.baseName ]
        def type = 'fastq'
        if (input_file.name.endsWith('.bam')) type = 'bam'
        if (input_file.name.contains('sequencing_summary')) type = 'summary'
        ch_inputs = Channel.of([ meta, input_file, type ])
    }

    // Execute Main Workflow
    NF_NANOPLOT ( ch_inputs )
}
