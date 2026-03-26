#!/bin/bash

# Directories [EDIT]
FASTA_DIR="/u/scratch/m/mhuang/scripts/output_files_default/plots"
BASE_OUT="/u/scratch/m/mhuang/scripts/output_files_default/plots"
OUT_DIR="$BASE_OUT/bam"
REF="/u/scratch/m/mhuang/genomes/GRCh38/GCA_000001405.15_GRCh38_no_alt_analysis_set"

# Create output directory
mkdir -p "$OUT_DIR"

# Loop through all FASTA files
for fasta in "$FASTA_DIR"/*.fasta; do
    [ -e "$fasta" ] || continue

    fname=$(basename "$fasta" .fasta)
    echo "Processing $fname ..."

    SAM="$OUT_DIR/${fname}.sam"

    #### Step 0: Bowtie ####
    # Use -a to report all perfect alignments (optional)
    bowtie -f -S -v 0 -p 4 -a --best \
        -x "$REF" \
        "$fasta" \
        "$SAM"

    #### Step 1: Remove 'chr' prefix ####
    #sed "s/\tchr/\t/g; s/SN:chr/SN:/g" \
        #"$SAM" > "$OUT_DIR/${fname}.nochr.sam"

    #### Step 2: Convert SAM → BAM ####
    samtools view -Sb \
        "$SAM" > "$OUT_DIR/${fname}.bam"

    #### Step 3: Sort BAM ####
    samtools sort \
        "$OUT_DIR/${fname}.bam" \
        -o "$OUT_DIR/${fname}.sorted.bam"

    #### Step 4: Index BAM ####
    samtools index "$OUT_DIR/${fname}.sorted.bam"

    #### Step 5: Extract mapped locations ####
    samtools view "$OUT_DIR/${fname}.sorted.bam" \
        | awk '{print $1, $3, $4}' \
        > "$OUT_DIR/${fname}.mapped_locations.txt"

    echo "Finished $fname"
    echo "----------------------------------------"
done

echo "All FASTA files processed! Outputs saved in: $OUT_DIR"

