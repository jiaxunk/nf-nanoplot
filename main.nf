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
    ch_inputs = Channel.empty()

    // 1. Process CSV sample sheet
    if (params.sample_sheet) {
        def sheet_file = file(params.sample_sheet, checkIfExists: true)
        ch_inputs = Channel.fromPath(sheet_file)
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
                    error "Row for ${row.sample_id} in ${sheet_file} has no valid fastq, bam, or summary path specified."
                }
            }
    }
    // 2. Direct FASTQ input
    else if (params.fastq) {
        def f = file(params.fastq, checkIfExists: true)
        def sample_name = params.sample ?: f.baseName
        ch_inputs = Channel.of([ [ id: sample_name ], f, 'fastq' ])
    }
    // 3. Direct BAM input
    else if (params.bam) {
        def f = file(params.bam, checkIfExists: true)
        def sample_name = params.sample ?: f.baseName
        ch_inputs = Channel.of([ [ id: sample_name ], f, 'bam' ])
    }
    // 4. Direct ONT sequencing_summary.txt input
    else if (params.summary) {
        def f = file(params.summary, checkIfExists: true)
        def sample_name = params.sample ?: f.baseName
        ch_inputs = Channel.of([ [ id: sample_name ], f, 'summary' ])
    }
    // 5. Fallback --input argument (CSV or single file)
    else if (params.input) {
        def f = file(params.input, checkIfExists: true)
        if (f.name.endsWith('.csv')) {
            ch_inputs = Channel.fromPath(f)
                .splitCsv(header: true)
                .map { row ->
                    def meta = [ id: row.sample_id ]
                    if (row.fastq && row.fastq.trim()) {
                        return [ meta, file(row.fastq.trim(), checkIfExists: true), 'fastq' ]
                    } else if (row.bam && row.bam.trim()) {
                        return [ meta, file(row.bam.trim(), checkIfExists: true), 'bam' ]
                    } else if (row.summary && row.summary.trim()) {
                        return [ meta, file(row.summary.trim(), checkIfExists: true), 'summary' ]
                    }
                }
        } else {
            def sample_name = params.sample ?: f.baseName
            def type = 'fastq'
            if (f.name.endsWith('.bam')) type = 'bam'
            if (f.name.contains('sequencing_summary')) type = 'summary'
            ch_inputs = Channel.of([ [ id: sample_name ], f, type ])
        }
    }
    else {
        error "No input specified! Please provide one of '--fastq', '--bam', '--summary', '--sample_sheet', or '--input'."
    }

    // Execute Main Workflow
    NF_NANOPLOT ( ch_inputs )
}
