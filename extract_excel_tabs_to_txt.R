#!/usr/bin/Rscript
#
# Extract Specific Sheets from Excel Workbooks to TAB-DELIMITED .txt Files
#
# Usage:
#   Rscript extract_excel_tabs_to_txt.R
#   Rscript extract_excel_tabs_to_txt.R --indir /path/to/input
#   Rscript extract_excel_tabs_to_txt.R --indir . --outdir extracted
#
# This script:
#   1. Finds the newest Excel file matching each prefix pattern
#   2. Extracts the specified sheet from each workbook
#   3. Cleans data: removes blank rows, trims whitespace
#   4. Writes cleaned tables to TAB-DELIMITED .txt files
#
# Dependencies: readxl, dplyr, stringr
#

# ==============================================================================
# CONFIGURATION
# ==============================================================================

# Generate timestamp in YYYYMMDD format
timestamp <- format(Sys.Date(), "%Y%m%d")

# Define extraction configuration: file_prefix, sheet_name, output_filename
config <- list(
  list(
    file_prefix = "Frozen_PDA_Histology_Log_",
    sheet_name = "Mouse Derived Models",
    output_filename = sprintf("Histo_Mouse_Derived_Models_%s.txt", timestamp)
  ),
  list(
    file_prefix = "MDM_sample_tracking_master_",
    sheet_name = "master status",
    output_filename = sprintf("master_satatus_%s.txt", timestamp)
  ),
  list(
    file_prefix = "MDM_MoCha_NGS_Dist_Lot_ACTIVE_",
    sheet_name = "ActiveNGS",
    output_filename = sprintf("ActiveNGS_%s.txt", timestamp)
  )
)

# ==============================================================================
# DEPENDENCY CHECKS
# ==============================================================================

check_dependencies <- function() {
  required_packages <- c("readxl", "dplyr", "stringr","lubridate")
  missing_packages <- c()

  for (pkg in required_packages) {
    if (!requireNamespace(pkg, quietly = TRUE)) {
      missing_packages <- c(missing_packages, pkg)
    }
  }

  if (length(missing_packages) > 0) {
    cat("ERROR: Missing required packages:\n")
    for (pkg in missing_packages) {
      cat(sprintf("  - %s\n", pkg))
    }
    cat("\nInstall with:\n")
    cat(sprintf("  install.packages(c(%s))\n",
                paste(sprintf('"%s"', missing_packages), collapse = ", ")))
    stop("Required packages not installed.")
  }
  # Load libraries
  library(readxl)
  library(dplyr)
  library(stringr)
  library(lubridate)

  message("All dependencies satisfied.")
}

# ==============================================================================
# HELPER FUNCTIONS
# ==============================================================================

#' Find the latest (most recently modified) Excel file matching a prefix
#'
#' @param prefix Character string; the file prefix to search for
#' @param ext Character string; file extension (default: "xlsx")
#' @param indir Character string; directory to search in (default: ".")
#'
#' @return Character string; full path to the newest matching file.
#'         Stops with error if no matches found.
find_latest_file <- function(prefix, ext = "xlsx", indir = ".") {
  pattern <- sprintf("%s*.%s", prefix, ext)
  files <- Sys.glob(file.path(indir, pattern))

  if (length(files) == 0) {
    stop(sprintf(
      "No files found matching pattern: %s in directory '%s'\n  Expected: %s*.%s",
      pattern, indir, prefix, ext
    ))
  }

  # Get modification times and sort by mtime (descending)
  file_info <- file.info(files)
  file_info$path <- rownames(file_info)
  file_info <- file_info[order(file_info$mtime, decreasing = TRUE), ]

  latest <- file_info$path[1]
  message(sprintf("  Found file: %s (modified: %s)", basename(latest), file_info$mtime[1]))
  return(latest)
}

