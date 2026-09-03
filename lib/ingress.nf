/**
 * Parse input data following wf-template ingress pattern.
 * Handles flexible input: single file, folder, or folder of folders.
 * Supports optional sample sheet for metadata mapping.
 */

/**
 * Helper functions to determine file types.
 */
def is_fastq(file_obj) {
    def name = file_obj.name.toLowerCase()
    return name.endsWith('.fastq.gz') || name.endsWith('.fastq') || 
           name.endsWith('.fq.gz') || name.endsWith('.fq')
}

def is_bam(file_obj) {
    def name = file_obj.name.toLowerCase()
    return name.endsWith('.bam') || name.endsWith('.ubam')
}

def is_summary(file_obj) {
    def name = file_obj.name.toLowerCase()
    return name.contains('sequencing_summary') || name.endsWith('summary.txt')
}

def detect_file_type(file_obj) {
    if (is_fastq(file_obj)) return 'fastq'
    if (is_bam(file_obj)) return 'bam'
    if (is_summary(file_obj)) return 'summary'
    return null
}

/**
 * Parse a sample sheet CSV and return a channel of input tuples.
 * Expected columns: sample_id (or sample, alias, barcode), fastq, bam, summary
 * Paths can be files or directories.
 * Returns: channel of [meta, input_files, input_type]
 */
def sample_sheet_ingress(sample_sheet_path) {
    return Channel.fromPath(sample_sheet_path, checkIfExists: true)
        .splitCsv(header: true, skip: 0)
        .map { row ->
            def sample_id = row.sample_id ?: row.sample ?: row.alias ?: row.barcode
            if (!sample_id) {
                error "Sample sheet row missing sample_id/alias: ${row}"
            }
            
            def meta = [id: sample_id.trim()]
            
            // Helper to resolve path to actual files list
            def resolve_path = { path_str, expected_type ->
                def p = file(path_str.trim(), checkIfExists: true)
                if (p.isFile()) {
                    if (p.size() == 0) {
                        error "Input file ${p} for sample ${sample_id} is empty (0 bytes)"
                    }
                    return [p]
                } else if (p.isDirectory()) {
                    def files = p.listFiles().findAll { 
                        it.isFile() && !it.name.startsWith('.') 
                    }
                    if (!files) {
                        error "Directory ${p} for sample ${sample_id} contains no files"
                    }
                    def matched_files = []
                    if (expected_type == 'fastq') {
                        matched_files = files.findAll { is_fastq(it) }
                    } else if (expected_type == 'bam') {
                        matched_files = files.findAll { is_bam(it) }
                    } else if (expected_type == 'summary') {
                        matched_files = files.findAll { is_summary(it) }
                    }
                    if (!matched_files) {
                        error "Directory ${p} for sample ${sample_id} contains no matching ${expected_type} files"
                    }
                    def empty_files = matched_files.findAll { it.size() == 0 }
                    if (empty_files) {
                        error "Found empty file(s) (0 bytes) in ${p} for sample ${sample_id}: ${empty_files.collect { it.name }.join(', ')}"
                    }
                    return matched_files.sort { it.name }
                }
            }
            
            if (row.fastq && row.fastq.trim()) {
                def resolved = resolve_path(row.fastq, 'fastq')
                return [meta, resolved, 'fastq']
            } else if (row.bam && row.bam.trim()) {
                def resolved = resolve_path(row.bam, 'bam')
                return [meta, resolved, 'bam']
            } else if (row.summary && row.summary.trim()) {
                def resolved = resolve_path(row.summary, 'summary')
                return [meta, resolved, 'summary']
            } else {
                error "Row for ${sample_id} has no valid fastq, bam, or summary path"
            }
        }
}

/**
 * Parse a single file input.
 * Returns: [[meta, [file], type]]
 */
