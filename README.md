# MDM Backup - Excel Data Extraction & Sample Request Processing

## Overview

This suite of scripts automates the extraction of data from Excel workbooks and generates BTB (Bio Trust Bank) sample request files. The workflow processes three Excel sheets and combines their data to identify unique samples and generate a list of samples that need to be requested from the freeze bank.

**Working Directory:** `/mnt/MoCha-NGS/active/changtn/mdm_backup`

---

## Scripts

### 1. **extract_excel_tabs_to_txt.R**
Extracts specific sheets from Excel workbooks and converts them to tab-delimited `.txt` files.

#### What it does:
- Searches for the **newest** Excel file matching each specified prefix pattern
- Extracts specified sheets from the workbooks
- Cleans data:
  - Removes blank rows
  - Trims whitespace from character columns
  - Parses date columns (with intelligent date format recognition)
  - Removes trailing dots and numbers from column names
  - Keeps only columns A–T (columns 1–20) for the ActiveNGS sheet
- Outputs cleaned data as **tab-delimited `.txt` files** with timestamps

#### Usage:
```bash
Rscript extract_excel_tabs_to_txt.R
Rscript extract_excel_tabs_to_txt.R --indir /path/to/input
Rscript extract_excel_tabs_to_txt.R --indir . --outdir extracted
```

#### Input Files (Excel workbooks):
The script searches for the newest file matching each prefix:
| Prefix | Sheet Name | Output File |
|--------|-----------|-------------|
| `Frozen_PDA_Histology_Log_` | Mouse Derived Models | `Histo_Mouse_Derived_Models_YYYYMMDD.txt` |
| `MDM_sample_tracking_master_` | master status | `master_satatus_YYYYMMDD.txt` |
| `MDM_MoCha_NGS_Dist_Lot_ACTIVE_` | ActiveNGS | `ActiveNGS_YYYYMMDD.txt` |

#### Dependencies:
- `readxl` – Read Excel files
- `dplyr` – Data manipulation
- `stringr` – String operations
- `lubridate` – Date parsing

#### Date Columns Parsed:
- Sample Receipt Date
- Date in OCT
- Date Hand Macro/LCM
- Date sent for Extraction
- Date Scanned

---

### 2. **BTB_request_script.R**
Combines extracted data and generates a sample request list for the Bio Trust Bank.

#### What it does:
- **Reads** the three extracted `.txt` files (looks for the newest versions)
- **Creates unique sample list** by combining:
  - `Concatenate` column from `Histo_Mouse_Derived_Models_YYYYMMDD.txt`
  - `Concatenated_Sample_ID` column from `master_satatus_YYYYMMDD.txt`
- **Generates request file** by filtering the `ActiveNGS` sheet:
  - Keeps only rows whose `Concatenate (NGS Filename)` is **NOT** in the unique list
  - Selects specific columns for the request
- **Outputs two files:**
  - `unique_sample_list_YYMMDD.txt` – All unique samples already available
  - `BTB_MDM_sample_request_YYMMDD.txt` – Samples that need to be requested

#### Key Features:
- **Robust key matching**: Normalizes sample IDs (trims whitespace, converts to lowercase, collapses multiple spaces, handles non-breaking spaces)
- **All data as characters**: Prevents ID mangling (e.g., leading zeros)
- **Column validation**: Checks for required columns and provides helpful error messages

#### Output Files:
| File | Contents |
|------|----------|
| `unique_sample_list_YYMMDD.txt` | One column: `sample` (all samples found in first two files) |
| `BTB_MDM_sample_request_YYMMDD.txt` | Samples from ActiveNGS NOT in the unique list, with these columns:<br>- Type<br>- Tumor Model<br>- Sample ID<br>- Implant Site<br>- Implant Host Strain<br>- Concatenate (NGS Filename)<br>- Freeze ID to request<br>- Distribution Group<br>- PASSAGE<br>- DATE Loaded on Sheet<br>- Notes from MoCha<br>- Notes From PDMR |

#### Dependencies:
- `readr` – Read/write TSV files
- `dplyr` – Data manipulation

---

### 3. **run_request.sh**
Bash script that orchestrates the entire workflow.

#### What it does:
1. **Generates timestamp** in `MMDDYYYY_HH` format
2. **Loads R module** (assumes module system available)
3. **Creates timestamped directory** for outputs
4. **Runs extract_excel_tabs_to_txt.R** to extract Excel sheets → `.txt` files
5. **Runs BTB_request_script.R** to process and combine data
6. **Moves all output `.txt` files** to the timestamped directory

#### Usage:
```bash
bash run_request.sh
```

#### Output Structure:
```
/mnt/MoCha-NGS/active/changtn/mdm_backup/
├── MMDDYYYY_HH/  (timestamped directory)
│   ├── Histo_Mouse_Derived_Models_YYYYMMDD.txt
│   ├── master_satatus_YYYYMMDD.txt
│   ├── ActiveNGS_YYYYMMDD.txt
│   ├── unique_sample_list_YYMMDD.txt
│   └── BTB_MDM_sample_request_YYMMDD.txt
└── (other files)
```

---

## Workflow

### Step-by-Step Process:

