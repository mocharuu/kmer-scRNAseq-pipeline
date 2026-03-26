#!/bin/bash

# ============================================================
# Script: run_bkc.sh
# Author: Megan Huang
#
# Description:
# Runs BKC (Barcoded K-mer Counting) on paired FASTQ files
# and converts the binary output into a human-readable TXT file.
# Adapted for NextFlow
#
# Inputs:
#   1. FASTQ_DIR   - Directory containing paired-end FASTQ files
#                    (must follow naming: *_R1_* and *_R2_*)
#   2. KMER_LEN    - Length of k-mers (leader length) [default: 28]
#   3. THREADS     - Number of threads to use [default: 16]
#   4. OUTDIR      - Output directory [default: ./bkc_out]
#
# Outputs:
#   - input_files.txt              : List of FASTQ pairs used
#   - output_file_<k>.bkc          : Binary BKC output
#   - bkc_output_<k>.txt           : Text version of BKC output
#
# Notes:
#   - Requires 'bkc' and 'bkc_dump' to be installed and in PATH
#   - Designed for integration with workflow managers (e.g., Nextflow)
#   - Prints the final TXT file path for downstream capture
#   - Will exit if no valid FASTQ pairs are found
# ============================================================

set -euo pipefail

FASTQ_DIR="${1:-}"
KMER_LEN="${2:-28}"
THREADS="${3:-16}"
OUTDIR="${4:-./bkc_out}"

# ============================
# Validate input
# ============================

if [[ -z "$FASTQ_DIR" ]]; then
    echo "Error: FASTQ directory not provided."
    echo "Usage: run_bkc.sh <fastq_dir> <kmer_len> <threads> <outdir>"
    exit 1
fi

if [[ ! -d "$FASTQ_DIR" ]]; then
    echo "Error: Directory '$FASTQ_DIR' does not exist."
    exit 1
fi

# ============================
# Setup
# ============================

mkdir -p "$OUTDIR"

INPUT_FILE="$OUTDIR/input_files.txt"
BKC_OUT="$OUTDIR/output_file_${KMER_LEN}.bkc"
TXT_OUT="$OUTDIR/bkc_output_${KMER_LEN}.txt"

# Clear old input file
> "$INPUT_FILE"

# ============================
# Generate input file (paired FASTQs)
# ============================

FOUND=0

for R1 in "$FASTQ_DIR"/*_R1_*.fastq*; do
    [[ -e "$R1" ]] || continue

    R2=${R1/_R1_/_R2_}

    if [[ -f "$R2" ]]; then
        echo "$R1,$R2" >> "$INPUT_FILE"
        FOUND=1
    else
        echo "Warning: Missing pair for $R1"
    fi
done

# Check if any pairs were found
if [[ $FOUND -eq 0 ]]; then
    echo "Error: No FASTQ pairs found in $FASTQ_DIR"
    echo "Make sure files follow *_R1_* and *_R2_* naming."
    exit 1
fi

echo "FASTQ pairs written to: $INPUT_FILE"

# ============================
# Run BKC
# ============================

echo "Running BKC..."
bkc \
    --input_name "$INPUT_FILE" \
    --cbc_len 16 \
    --umi_len 12 \
    --leader_len "$KMER_LEN" \
    --n_threads "$THREADS" \
    --leader_sample_counts_threshold 1 \
    --output_name "$BKC_OUT"

# ============================
# Dump output to TXT
# ============================

echo "Dumping BKC output..."
bkc_dump \
    --input_name "$BKC_OUT" \
    --output_name "$TXT_OUT"

# ============================
# Final output
# ============================

echo "Done"
echo "BKC binary output: $BKC_OUT"
echo "Text output: $TXT_OUT"

# IMPORTANT: print ONLY the txt path for Nextflow capture
echo "$TXT_OUT"
