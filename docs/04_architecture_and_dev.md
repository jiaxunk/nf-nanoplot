# Phase 4: Architecture & Core Development - nf-nanoplot

## 1. Modules & Components Built
- [x] **`modules/local/nanoplot.nf`**: DSL2 module wrapping NanoPlot CLI execution for FASTQ, BAM, and ONT `sequencing_summary.txt`.
- [x] **`modules/local/multiqc.nf`**: DSL2 module aggregating `NanoStats.txt` outputs into an interactive MultiQC HTML dashboard.
- [x] **`main.nf`**: Main entrypoint script reading CSV samplesheets or direct file inputs and connecting NanoPlot and MultiQC modules.
- [x] **`nextflow_schema.json`**: JSON parameter schema for EPI2ME UI parameter binding.

## 2. Status & Sign-off
* **Status**: COMPLETED
* **Date**: 2026-07-24
