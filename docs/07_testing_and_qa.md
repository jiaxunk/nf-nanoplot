# Phase 7: Testing, Validation & QA - nf-nanoplot

## 1. Local Test Dataset Inventory (`test_data/`)
- [x] **`test_data/demo.bam`**: BAM alignment file (~69.9 MB).
- [x] **`test_data/sequencing_summary.txt`**: ONT sequencing summary file (~13.5 MB).
- [x] **`test_data/isolates_fastq/barcode01/reads.fastq.gz`**: Nanopore FASTQ file for barcode01 (~151.9 MB).
- [x] **`test_data/isolates_fastq/barcode02/reads.fastq.gz`**: Nanopore FASTQ file for barcode02 (~24.4 MB).

## 2. Configured Samplesheet (`assets/samplesheet.csv`)
```csv
sample_id,fastq,bam,summary
barcode01,test_data/isolates_fastq/barcode01/reads.fastq.gz,,
barcode02,test_data/isolates_fastq/barcode02/reads.fastq.gz,,
demo_bam,,test_data/demo.bam,
ont_summary,,,test_data/sequencing_summary.txt
```

## 3. Test Commands
* Execute full test suite:
  ```bash
  nextflow run main.nf -profile test,docker
  ```
* Test `-resume` capability:
  ```bash
  nextflow run main.nf -profile test,docker -resume
  ```

## 4. Status & Sign-off
* **Status**: TEST DATASET CONFIGURED & READY FOR EXECUTION
* **Date**: 2026-07-24
