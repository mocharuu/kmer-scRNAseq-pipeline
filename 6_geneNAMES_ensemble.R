# ============================================
# Replace Ensembl IDs with HGNC symbols
# Batch process all *_cluster_geneID.csv files
# ============================================

library(biomaRt)
library(readr)
library(dplyr)
library(stringr)

# --------------------------------
# Central parent directory
# --------------------------------
parent_dir <- "/u/scratch/m/mhuang/scripts/output_files_default/plots/"

input_dir  <- file.path(parent_dir, "geneIDs")
output_dir <- file.path(parent_dir, "geneNAMES")

# Create geneNAMES directory if it doesn't exist
if (!dir.exists(output_dir)) {
  dir.create(output_dir, recursive = TRUE)
  cat("Created directory:", output_dir, "\n")
}

# --------------------------------
# Connect to Ensembl
# --------------------------------
ensembl <- useMart("ensembl", dataset = "hsapiens_gene_ensembl")

# --------------------------------
# Find all cluster files
# --------------------------------
files <- list.files(
  input_dir,
  pattern = "_cluster_geneID\\.csv$",
  full.names = TRUE
)

cat("Found", length(files), "cluster files\n\n")

# --------------------------------
# Process each file
# --------------------------------
for (input_file in files) {
  
  cat("Processing:", basename(input_file), "\n")
  
  # Generate matching output filename
  output_file <- file.path(
    output_dir,
    str_replace(basename(input_file), "geneID", "geneNAMES")
  )
  
  # Read CSV (no header)
  df <- read_csv(input_file, col_names = FALSE, show_col_types = FALSE)
  
  # Select first and last columns
  df_clean <- as_tibble(df) %>%
    select(sequence = 1, ensembl_id = ncol(df))
  
  # Clean Ensembl IDs
  df_clean$ensembl_id <- gsub("\\..*", "", df_clean$ensembl_id)
  df_clean$ensembl_id <- gsub("^.*?(ENSG\\d+)", "\\1", df_clean$ensembl_id)
  
  unique_ids <- unique(df_clean$ensembl_id)
  
  if (length(unique_ids) == 0) next
  
  # Query Ensembl
  mapping <- getBM(
    attributes = c("ensembl_gene_id", "hgnc_symbol"),
    filters = "ensembl_gene_id",
    values = unique_ids,
    mart = ensembl
  )
  
  # Join + remove missing symbols
  final <- left_join(df_clean, mapping,
                     by = c("ensembl_id" = "ensembl_gene_id")) %>%
    filter(!is.na(hgnc_symbol) & hgnc_symbol != "")
  
  # Write output
  write_csv(final %>% select(sequence, hgnc_symbol),
            output_file)
  
  cat("Saved:", basename(output_file), "\n\n")
}

cat("All cluster files processed successfully.\n")