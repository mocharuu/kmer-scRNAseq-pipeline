#!/usr/bin/env python3

# ============================================================
# Script: txt_to_mtx.py
# Author: Megan Huang
#
# Description:
# Converts BKC text output into a sparse matrix (Matrix Market format)
# representing k-mer counts per cell barcode. Filters k-mers based on
# their prevalence across barcodes.
# Adapted to NextFlow.
#
# Inputs:
#   1. INPUT_FILE   - BKC output text file (from bkc_dump)
#                     Format per line:
#                     <sample_id> <barcode> <kmer> <count>
#
#   2. MIN_FRAC     - Minimum fraction of barcodes a k-mer must appear in
#                     (e.g., 0.01 means k-mer must appear in ≥1% of barcodes)
#
#   3. OUTPUT_NAME  - Name tag for output directory
#
# Outputs:
#   Directory: output_files_<OUTPUT_NAME>/
#     - kmer_matrix.mtx     : Sparse matrix (k-mers x barcodes)
#     - kmer_ids.txt        : Row labels (k-mers)
#     - cell_barcodes.txt   : Column labels (barcodes)
#
# Notes:
#   - Uses 1-based indexing (Matrix Market standard)
#   - Performs two passes over input file:
#       1. Identify valid k-mers and barcodes
#       2. Construct sparse matrix
#   - Memory usage depends on number of unique k-mers and barcodes
#   - Designed for downstream analysis (e.g., clustering, dimensionality reduction)
# ============================================================

import sys
import os
from collections import defaultdict

# ---------------------------------------------------------------------
# Command-line arguments
# ---------------------------------------------------------------------
if len(sys.argv) != 4:
    print("Usage: python 0_mtxTXT.py <input_file> <min_frac> <output_name>")
    sys.exit(1)

INPUT_FILE = sys.argv[1]
MIN_FRAC = float(sys.argv[2])
OUTPUT_NAME = sys.argv[3]

OUTPUT_DIR = f"output_files_{OUTPUT_NAME}"
os.makedirs(OUTPUT_DIR, exist_ok=True)

MATRIX_FILE = os.path.join(OUTPUT_DIR, "kmer_matrix.mtx")
ROWS_FILE = os.path.join(OUTPUT_DIR, "kmer_ids.txt")
COLS_FILE = os.path.join(OUTPUT_DIR, "cell_barcodes.txt")

# ---------------------------------------------------------------------
# First pass: collect barcodes and kmer -> set(barcodes)
# ---------------------------------------------------------------------
kmer_barcodes = defaultdict(set)
barcodes = set()

with open(INPUT_FILE) as f:
    for line in f:
        if not line.strip():
            continue
        _, barcode, kmer, count = line.strip().split()
        barcodes.add(barcode)
        kmer_barcodes[kmer].add(barcode)

num_barcodes = len(barcodes)
num_kmers_original = len(kmer_barcodes)
min_barcodes = max(1, int(MIN_FRAC * num_barcodes))

print(f"Total barcodes: {num_barcodes}")
print(f"Original k-mers: {num_kmers_original}")
print(f"Min barcodes per k-mer: {min_barcodes}")

# ---------------------------------------------------------------------
# Filter k-mers by barcode prevalence
# ---------------------------------------------------------------------
kept_kmers = {
    kmer for kmer, bcs in kmer_barcodes.items()
    if len(bcs) >= min_barcodes
}

num_kmers_kept = len(kept_kmers)
fraction_kept = num_kmers_kept / num_kmers_original if num_kmers_original else 0

print(
    f"K-mers kept: {num_kmers_kept} / {num_kmers_original} "
    f"({fraction_kept:.4f})"
)

# ---------------------------------------------------------------------
# Assign indices
# ---------------------------------------------------------------------
barcode_list = sorted(barcodes)
kmer_list = sorted(kept_kmers)

barcode_to_col = {bc: i + 1 for i, bc in enumerate(barcode_list)}
kmer_to_row = {km: i + 1 for i, km in enumerate(kmer_list)}

# ---------------------------------------------------------------------
# Second pass: build sparse matrix entries
# ---------------------------------------------------------------------
matrix = defaultdict(int)

with open(INPUT_FILE) as f:
    for line in f:
        if not line.strip():
            continue
        _, barcode, kmer, count = line.strip().split()

        if kmer not in kept_kmers:
            continue

        row = kmer_to_row[kmer]
        col = barcode_to_col[barcode]
        matrix[(row, col)] += int(count)

# ---------------------------------------------------------------------
# Write Matrix Market file
# ---------------------------------------------------------------------
with open(MATRIX_FILE, "w") as out:
    out.write("%%MatrixMarket matrix coordinate integer general\n")
    out.write(f"{len(kmer_list)} {len(barcode_list)} {len(matrix)}\n")

    for (row, col), val in matrix.items():
        out.write(f"{row} {col} {val}\n")

# ---------------------------------------------------------------------
# Write row / column labels
# ---------------------------------------------------------------------
with open(ROWS_FILE, "w") as f:
    for km in kmer_list:
        f.write(km + "\n")

with open(COLS_FILE, "w") as f:
    for bc in barcode_list:
        f.write(bc + "\n")

print("Done.")
print(f"Output directory: {OUTPUT_DIR}")
print(f"Matrix file: {MATRIX_FILE}")
print(f"K-mer IDs: {ROWS_FILE}")
print(f"Cell barcodes: {COLS_FILE}")
