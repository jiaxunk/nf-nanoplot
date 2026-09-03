# nf-nanoplot

[![EPI2ME Compatible](https://img.shields.io/badge/EPI2ME-compatible-blue?logo=oxfordnanoporetechnologies)](https://github.com/epi2me-labs/wf-template)
[![Nextflow](https://img.shields.io/badge/nextflow%20DSL2-%E2%89%A522.10.0-23aa62.svg)](https://www.nextflow.io/)
[![Docker](https://img.shields.io/badge/containerized-Docker%20%7C%20Singularity-blue.svg)](https://www.docker.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

**`nf-nanoplot`** is a Nextflow (DSL2) workflow engineered for automated long-read quality control (QC) visualization using **[NanoPlot](https://github.com/wdecoster/NanoPlot)** and aggregated summary reporting using **[MultiQC](https://multiqc.info/)**.

Built to the Oxford Nanopore Technologies (ONT) **EPI2ME Labs** workflow standard, it can be run directly from the EPI2ME desktop application GUI or executed in headless high-throughput computing environments via standard Nextflow CLI.

---

## 🌟 Key Features

* **Flexible Ingress Engine**:
  * Single files (`.fastq`, `.fastq.gz`, `.bam`, `sequencing_summary.txt`).
  * Directories of chunked files (e.g. `reads_part1.fastq.gz`, `reads_part2.fastq.gz` ingested into a single sample).
  * Multiplexed folders with subdirectories per barcode (e.g. `barcode01/`, `barcode02/`).
  * CSV sample sheets (`--sample_sheet`).
* **Intelligent Ingress Filtering**: Automatically skips `unclassified/` and `*_fail/` read directories by default, with opt-in CLI flags (`--analyse_unclassified`, `--analyse_fail`).
* **NanoPlot Long-Read QC (`v1.44.1`)**: Produces read-length vs quality scatterplots, bivariate yield distributions, and comprehensive `NanoStats.txt` summaries.
* **Aggregated MultiQC Dashboard**: Consolidates statistics from all samples into a single interactive HTML report.
* **EPI2ME UI Optimization (`--zip_nanoplot`)**: Packages individual sample plots into `NanoPlot_reports.zip` by default, keeping the EPI2ME desktop application "Reports" dropdown clean while providing full access to all sample-level figures.
* **Zero Host Dependencies**: Automatically executed inside containerized environments (Docker / Singularity) with non-root permission handling.

---

## 🚀 Quickstart

### 1. Using Oxford Nanopore EPI2ME Labs (GUI)
1. In the EPI2ME desktop application, navigate to **Import Workflow**.
2. Enter the repository URL: `https://github.com/jiaxunk/nf-nanoplot`.
3. Select your input directory or file in the GUI form.
4. Click **Run Workflow**. The consolidated QC report will be automatically displayed upon completion.

### 2. Using Nextflow CLI

#### A. Single Sample or Directory
```bash
# Run on a FASTQ file or folder of chunked FASTQs
nextflow run jiaxunk/nf-nanoplot --fastq path/to/reads/ -profile standard

# Run on a BAM alignment file
nextflow run jiaxunk/nf-nanoplot --bam path/to/sample.bam -profile standard

# Run on a sequencing summary file
nextflow run jiaxunk/nf-nanoplot --summary path/to/sequencing_summary.txt -profile standard
```

#### B. Multiplexed Run (Folder of Barcodes)
```bash
# Automatically processes all barcode folders, skipping unclassified and fail folders
nextflow run jiaxunk/nf-nanoplot --fastq path/to/multiplex_run/ -profile standard

# Include unclassified and failed read folders
nextflow run jiaxunk/nf-nanoplot --fastq path/to/multiplex_run/ --analyse_unclassified --analyse_fail -profile standard
```

#### C. Sample Sheet Input
```bash
nextflow run jiaxunk/nf-nanoplot --sample_sheet assets/samplesheet.csv -profile standard
```

---

## ⚙️ Parameters & Options

### Input Options
| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `--fastq` | `string` | `null` | Path to FASTQ file (`.fastq`, `.fastq.gz`, `.fq.gz`) or folder of FASTQ chunks. |
| `--bam` | `string` | `null` | Path to BAM alignment file (`.bam`) or directory of BAM files. |
| `--summary` | `string` | `null` | Path to ONT `sequencing_summary.txt` file or folder containing summary file. |
| `--sample_sheet` | `string` | `null` | Path to CSV sample sheet mapping sample aliases to input files. |
| `--analyse_unclassified` | `boolean` | `false` | When analyzing multiplexed folders, include `unclassified` reads. |
| `--analyse_fail` | `boolean` | `false` | When analyzing multiplexed folders, include failed read directories (`*_fail`). |

### Sample Options
| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `--sample` | `string` | `null` | Custom sample alias override when providing a single-sample input. |

### Output Options
| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `--outdir` | `string` | `"results"` | Output directory for published reports and stats. |
| `--zip_nanoplot` | `boolean` | `true` | Compress per-sample NanoPlot HTMLs and PNGs into a ZIP archive to unclutter report menus. |

---

## 📁 Output Structure

When run with default settings (`--zip_nanoplot true`):
```text
results/
├── MultiQC/
│   ├── multiqc_report.html         # Consolidated interactive QC dashboard
│   └── multiqc_data/               # Aggregated MultiQC JSON and metrics
├── NanoPlot_reports.zip            # Archive containing all per-sample HTML reports, plots, and NanoStats.txt
└── pipeline_info/                  # Nextflow execution timeline, DAG, and trace metrics
```

*(If run with `--zip_nanoplot false`, individual sample folders with uncompressed HTMLs and PNGs will be published directly under `results/NanoPlot/`).*

---

## 📋 Sample Sheet Format

When using `--sample_sheet`, provide a standard CSV with the following header layout:

```csv
sample_id,fastq,bam,summary
sample_01,/data/sample_01.fastq.gz,,
sample_02,,/data/sample_02.bam,
sample_03,,,/data/sequencing_summary.txt
```

---

## 👥 Authors & Maintainers

* **Author**: `jiaxunk` ([@jiaxunk](https://github.com/jiaxunk))
* **Repository**: [https://github.com/jiaxunk/nf-nanoplot](https://github.com/jiaxunk/nf-nanoplot)

---

## 🤖 Disclaimer & Acknowledgements

This workflow was developed and maintained through human-in-the-loop AI pair programming using **Google Antigravity**.

* **Validation**: All modules, schema configurations, and ingress pathways are tested and verified against Oxford Nanopore sequencing datasets.
* **Disclaimer**: This pipeline is provided "as is" under the MIT license without warranty of any kind. Users are encouraged to validate results and QC thresholds for their specific experimental setups.

---

## 📄 License
This project is licensed under the [MIT License](LICENSE).

