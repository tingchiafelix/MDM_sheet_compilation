#!/usr/bin bash

stamp=`date +"%m%d%Y_%H"`

echo "$stamp"

echo "Downloading Frozen_PDA_Histology_Log file"
cp '/Volumes/data/Histology/Archive Databases/Frozen PDA/Frozen PDA Histology Log.xlsx' /Volumes/MoCha-NGS/active/changtn/mdm_backup/Frozen_PDA_Histology_Log_${stamp}.xlsx

echo "Downloading MDM_MoCha_NGS_Dist_Lot_ACTIVE file"
cp '/Users/changtn/OneDrive - National Institutes of Health/Shared Documents/ActiveNGS/MDM_MoCha_NGS_Dist_Lot_ACTIVE.xlsx' /Volumes/MoCha-NGS/active/changtn/mdm_backup/MDM_MoCha_NGS_Dist_Lot_ACTIVE_${stamp}.xlsx

echo "Downloading PDX_sample_tracking_master file"
cp '/Users/changtn/OneDrive - National Institutes of Health/Shared Documents/TrackingFiles_1/MDM_sample_tracking_master.xlsx' /Volumes/MoCha-NGS/active/changtn/mdm_backup/MDM_sample_tracking_master_${stamp}.xlsx

echo "Done!"
