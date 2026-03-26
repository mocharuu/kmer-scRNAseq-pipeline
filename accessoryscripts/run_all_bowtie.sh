#!/bin/bash
# USE: after 3_csv_to_fasta
# TODO: adapt to take input through CLI or for automation

FASTA_DIR="/u/scratch/m/mhuang/scripts/output_files_default/plots" # [EDIT]
BASE_OUT="/u/scratch/m/mhuang/scripts/output_files_default"        # [EDIT]
OUT_DIR="$BASE_OUT/bam"

REF="GCA_000001405.15_GRCh38_no_alt_analysis_set"

# Create the bam directory once
mkdir -p "$OUT_DIR"

for fasta in "$FASTA_DIR"/*.fasta; do
    [ -e "$fasta" ] || continue

    fname=$(basename "$fasta" .fasta)
    echo "Processing $fname ..."

    SAM="$OUT_DIR/${fname}.sam"

    #### Step 0: Bowtie ####
    bowtie -f -S -v 0 -p 4 --best \
        -x "$REF" \
        "$fasta" \
        "$SAM"

    #### Step 1: Remove 'chr' ####
    sed "s/\tchr/\t/g; s/SN:chr/SN:/g" \
        "$SAM" > "$OUT_DIR/${fname}.nochr.sam"

    #### Step 2: SAM → BAM ####
    samtools view -Sb \
        "$OUT_DIR/${fname}.nochr.sam" \
        > "$OUT_DIR/${fname}.nochr.bam"

    #### Step 3: Sort BAM ####
    samtools sort \
        "$OUT_DIR/${fname}.nochr.bam" \
        -o "$OUT_DIR/${fname}.nochr.sorted.bam"

    #### Step 4: Index BAM ####
    samtools index "$OUT_DIR/${fname}.nochr.sorted.bam"

    #### Step 5: Mapped locations ####
    samtools view "$OUT_DIR/${fname}.nochr.sorted.bam" \
        | awk '{print $1, $3, $4}' \
        > "$OUT_DIR/${fname}.mapped_locations.txt"

    echo "Finished $fname"
    echo "----------------------------------------"
done

echo "All FASTA files processed! Outputs saved in: $OUT_DIR"

