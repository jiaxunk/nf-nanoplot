/**
 * Parse input data following wf-template ingress pattern.
 * Handles flexible input: single file, folder, or folder of folders.
 * Supports optional sample sheet for metadata mapping.
 */

/**
 * Parse a sample sheet CSV and return a channel of input tuples.
 * Expected columns: sample_id (or sample, alias, barcode), fastq, bam, summary
 * Paths can be files or directories.
 * Returns: channel of [meta, input_file, input_type]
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
            
            // Helper to resolve path to actual file
            def resolve_path = { path_str ->
                def p = file(path_str.trim(), checkIfExists: true)
                if (p.isFile()) {
                    return p
                } else if (p.isDirectory()) {
                    // Find first matching file in directory
                    def files = p.listFiles().findAll { 
                        it.isFile() && !it.name.startsWith('.') 
                    }
                    if (!files) {
                        error "Directory ${p} for sample ${sample_id} contains no files"
                    }
                    // Prefer FASTQ, then BAM, then summary, else first file
                    return files.find { 
                        it.name.endsWith('.fastq.gz') || 
                        it.name.endsWith('.fastq') || 
                        it.name.endsWith('.fq.gz') || 
                        it.name.endsWith('.fq') 
                    } ?: files.find { 
                        it.name.endsWith('.bam') 
                    } ?: files.find { 
                        it.name.contains('sequencing_summary') 
                    } ?: files[0]
                }
            }
            
            if (row.fastq && row.fastq.trim()) {
                def resolved = resolve_path(row.fastq)
                return [meta, resolved, 'fastq']
            } else if (row.bam && row.bam.trim()) {
                def resolved = resolve_path(row.bam)
                return [meta, resolved, 'bam']
            } else if (row.summary && row.summary.trim()) {
                def resolved = resolve_path(row.summary)
                return [meta, resolved, 'summary']
            } else {
                error "Row for ${sample_id} has no valid fastq, bam, or summary path"
            }
        }
}

/**
 * Determine the input type based on file extension.
 */
def get_input_type(file_obj) {
    if (file_obj.name.endsWith('.bam')) {
        return 'bam'
    } else if (file_obj.name.contains('sequencing_summary')) {
        return 'summary'
    } else {
        return 'fastq'
    }
}

/**
 * Parse a single file input.
 * Returns: [[meta, file, type]]
 */
def parse_single_file(file_obj, sample_override) {
    def base_name = file_obj.baseName
    // Remove common extensions
    base_name = base_name.replaceAll(/(\.fastq|\.fq|\.bam|\.summary)?(.gz)?$/, '')
    
    def sample_name = sample_override ?: base_name
    def input_type = get_input_type(file_obj)
    
    return [[id: sample_name], file_obj, input_type]
}

/**
 * Parse a folder containing files directly.
 * Returns: [[meta, file, type]]
 */
def parse_single_folder(folder_obj, sample_override) {
    def files = folder_obj.listFiles().findAll { 
        it.isFile() && !it.name.startsWith('.') 
    }
    
    if (!files) {
        error "Directory ${folder_obj} contains no files"
    }
    
    // Find the most relevant file (FASTQ > BAM > summary)
    def target = files.find { 
        it.name.endsWith('.fastq.gz') || 
        it.name.endsWith('.fastq') || 
        it.name.endsWith('.fq.gz') || 
        it.name.endsWith('.fq') 
    } ?: files.find { 
        it.name.endsWith('.bam') 
    } ?: files.find { 
        it.name.contains('sequencing_summary') 
    } ?: files[0]
    
    def sample_name = sample_override ?: folder_obj.name
    def input_type = get_input_type(target)
    
    return [[id: sample_name], target, input_type]
}

/**
 * Parse a folder containing subfolders (multiplexed data).
 * Each subfolder is treated as a separate sample.
 * Returns: list of [meta, file, type]
 */
def parse_multiplexed_folder(folder_obj) {
    def subdirs = folder_obj.listFiles().findAll { 
        it.isDirectory() && !it.name.startsWith('.') 
    }
    
    if (!subdirs) {
        error "No subfolders found in ${folder_obj}"
    }
    
    def items = []
    subdirs.each { subdir ->
        def sample_name = subdir.name
        def files = subdir.listFiles().findAll { 
            it.isFile() && !it.name.startsWith('.') 
        }
        
        if (files) {
            // Find the most relevant file (FASTQ > BAM > summary)
            def target = files.find { 
                it.name.endsWith('.fastq.gz') || 
                it.name.endsWith('.fastq') || 
                it.name.endsWith('.fq.gz') || 
                it.name.endsWith('.fq') 
            } ?: files.find { 
                it.name.endsWith('.bam') 
            } ?: files.find { 
                it.name.contains('sequencing_summary') 
            } ?: files[0]
            
            def input_type = get_input_type(target)
            items.add([[id: sample_name], target, input_type])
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
 *
 * Returns: channel of [meta, input_file, input_type]
 */
def ingress_inputs(Map params) {
    // If sample sheet is provided, use it
    if (params.sample_sheet) {
        return sample_sheet_ingress(params.sample_sheet)
    }
    
    // Determine which input to process
    def input_path
    if (params.fastq) {
        input_path = params.fastq
    } else if (params.bam) {
        input_path = params.bam
    } else if (params.summary) {
        input_path = params.summary
    } else {
        error "No valid input specified! Provide at least one of: --fastq, --bam, or --summary"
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
            def items = parse_multiplexed_folder(input_obj)
            return Channel.fromList(items)
        } else if (files) {
            // Folder containing files directly (single sample)
            def item = parse_single_folder(input_obj, sample_override)
            return Channel.fromList([item])
        } else {
            error "Directory ${input_obj} contains no files or subdirectories"
        }
    } else {
        error "Input path ${input_path} is neither a file nor a directory"
    }
}
