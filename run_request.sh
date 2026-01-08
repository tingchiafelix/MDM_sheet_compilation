#!/usr/bin/bash

################################################################################
# MDM Backup Sample Request Workflow Orchestrator
################################################################################
#
# PURPOSE:
#   This script automates the complete workflow for:
#   1. Extracting data from Excel workbooks
#   2. Generating BTB (Bio Trust Bank) sample request files
#   3. Organizing outputs in a timestamped directory
#
# USAGE:
#   bash run_request.sh
#
# PREREQUISITES:
#   - R and Rscript must be available (loaded via module system)
#   - Required R packages: readxl, dplyr, stringr, lubridate, readr
#   - Excel input files must exist in the working directory
#   - Both R scripts must be in the same directory as this script
#
# OUTPUT:
#   - Creates timestamped directory: MMDDYYYY_HH (e.g., 01082025_14)
#   - Contains all extracted .txt files and generated request files
#
# NOTES:
#   - Script must be run from the working directory or with full paths
#   - Ensure write permissions on the working directory
#   - Check that Excel files follow naming conventions before running
#
################################################################################

# ---- SETUP ----
# Generate timestamp in MMDDYYYY_HH format (e.g., 01082025_14)
# Used to create unique output directories for each run
stamp=`date +"%m%d%Y_%H"`

# Define working directory where scripts and Excel files are located
working_dir="/mnt/MoCha-NGS/active/changtn/mdm_backup"

# Load R module from the HPC environment
# Required to access Rscript command
module load R

# ---- LOGGING ----
# Print current date and time for run tracking
echo "==============================================="
echo "MDM Sample Request Workflow Started"
echo "Current date/time: $stamp"
echo "Working directory: $working_dir"
echo "==============================================="

# ---- CREATE OUTPUT DIRECTORY ----
# Create timestamped directory to organize outputs
# All .txt files will be moved here at the end
mkdir $working_dir/$stamp
echo "Created output directory: $working_dir/$stamp"
echo ""

# ---- STEP 1: EXTRACT EXCEL SHEETS TO .TXT FILES ----
echo "--- Step 1: Extracting Excel sheets to TAB-DELIMITED .txt files ---"
echo "Running: extract_excel_tabs_to_txt.R"
echo "Input directory: $working_dir"
echo ""

# Extract the three Excel sheets:
#   - Frozen_PDA_Histology_Log (Mouse Derived Models sheet)
#   - MDM_sample_tracking_master (master status sheet)
#   - MDM_MoCha_NGS_Dist_Lot_ACTIVE (ActiveNGS sheet)
#
# Output files created in current directory:
#   - Histo_Mouse_Derived_Models_YYYYMMDD.txt
#   - master_satatus_YYYYMMDD.txt
#   - ActiveNGS_YYYYMMDD.txt
Rscript $working_dir/extract_excel_tabs_to_txt.R --indir $working_dir --outdir $working_dir

echo "Step 1 complete. .txt files created in current directory."
echo ""

# ---- STEP 2: GENERATE BTB SAMPLE REQUEST FILES ----
echo "--- Step 2: Generating BTB sample request files ---"
echo "Running: BTB_request_script.R"
echo ""

# Process extracted .txt files to generate:
#   1. unique_sample_list_YYMMDD.txt - All unique samples from Histo and master files
#   2. BTB_MDM_sample_request_YYMMDD.txt - Samples from ActiveNGS NOT in unique list
#
# This script:
#   - Reads the three .txt files extracted in Step 1
#   - Combines samples from Histo and master files
#   - Identifies samples in ActiveNGS that need to be requested
#   - Normalizes sample IDs for accurate matching (trim, lowercase, etc.)
#   - Outputs tab-delimited request file with specific columns
Rscript $working_dir/BTB_request_script.R

echo "Step 2 complete. Request files generated."
echo ""

# ---- STEP 3: ORGANIZE OUTPUTS ----
echo "--- Step 3: Organizing output files ---"

# Move all generated .txt files to the timestamped directory
# This includes outputs from both Step 1 and Step 2
# Pattern: *.txt matches all tab-delimited text files
mv *.txt $working_dir/$stamp/

echo "All .txt files moved to: $working_dir/$stamp/"
echo ""

# ---- COMPLETION ----
echo "==============================================="
echo "MDM Sample Request Workflow Complete!"
echo "Output directory: $working_dir/$stamp/"
echo "==============================================="
echo ""
echo "Generated files:"
echo "  - Histo_Mouse_Derived_Models_YYYYMMDD.txt"
echo "  - master_satatus_YYYYMMDD.txt"
echo "  - ActiveNGS_YYYYMMDD.txt"
echo "  - unique_sample_list_YYMMDD.txt"
echo "  - BTB_MDM_sample_request_YYMMDD.txt"
echo ""
echo "Note: Check the request file (BTB_MDM_sample_request_*.txt) for"
echo "samples that need to be requested from the Bio Trust Bank."
echo "=============================================================="
