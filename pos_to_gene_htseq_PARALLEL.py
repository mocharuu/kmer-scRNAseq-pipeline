# module load anaconda3
# conda activate htseq_env

import HTSeq
import csv
import os
import sys

# ===============================
# Input BAM passed from SLURM
# ===============================

bam_file = sys.argv[1]

# ===============================
# Paths
# ===============================

bam_dir = "/u/scratch/m/mhuang/scripts/output_files_default/plots/bam"
parent_dir = os.path.dirname(bam_dir)
output_dir = os.path.join(parent_dir, "geneIDs")

gtf_file = "/u/scratch/m/mhuang/genomes/GRCh38/gencode.v41.annotation.gtf"

os.makedirs(output_dir, exist_ok=True)

# Extract cluster number
filename = os.path.basename(bam_file)
cluster_name = filename.replace("_cluster_markers.sorted.bam", "")
output_csv = os.path.join(output_dir, f"{cluster_name}_cluster_geneID.csv")

print(f"Processing {bam_file}")

# ===============================
# Load GTF
# ===============================

features = HTSeq.GFF_Reader(gtf_file)
gene_intervals = HTSeq.GenomicArrayOfSets("auto", stranded=False)

for feature in features:
    if feature.type == "gene":
        gene_id = feature.attr.get("gene_name")
        if gene_id:
            gene_intervals[feature.iv] += gene_id

print("Finished loading GTF.")

# ===============================
# Process BAM
# ===============================

bam_reader = HTSeq.BAM_Reader(bam_file)

with open(output_csv, "w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(["read_id", "chrom", "start", "end", "strand", "gene_id"])

    for aln in bam_reader:
        if not aln.aligned:
            continue

        read_id = aln.read.name
        iv = aln.iv

        gene_ids = set()
        for iv2, val in gene_intervals[iv].steps():
            gene_ids.update(val)

        gene_str = ",".join(gene_ids) if gene_ids else ""

        writer.writerow([
            read_id,
            iv.chrom,
            iv.start,
            iv.end,
            iv.strand,
            gene_str
        ])

print(f"Saved mapping to {output_csv}")