def parse_single_file(file_obj, sample_override) {
    if (file_obj.size() == 0) {
        error "Input file ${file_obj} is empty (0 bytes)"
    }
    def input_type = detect_file_type(file_obj)
    if (!input_type) {
        error "Unsupported file format for ${file_obj}. Supported formats: fastq, bam, summary."
    }
    
    def base_name = file_obj.baseName
    // Remove common extensions
    base_name = base_name.replaceAll(/(\.fastq|\.fq|\.bam|\.ubam|\.summary)?$/, '')
    
    def sample_name = sample_override ?: base_name
    return [[id: sample_name], [file_obj], input_type]
}

/**
 * Parse a folder containing files directly.
 * Returns: [[meta, [files], type]]
 */
def parse_single_folder(folder_obj, sample_override, forced_type = null) {
    def files = folder_obj.listFiles().findAll { 
        it.isFile() && !it.name.startsWith('.') 
    }
    
    if (!files) {
        error "Directory ${folder_obj} contains no files"
    }
    
    def target_files = []
    def input_type = ""

    if (forced_type == 'fastq') {
        target_files = files.findAll { is_fastq(it) }
        input_type = 'fastq'
    } else if (forced_type == 'bam') {
        target_files = files.findAll { is_bam(it) }
        input_type = 'bam'
    } else if (forced_type == 'summary') {
        target_files = files.findAll { is_summary(it) }
        input_type = 'summary'
    } else {
        def fastq_files = files.findAll { is_fastq(it) }
        def bam_files = files.findAll { is_bam(it) }
        def summary_files = files.findAll { is_summary(it) }

        if (fastq_files) {
            target_files = fastq_files
            input_type = 'fastq'
        } else if (bam_files) {
            target_files = bam_files
            input_type = 'bam'
        } else if (summary_files) {
            target_files = summary_files
            input_type = 'summary'
        }
    }

    if (!target_files) {
        error "Directory ${folder_obj} does not contain supported sequencing files (.fastq, .fq, .bam, or sequencing_summary.txt)"
    }

    def empty_files = target_files.findAll { it.size() == 0 }
    if (empty_files) {
        error "Found empty file(s) (0 bytes) in ${folder_obj}: ${empty_files.collect { it.name }.join(', ')}"
    }
    
    def sample_name = sample_override ?: folder_obj.name
    return [[id: sample_name], target_files.sort { it.name }, input_type]
}

/**
 * Parse a folder containing subfolders (multiplexed data).
 * Each subfolder is treated as a separate sample.
 * Returns: list of [meta, [files], type]
 */
def parse_multiplexed_folder(folder_obj, forced_type = null, analyse_unclassified = false, analyse_fail = false) {
    def is_unclass_enabled = (analyse_unclassified as boolean) && analyse_unclassified.toString() != 'false'
    def is_fail_enabled = (analyse_fail as boolean) && analyse_fail.toString() != 'false'

    def subdirs = folder_obj.listFiles().findAll { 
        it.isDirectory() && !it.name.startsWith('.') 
    }
    
    if (!subdirs) {
        error "No subfolders found in ${folder_obj}"
    }
    
    def items = []
    subdirs.sort { it.name }.each { subdir ->
        def sample_name = subdir.name
        def sample_lower = sample_name.toLowerCase()

        if (sample_lower == 'unclassified' && !is_unclass_enabled) {
            log.info "Skipping unclassified reads folder: ${sample_name} (enable with --analyse_unclassified)"
            return
        }

        if ((sample_lower.endsWith('_fail') || sample_lower == 'fail') && !is_fail_enabled) {
            log.info "Skipping failed reads folder: ${sample_name} (enable with --analyse_fail)"
            return
        }

        def files = subdir.listFiles().findAll { 
            it.isFile() && !it.name.startsWith('.') 
        }
        
        if (files) {
            def target_files = []
            def input_type = ""

            if (forced_type == 'fastq') {
                target_files = files.findAll { is_fastq(it) }
                input_type = 'fastq'
            } else if (forced_type == 'bam') {
                target_files = files.findAll { is_bam(it) }
                input_type = 'bam'
            } else if (forced_type == 'summary') {
                target_files = files.findAll { is_summary(it) }
                input_type = 'summary'
            } else {
                def fastq_files = files.findAll { is_fastq(it) }
                def bam_files = files.findAll { is_bam(it) }
                def summary_files = files.findAll { is_summary(it) }

                if (fastq_files) {
                    target_files = fastq_files
                    input_type = 'fastq'
                } else if (bam_files) {
                    target_files = bam_files
                    input_type = 'bam'
                } else if (summary_files) {
                    target_files = summary_files
                    input_type = 'summary'
                }
            }

            if (!target_files) {
                error "Subdirectory ${subdir} does not contain supported sequencing files (.fastq, .fq, .bam, or sequencing_summary.txt)"
            }

            def empty_files = target_files.findAll { it.size() == 0 }
            if (empty_files) {
                error "Found empty file(s) (0 bytes) in ${subdir}: ${empty_files.collect { it.name }.join(', ')}"
            }

            items.add([[id: sample_name], target_files.sort { it.name }, input_type])
        }
    }
    
    if (!items) {
        error "No valid files found in any subfolders of ${folder_obj}"
    }
    
    return items
}

