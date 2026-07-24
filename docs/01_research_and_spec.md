# Phase 1: Research & Requirements Specification - nf-nanoplot

## 1. Project Overview
* **Project Name**: `nf-nanoplot`
* **Objective**: Develop an Oxford Nanopore Technologies (ONT) compatible Nextflow (DSL2) workflow for automated quality control (QC), long-read visualization (using **NanoPlot**), and aggregated summary reporting (using **MultiQC**).
* **Architecture Standard**: Formatted according to the **EPI2ME Labs `wf-template`** (https://github.com/epi2me-labs/wf-template) so it can be seamlessly imported into the ONT **EPI2ME** Desktop application.

## 2. Input Specifications & Compatibility
### Supported Input File Types
1. **FASTQ Files**: Raw or compressed long-read sequence files (`.fastq`, `.fastq.gz`).
2. **BAM Alignment Files**: Aligned long-read files (`.bam`).
3. **ONT Sequencing Summary Files**: `sequencing_summary.txt` produced by MinKNOW / Guppy / Dorado.

### Input Modes (`wf-template` Standard)
* **Samplesheet CSV Input**: `wf-template` compliant CSV schema (`sample_id`, `fastq`, `bam`, `summary`).
* **Direct File / Directory Input**: Command-line flag targeting FASTQ/BAM files or `sequencing_summary.txt`.

## 3. Workflow Architecture & Process Pipeline

```text
               ┌──────────────────────────────┐
               │   Input Schema Validation    │
               │ (wf-template / samplesheet)  │
               └──────────────┬───────────────┘
                              │
             ┌────────────────┴────────────────┐
             ▼                                 ▼
   ┌──────────────────┐               ┌──────────────────┐
   │ NANOPLOT_FASTQ   │               │ NANOPLOT_SUMMARY │
   │   / BAM Module   │               │      Module      │
   └─────────┬────────┘               └────────┬─────────┘
             │                                 │
             └────────────────┬────────────────┘
                              │ (NanoStats.txt / HTML)
                              ▼
                     ┌──────────────────┐
                     │  MULTIQC Module  │
                     └────────┬─────────┘
                              │
                              ▼
               [ Results Directory Deliverables ]
               ├── NanoPlot_per_sample/
               │   ├── <sample>_NanoPlot-report.html
               │   ├── <sample>_NanoStats.txt
               │   └── <sample>_*.png
               └── MultiQC/
                   └── multiqc_report.html
```

## 4. Key Tooling & Deliverables
### Primary Processes
1. **`NANOPLOT`**:
   * Generates summary statistics and quality plots per sample (read length vs quality scatter plots, yield over time, length distribution histograms).
   * Supports input routing for FASTQ, BAM, or ONT `sequencing_summary.txt`.
2. **`MULTIQC`**:
   * Scans NanoPlot outputs (`NanoStats.txt`) and aggregates execution metrics into an interactive single-page MultiQC HTML report.

### Test Dataset Provision
* A dedicated `test_data/` directory will be included in the repository containing small, representative mock files:
  * Minimal FASTQ files (`.fastq.gz`)
  * Minimal BAM files (`.bam`)
  * Sample ONT `sequencing_summary.txt`
  *(Note: Sample data to be selected and added during Phase 7 testing)*

## 5. EPI2ME Integration Requirements
* Maintain parameter schema (`nextflow_schema.json`) adhering to EPI2ME UI requirements.
* Standardized output directory structure (`results/`).
* EPI2ME-compatible telemetry and metadata reporting headers.

## 6. Status & Sign-off
* **Status**: APPROVED & REFINED
* **Specification Version**: 1.1
* **Date**: 2026-07-24