#' Read and clean an Excel sheet
#'
#' @param path Character string; full path to Excel file
#' @param sheet Character string; sheet name to read
#'
#' @return Data frame; cleaned data with blank rows removed and whitespace trimmed
read_and_clean_excel <- function(path, sheet) {
  message(sprintf("  Reading sheet '%s'...", sheet))

  # Special handling: skip first 2 rows for ActiveNGS sheet
  skip_rows <- if (sheet == "ActiveNGS") 2 else 0

  # Read the sheet
  df <- readxl::read_excel(path, sheet = sheet, skip = skip_rows, col_names = TRUE)
  rows_before <- nrow(df)

  # Robust date parsing for all date columns
  date_cols <- c(
    "Sample Receipt Date",
    "Date in OCT",
    "Date Hand Macro/ LCM",
    "Date sent for Extraction",
    "Date Scanned"
  )

  for (col in date_cols) {
    if (col %in% names(df)) {
      df[[col]] <- suppressWarnings(
        tryCatch(
          lubridate::parse_date_time(df[[col]], orders = c("mdy", "ymd", "dmy"), quiet = TRUE),
          error = function(e) {
            df[[col]]  # Keep original values if parsing fails
          }
        )
      )
    }
  }

  # Trim whitespace in all character columns
  df <- df %>%
    dplyr::mutate(dplyr::across(
      dplyr::where(is.character),
      ~stringr::str_trim(.)
    ))

  # Remove rows where all values are NA or empty string
  df <- df %>%
  dplyr::mutate(dplyr::across(dplyr::everything(), as.character)) %>%
  dplyr::mutate(dplyr::across(dplyr::everything(), ~ trimws(.))) %>%
  dplyr::filter(!dplyr::if_all(dplyr::everything(), ~ is.na(.) | . == ""))


  rows_after <- nrow(df)
  message(sprintf("  Cleaned: %d rows → %d rows, %d columns", rows_before, rows_after, ncol(df)))

  if (rows_after == 0) {
    warning(sprintf("Sheet '%s' is empty after cleaning.", sheet))
  }

  return(df)
}

#' Clean column names by removing trailing dots and numbers (e.g., "...2" → "")
#'
#' @param df Data frame with potentially messy column names
#'
#' @return Data frame with cleaned column names
clean_column_names <- function(df) {
  names(df) <- stringr::str_replace_all(names(df), "\\.+\\d+$", "")
  return(df)
}
#' Keep only columns A through T (columns 1-20)
#'
#' @param df Data frame to filter
#'
#' @return Data frame with only columns 1-20
keep_columns_A_to_T <- function(df) {
  if (ncol(df) > 20) {
    df <- df[, 1:20]
  }
  return(df)
}
#' Write data frame to TAB-DELIMITED .txt file
#'
#' @param df Data frame to write
#' @param out_path Character string; output file path
write_txt <- function(df, out_path) {
  write.table(
    df,
    file = out_path,
    sep = "\t",
    row.names = FALSE,
    quote = FALSE,
    na = ""
  )
  message(sprintf("  Wrote: %s (%d rows)", basename(out_path), nrow(df)))
}

# ==============================================================================
# PARSE COMMAND-LINE ARGUMENTS
# ==============================================================================

parse_args <- function() {
  args <- commandArgs(trailingOnly = TRUE)

  # Default values
  params <- list(
    indir = ".",
    outdir = "extracted"
  )

  # Parse named arguments
  i <- 1
  while (i <= length(args)) {
    if (args[i] == "--indir" && i < length(args)) {
      params$indir <- args[i + 1]
      i <- i + 2
    } else if (args[i] == "--outdir" && i < length(args)) {
      params$outdir <- args[i + 1]
      i <- i + 2
    } else {
      i <- i + 1
    }
  }

  return(params)
}

# ==============================================================================
# MAIN EXECUTION
# ==============================================================================

main <- function() {
  check_dependencies()

  # Parse command-line arguments
  params <- parse_args()
  indir <- params$indir
  outdir <- params$outdir

  message("")
  message("=== Extract Excel Tabs to TAB-DELIMITED .txt ===")
  message(sprintf("Input directory: %s", indir))
  message(sprintf("Output directory: %s", outdir))
  message("")

  # Create output directory if it doesn't exist
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE, showWarnings = FALSE)
    message(sprintf("Created output directory: %s", outdir))
    message("")
  }

  # Process each configuration entry
  num_configs <- length(config)
  for (i in seq_len(num_configs)) {
    cfg <- config[[i]]
    prefix <- cfg$file_prefix
    sheet <- cfg$sheet_name
    output_filename <- cfg$output_filename

    message(sprintf("[%d/%d] Processing: %s", i, num_configs, prefix))

    tryCatch({
      # Find latest matching file
      file_path <- find_latest_file(prefix, ext = "xlsx", indir = indir)

      # Read and clean
      df <- read_and_clean_excel(file_path, sheet)

      # Clean column names for ActiveNGS sheet
      if (sheet == "ActiveNGS") {
        df <- clean_column_names(df)
        # Keep only columns A-T for ActiveNGS sheet
        df <- keep_columns_A_to_T(df)
      }

      # Write output
      out_path <- file.path(outdir, output_filename)
      write_txt(df, out_path)

      message("")

    }, error = function(e) {
      message(sprintf("ERROR: %s\n", conditionMessage(e)))
    })
  }

  message("=== Complete ===")
}

# Run main function
if (!interactive()) {
  main()
}
