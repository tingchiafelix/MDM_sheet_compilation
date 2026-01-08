#!/usr/bin/env Rscript

# ---- Fixed paths ----
input_dir  <- "/mnt/MoCha-NGS/active/changtn/mdm_backup"
output_dir <- "/mnt/MoCha-NGS/active/changtn/mdm_backup"

# ---- Patterns (newest by modification time will be used) ----
pattern_file1 <- "^Histo_Mouse_Derived_Models_.*\\.txt$"
pattern_file2 <- "^master_satatus_.*\\.txt$"
pattern_file3 <- "^ActiveNGS_.*\\.txt$"

# ---- Columns ----
col_file1 <- "Concatenate"
col_file2 <- "Concatenated_Sample_ID"
key_col_file3 <- "Concatenate (NGS Filename)"

# Headers to KEEP from File 3 (exact order)
keep_headers <- c(
  "Type",
  "Tumor Model",
  "Sample ID",
  "Implant Site",
  "Implant Host Strain",
  "Concatenate (NGS Filename)",
  "Freeze ID to request",
  "Distribution Group",
  "PASSAGE",
  "DATE Loaded on Sheet",
  "Notes from MoCha",
  "Notes From PDMR"
)

# ---- Outputs ----
stamp <- format(Sys.Date(), "%y%m%d")
out_unique  <- file.path(output_dir, paste0("unique_sample_list_", stamp, ".txt"))
out_request <- file.path(output_dir, paste0("BTB_MDM_sample_request_", stamp, ".txt"))

# ---- Libraries ----
suppressPackageStartupMessages({
  if (!requireNamespace("readr", quietly = TRUE)) {
    stop("Package 'readr' is required. Install it with: install.packages('readr')", call. = FALSE)
  }
  if (!requireNamespace("dplyr", quietly = TRUE)) {
    stop("Package 'dplyr' is required. Install it with: install.packages('dplyr')", call. = FALSE)
  }
})

library(readr)
library(dplyr)

# ---- Helpers ----
assert_dir_exists <- function(dir) {
  if (!dir.exists(dir)) stop(sprintf("Directory does not exist: %s", dir), call. = FALSE)
}

find_newest_file <- function(dir, pattern) {
  files <- list.files(dir, pattern = pattern, full.names = TRUE)
  if (length(files) == 0) stop(sprintf("No files found in '%s' matching %s", dir, pattern), call. = FALSE)
  info <- file.info(files)
  rownames(info)[which.max(info$mtime)]
}

assert_has_cols <- function(df, cols, context) {
  missing <- setdiff(cols, names(df))
  if (length(missing) > 0) {
    stop(
      sprintf(
        "%s is missing required column(s): %s\nAvailable columns: %s",
        context,
        paste(missing, collapse = ", "),
        paste(names(df), collapse = ", ")
      ),
      call. = FALSE
    )
  }
}

# Read ALL columns as character (prevents ID mangling).
# Keep "" as "" by not including "" in na. Treat literal "NA" as NA.
# name_repair="unique_quiet" suppresses: New names: `` -> `...19`
read_txt <- function(path) {
  readr::read_tsv(
    file = path,
    show_col_types = FALSE,
    na = c("NA"),
    col_types = readr::cols(.default = readr::col_character()),
    name_repair = "unique_quiet",
    progress = FALSE,
    guess_max = 100000
  )
}

normalize_key <- function(x) {
  x <- as.character(x)
  x <- trimws(x)
  x <- gsub("\u00A0", " ", x, fixed = TRUE)  # NBSP -> space
  x <- gsub("[[:space:]]+", " ", x)          # collapse whitespace
  tolower(x)
}

# ---- Validate dirs ----
assert_dir_exists(input_dir)
assert_dir_exists(output_dir)

# ---- Pick newest input files ----
file1 <- find_newest_file(input_dir, pattern_file1)
file2 <- find_newest_file(input_dir, pattern_file2)
file3 <- find_newest_file(input_dir, pattern_file3)

# ---- Read inputs ----
df1 <- read_txt(file1)
df2 <- read_txt(file2)
df3 <- read_txt(file3)

# ---- Validate required columns ----
assert_has_cols(df1, col_file1, paste0("Histo_Mouse_Derived_Models (", basename(file1), ")"))
assert_has_cols(df2, col_file2, paste0("master_satatus (", basename(file2), ")"))
assert_has_cols(df3, c(key_col_file3, keep_headers), paste0("ActiveNGS (", basename(file3), ")"))

# ---- Step 1: combined unique list (raw for output; normalized for matching) ----
v1 <- df1[[col_file1]]
v2 <- df2[[col_file2]]

sample_list_raw <- unique(c(v1, v2))
sample_list_raw <- sample_list_raw[!is.na(sample_list_raw) & trimws(sample_list_raw) != ""]
sample_list_norm <- unique(normalize_key(sample_list_raw))
sample_list_norm <- sample_list_norm[!is.na(sample_list_norm) & sample_list_norm != ""]

# Output: unique list
readr::write_tsv(data.frame(sample = sample_list_raw), out_unique, na = "NA")

# ---- Step 2: keep ActiveNGS rows whose key is NOT in the unique list ----
df3_keyed <- df3 %>% mutate(.key_norm = normalize_key(.data[[key_col_file3]]))

request_df <- df3_keyed %>%
  filter(!is.na(.key_norm) & .key_norm != "" & !(.key_norm %in% sample_list_norm)) %>%
  select(all_of(keep_headers))

# Output: request file
readr::write_tsv(request_df, out_request, na = "NA")

# ---- Summary counts only ----
cat(
  paste0(
    "Row in Histo_Mouse_Derived_Models: ", nrow(df1), "\n",
    "Row in master_satatus: ", nrow(df2), "\n",
    "Row in ActiveNGS: ", nrow(df3), "\n",
    "Row in combined unique list: ", length(sample_list_raw), "\n",
    "Row in BTB_MDM_sample_request: ", nrow(request_df), "\n"
  )
)

