process ZIP_NANOPLOT {
    label 'process_low'
    container 'quay.io/biocontainers/nanoplot:1.44.1--pyhdfd78af_0'

    publishDir "${params.outdir}", mode: params.publish_dir_mode

    input:
    path "nanoplot_files/*"

    output:
    path "NanoPlot_reports.zip", emit: zip

    script:
    """
    python3 -c "
import os
import zipfile

with zipfile.ZipFile('NanoPlot_reports.zip', 'w', zipfile.ZIP_DEFLATED) as zipf:
    for root, dirs, files in os.walk('nanoplot_files'):
        for file in sorted(files):
            full_path = os.path.join(root, file)
            zipf.write(full_path, arcname=file)
"
    """
}