/**
 * Main ingress function that handles flexible input parsing.
 * Supports:
 *  - Single file
 *  - Folder containing files directly
 *  - Folder containing subfolders (multiplexed)
 *  - Optional sample sheet for metadata
 *
 * Parameters:
 *  - fastq: path to FASTQ input (file, folder, or folder of folders)
 *  - bam: path to BAM input (file, folder, or folder of folders)
 *  - summary: path to sequencing_summary.txt input
 *  - sample_sheet: optional CSV with sample mappings
 *  - sample: optional sample name for single sample inputs
 *  - input: generic input path (auto-detect format)
 *
 * Returns: channel of [meta, input_files, input_type]
 */
def ingress_inputs(Map params) {
    // If sample sheet is provided, use it
    if (params.sample_sheet) {
        return sample_sheet_ingress(params.sample_sheet)
    }
    
    // Determine which input to process
    def input_path
    def forced_type = null
    if (params.fastq) {
        input_path = params.fastq
        forced_type = 'fastq'
    } else if (params.bam) {
        input_path = params.bam
        forced_type = 'bam'
    } else if (params.summary) {
        input_path = params.summary
        forced_type = 'summary'
    } else if (params.input) {
        input_path = params.input
    } else {
        error "No valid input specified! Provide at least one of: --fastq, --bam, --summary, or --input"
    }
    
    def input_obj = file(input_path, checkIfExists: true)
    def sample_override = params.sample ?: null
    
    if (input_obj.isFile()) {
        // Single file input
        def item = parse_single_file(input_obj, sample_override)
        return Channel.fromList([item])
    } else if (input_obj.isDirectory()) {
        // Check if folder contains subfolders or files directly
        def subdirs = input_obj.listFiles().findAll { 
            it.isDirectory() && !it.name.startsWith('.') 
        }
        
        def files = input_obj.listFiles().findAll { 
            it.isFile() && !it.name.startsWith('.') 
        }
        
        if (subdirs && subdirs.size() > 0 && files.size() == 0) {
            // Folder of subfolders (multiplexed) - do not allow sample override
            if (sample_override) {
                log.warn "Ignoring --sample parameter for multiplexed input"
            }
            def items = parse_multiplexed_folder(input_obj, forced_type, params.analyse_unclassified, params.analyse_fail)
            return Channel.fromList(items)
        } else if (files) {
            // Folder containing files directly (single sample)
            def item = parse_single_folder(input_obj, sample_override, forced_type)
            return Channel.fromList([item])
        } else {
            error "Directory ${input_obj} contains no files or subdirectories"
        }
    } else {
        error "Input path ${input_path} is neither a file nor a directory"
    }
}