```
1. Excel Workbooks (in working directory)
   ↓
2. extract_excel_tabs_to_txt.R
   ├─→ Histo_Mouse_Derived_Models_YYYYMMDD.txt
   ├─→ master_satatus_YYYYMMDD.txt
   └─→ ActiveNGS_YYYYMMDD.txt
   ↓
3. BTB_request_script.R
   ├─→ unique_sample_list_YYMMDD.txt
   └─→ BTB_MDM_sample_request_YYMMDD.txt
   ↓
4. run_request.sh (orchestrates above + archiving)
   └─→ Moves all outputs to timestamped directory
```

---

## Quick Start

### Run the entire workflow:
```bash
cd /mnt/MoCha-NGS/active/changtn/mdm_backup
bash run_request.sh
```

### Run individual scripts:

**Extract Excel sheets only:**
```bash
cd /mnt/MoCha-NGS/active/changtn/mdm_backup
Rscript extract_excel_tabs_to_txt.R
```

**Generate sample request (requires extracted `.txt` files):**
```bash
cd /mnt/MoCha-NGS/active/changtn/mdm_backup
Rscript BTB_request_script.R
```

---

## Troubleshooting

### Error: "No files found matching pattern"
**Cause:** The required Excel file is not in the input directory.
**Solution:**
1. Check that Excel files exist in `/mnt/MoCha-NGS/active/changtn/mdm_backup`
2. Verify file names match the expected prefixes:
   - `Frozen_PDA_Histology_Log_*.xlsx`
   - `MDM_sample_tracking_master_*.xlsx`
   - `MDM_MoCha_NGS_Dist_Lot_ACTIVE_*.xlsx`

### Error: "Missing required packages"
**Cause:** R packages not installed.
**Solution:**
```r
# For extract_excel_tabs_to_txt.R:
install.packages(c("readxl", "dplyr", "stringr", "lubridate"))

# For BTB_request_script.R:
install.packages(c("readr", "dplyr"))
```

### Error: "Directory does not exist"
**Cause:** Output directory missing.
**Solution:**
- `extract_excel_tabs_to_txt.R` will automatically create the output directory
- Ensure `/mnt/MoCha-NGS/active/changtn/mdm_backup` exists and you have write permissions

### Error: "Missing required column(s)"
**Cause:** Excel sheet doesn't contain expected column name.
**Solution:**
1. Check the Excel file in the specified directory
2. Verify the sheet name matches exactly (case-sensitive):
   - "Mouse Derived Models" (for Frozen_PDA_Histology_Log)
   - "master status" (for MDM_sample_tracking_master)
   - "ActiveNGS" (for MDM_MoCha_NGS_Dist_Lot_ACTIVE)
3. Verify the required column names exist in each sheet
4. Check script output for list of available columns in the file

### Error: "R command not found"
**Cause:** R module not loaded.
**Solution:**
```bash
module load R
Rscript script_name.R
```

### Files not moving to timestamped directory
**Cause:** `*.txt` files not found in working directory after script execution.
**Solution:**
1. Check that `extract_excel_tabs_to_txt.R` ran successfully
2. Verify `.txt` files were created in the current directory (not a subdirectory)
3. Run `ls -la *.txt` to confirm output files exist

### Unexpected sample counts in request file
**Cause:** Sample ID normalization may differ from expected matching.
**Solution:**
- The script normalizes keys by:
  - Trimming whitespace
  - Converting to lowercase
  - Collapsing multiple spaces into one
  - Replacing non-breaking spaces with regular spaces
- If samples are not matching as expected, review the `unique_sample_list_*.txt` and `BTB_MDM_sample_request_*.txt` files to identify discrepancies

---

## File Structure

Expected layout in `/mnt/MoCha-NGS/active/changtn/mdm_backup`:
```
mdm_backup/
├── extract_excel_tabs_to_txt.R       (Script 1: Extract Excel sheets)
├── BTB_request_script.R              (Script 2: Generate requests)
├── run_request.sh                    (Script 3: Orchestrator)
├── Frozen_PDA_Histology_Log_*.xlsx   (Input: Excel workbook)
├── MDM_sample_tracking_master_*.xlsx (Input: Excel workbook)
├── MDM_MoCha_NGS_Dist_Lot_ACTIVE_*.xlsx (Input: Excel workbook)
├── MMDDYYYY_HH/                      (Output directory, timestamped)
│   ├── *.txt files
│   └── ...
└── (other files)
```

---

## Notes

- **Newest file selection**: If multiple Excel files with the same prefix exist, the script uses the **most recently modified** one
- **Timestamp formats**:
  - `extract_excel_tabs_to_txt.R`: `YYYYMMDD` (e.g., `20250108`)
  - `BTB_request_script.R`: `YYMMDD` (e.g., `250108`)
  - `run_request.sh`: `MMDDYYYY_HH` (e.g., `01082025_14`)
- **Data preservation**: All data is read as character type to prevent ID corruption (e.g., leading zeros)
- **Tab-delimited format**: Output files use tabs as separators for compatibility with data analysis tools
- **Empty string handling**: Empty strings (`""`) are preserved and not treated as `NA`

---

## Questions or Issues?

Check the troubleshooting section above. If problems persist:
1. Review script console output for specific error messages
2. Verify input file names and sheet names match exactly
3. Check that all R dependencies are installed
4. Ensure write permissions on the working directory
