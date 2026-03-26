#!/bin/bash
# for manually checking if kmers from an intermediate step fasta/fastq file are valid (in a gene coding region)
# USE: after 3_csv_to_fasta.sh

# Usage:
#   ./grep_kmer.sh ACTGACTGACTG
#   ./grep_kmer.sh ACTGACTGACTG output.txt

# Genome file
FASTA="/u/scratch/m/mhuang/transcriptomecomparison/GCF_000001405.26_GRCh38_cds_from_genomic.fna"

# Check input
if [ -z "$1" ]; then
    echo "Usage: $0 <kmer> [output_file]"
    exit 1
fi

KMER="$1"
OUTFILE="$2"

# Make grep case-insensitive (optional: remove -i if not needed)
if [ -z "$OUTFILE" ]; then
    echo "Searching for k-mer: $KMER"
    grep -B 1 -i --color=always "$KMER" "$FASTA"
else
    echo "Searching for k-mer: $KMER"
    grep -B 1 -i "$KMER" "$FASTA" > "$OUTFILE"
    echo "Results written to $OUTFILE"
fi
