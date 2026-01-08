#!/usr/bin/bash

stamp=`date +"%m%d%Y_%H"`
working_dir="/mnt/MoCha-NGS/active/changtn/mdm_backup"
module load R

echo "Current date: $stamp"

mkdir $working_dir/$stamp
Rscript $working_dir/extract_excel_tabs_to_txt.R --indir $working_dir --outdir $working_dir


Rscript $working_dir/BTB_request_script.R

mv *.txt $working_dir/$stamp/
