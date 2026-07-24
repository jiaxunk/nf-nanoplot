# `nf-nanoplot`

[![EPI2ME Compatible](https://img.shields.io/badge/EPI2ME-compatible-blue)](https://github.com/epi2me-labs/wf-template)
[![Nextflow](https://img.shields.io/badge/nextflow%20DSL2-%E2%89%A522.10.0-23aa62.svg)](https://www.nextflow.io/)

A Nextflow (DSL2) workflow for automated long-read quality control (QC) visualization using **NanoPlot** and aggregated summary reporting using **MultiQC**. Built using the [epi2me-labs/wf-template](https://github.com/epi2me-labs/wf-template) standard for seamless integration with Oxford Nanopore's **EPI2ME** desktop application.

---

## Features
- **Flexible Input Support**: Accepts FASTQ files (`.fastq`, `.fastq.gz`), BAM alignments (`.bam`), or ONT `sequencing_summary.txt` files via CSV samplesheet or command line flags.
- **NanoPlot Long-Read QC**: Produces HTML reports, summary stats, and scatter/histogram plots per sample.
- **MultiQC Aggregation**: Combines all sample statistics into a unified HTML dashboard.
- **Containerized & Reproducible**: Fully supports Docker, Singularity, and Conda.

---

## Quickstart

1. **Install Nextflow** (`>=22.10.0`) and **Docker** / **Singularity**.

2. **Run Pipeline**:
   ```bash
   nextflow run main.nf --input assets/samplesheet.csv -profile docker
   ```

---

## Inputs & Outputs

### Input Samplesheet (`samplesheet.csv`)
```csv
sample_id,fastq,bam,summary
sample1,data/sample1.fastq.gz,,
sample2,,data/sample2.bam,
sample3,,,data/sequencing_summary.txt
```

### Outputs (`results/`)
```text
results/
├── NanoPlot/
│   ├── sample1_NanoPlot-report.html
│   ├── sample1_NanoStats.txt
│   └── sample1_*.png
└── MultiQC/
    └── multiqc_report.html
```

---

## License
Distributed under the MIT License.
