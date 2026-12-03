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
    cat << 'CONFIG_EOF' > multiqc_config.yaml
    report_section_order:
      nanostat:
        order: 1000
      nanoplot_reads_by_quality:
        order: 900
    fn_clean_exts:
      - '_NanoStats.txt'
      - '.NanoStats.txt'
      - '_NanoStats'
      - 'NanoStats.txt'
      - '.txt'
    fn_clean_trim: []
    CONFIG_EOF

    python3 - << 'PY_EOF'
    import os
    import glob
    import re
    import yaml

    quality_data = {}

    stat_files = sorted(glob.glob("*NanoStats*.txt"))

    for fp in stat_files:
        sname = os.path.basename(fp)
        for suffix in ['_NanoStats.txt', '.NanoStats.txt', '_NanoStats', 'NanoStats.txt', '.txt']:
            if sname.endswith(suffix):
                sname = sname[:-len(suffix)]
                break
        if not sname:
            sname = os.path.splitext(os.path.basename(fp))[0]

        num_reads = 0
        q_counts = {}

        try:
            with open(fp, 'r', encoding='utf-8', errors='ignore') as f:
                for line in f:
                    line_str = line.strip()
                    if not line_str:
                        continue

                    m_reads = re.match(r'^Number of reads:\\s*([\\d,\\.]+)', line_str)
                    if m_reads:
                        num_reads = int(float(m_reads.group(1).replace(',', '')))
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

        q10 = q_counts.get(10, 0)
        q15 = q_counts.get(15, 0)
        q20 = q_counts.get(20, 0)
        q25 = q_counts.get(25, 0)
        q30 = q_counts.get(30, 0)

        quality_data[sname] = {
            '<Q10': max(0, num_reads - q10),
            'Q10-15': max(0, q10 - q15),
            'Q15-20': max(0, q15 - q20),
            'Q20-25': max(0, q20 - q25),
            'Q25-30': max(0, q25 - q30),
            '>Q30': max(0, q30)
        }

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
    PY_EOF

    multiqc -c multiqc_config.yaml .

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        multiqc: \$(multiqc --version | sed -e "s/multiqc, version //g")
    END_VERSIONS
    """
}
