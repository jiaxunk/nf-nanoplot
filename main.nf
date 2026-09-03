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
include { NANOPLOT     } from './modules/local/nanoplot'
include { MULTIQC      } from './modules/local/multiqc'
include { ZIP_NANOPLOT } from './modules/local/zip_nanoplot'

// Include ingress module
include { ingress_inputs } from './lib/ingress'

workflow NF_NANOPLOT {
    take:
    ch_input // channel: [ val(meta), path(file), val(type) ]

    main:
    // Run NanoPlot QC per sample
    NANOPLOT ( ch_input )

    // Collect stats outputs across all samples and pass to MultiQC
    ch_stats = NANOPLOT.out.stats.map { meta, stats -> stats }.collect()
    MULTIQC ( ch_stats )

    // Optionally package NanoPlot outputs into a single zip archive
    if (params.zip_nanoplot as boolean && params.zip_nanoplot.toString() != 'false') {
        ch_nanoplot_files = NANOPLOT.out.all_files
            .map { meta, files -> files }
            .flatten()
            .collect()
        ZIP_NANOPLOT ( ch_nanoplot_files )
    }
}

workflow {
    ch_inputs = ingress_inputs(params)
    NF_NANOPLOT ( ch_inputs )
}
