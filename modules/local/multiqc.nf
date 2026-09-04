process MULTIQC {
    label 'process_low'
    container 'quay.io/biocontainers/multiqc:1.19--pyhdfd78af_0'

    publishDir "${params.outdir}/MultiQC", mode: params.publish_dir_mode, saveAs: { filename -> filename.equals('versions.yml') ? null : filename }

    input:
    path stats_files

    output:
    path "*multiqc_report.html", emit: report
    path "*_data"              , emit: data
    path "versions.yml"        , emit: versions

    script:
    """
    python3 - << 'PY_EOF'
    import os
    import glob
    import re
    import yaml

    quality_data = {}
    yield_data = {}
    length_data = {}

    stat_files = sorted(glob.glob("*NanoStats*.txt"))

    for fp in stat_files:
        sname = os.path.basename(fp)
        for suffix in ['_NanoStats.txt', '.NanoStats.txt', '_NanoStats', 'NanoStats.txt', '.txt']:
            if sname.endswith(suffix):
                sname = sname[:-len(suffix)]
                break
        if not sname:
            sname = os.path.splitext(os.path.basename(fp))[0]

        stats = {}
        q_counts = {}

        try:
            with open(fp, 'r', encoding='utf-8', errors='ignore') as f:
                for line in f:
                    line_str = line.strip()
                    if not line_str:
                        continue

                    m_reads = re.match(r'^Number of reads:\\s*([\\d,\\.]+)', line_str)
                    if m_reads:
                        stats['num_reads'] = int(float(m_reads.group(1).replace(',', '')))
                        continue

                    m_bases = re.match(r'^Total bases:\\s*([\\d,\\.]+)', line_str)
                    if m_bases:
                        stats['total_bases'] = float(m_bases.group(1).replace(',', ''))
                        continue

                    m_mean_len = re.match(r'^Mean read length:\\s*([\\d,\\.]+)', line_str)
                    if m_mean_len:
                        stats['mean_length'] = float(m_mean_len.group(1).replace(',', ''))
                        continue

                    m_n50 = re.match(r'^Read length N50:\\s*([\\d,\\.]+)', line_str)
                    if m_n50:
                        stats['n50'] = float(m_n50.group(1).replace(',', ''))
                        continue

                    m_q = re.search(r'^>Q(\\d+):\\s*([\\d,]+)', line_str)
                    if m_q:
                        q_val = int(m_q.group(1))
                        q_count = int(m_q.group(2).replace(',', ''))
                        q_counts[q_val] = q_count
                        continue
        except Exception as e:
            print(f"Warning: Could not parse {fp}: {e}")
            continue

        total = stats.get('num_reads', 0)
        q10 = q_counts.get(10, 0)
        q15 = q_counts.get(15, 0)
        q20 = q_counts.get(20, 0)
        q25 = q_counts.get(25, 0)
        q30 = q_counts.get(30, 0)

        quality_data[sname] = {
            '<Q10': max(0, total - q10),
            'Q10-15': max(0, q10 - q15),
            'Q15-20': max(0, q15 - q20),
            'Q20-25': max(0, q20 - q25),
            'Q25-30': max(0, q25 - q30),
            '>Q30': max(0, q30)
        }

        if 'total_bases' in stats:
            yield_data[sname] = {
                'Yield (Mb)': round(stats['total_bases'] / 1e6, 2)
            }

        l_dict = {}
        if 'n50' in stats:
            l_dict['Read length N50 (bp)'] = stats['n50']
        if 'mean_length' in stats:
            l_dict['Mean read length (bp)'] = stats['mean_length']
        if l_dict:
            length_data[sname] = l_dict

    if quality_data:
        quality_yaml = {
            'id': 'nanoplot_reads_by_quality',
            'section_name': 'Reads by Quality',
            'description': 'Distribution of reads across modern quality tiers (<Q10, Q10-15, Q15-20, Q20-25, Q25-30, >Q30).',
            'plot_type': 'bargraph',
            'pconfig': {
                'id': 'nanoplot_reads_by_quality_plot',
                'title': 'Reads by Quality',
                'ylab': 'Number of Reads',
                'cats': {
                    '<Q10': {'name': '<Q10', 'color': '#d9534f'},
                    'Q10-15': {'name': 'Q10-15', 'color': '#f0ad4e'},
                    'Q15-20': {'name': 'Q15-20', 'color': '#f7e35f'},
                    'Q20-25': {'name': 'Q20-25', 'color': '#5cb85c'},
                    'Q25-30': {'name': 'Q25-30', 'color': '#428bca'},
                    '>Q30': {'name': '>Q30', 'color': '#9b59b6'}
                }
            },
            'data': quality_data
        }
        with open('nanoplot_quality_mqc.yaml', 'w') as f:
            yaml.dump(quality_yaml, f, sort_keys=False)

    if yield_data:
        yield_yaml = {
            'id': 'nanoplot_throughput',
            'section_name': 'Throughput & Yield',
            'description': 'Total sequencing yield (in megabases, Mb) per sample.',
            'plot_type': 'bargraph',
            'pconfig': {
                'id': 'nanoplot_throughput_plot',
                'title': 'Throughput & Yield',
                'ylab': 'Yield (Mb)'
            },
            'data': yield_data
        }
        with open('nanoplot_yield_mqc.yaml', 'w') as f:
            yaml.dump(yield_yaml, f, sort_keys=False)

    if length_data:
        length_yaml = {
            'id': 'nanoplot_read_length',
            'section_name': 'Read Lengths & N50',
            'description': 'Read length N50 and mean read length (in base pairs, bp) per sample.',
            'plot_type': 'bargraph',
            'pconfig': {
                'id': 'nanoplot_read_length_plot',
                'title': 'Read Lengths & N50',
                'ylab': 'Length (bp)'
            },
            'data': length_data
        }
        with open('nanoplot_length_mqc.yaml', 'w') as f:
            yaml.dump(length_yaml, f, sort_keys=False)
    PY_EOF

    multiqc .

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        multiqc: \$(multiqc --version | sed -e "s/multiqc, version //g")
    END_VERSIONS
    """
}
