#!/bin/bash

# Check that an input directory was provided
if [ $# -ne 1 ]; then
  echo "Usage: bash make_fastas.sh <input_directory>"
  exit 1
fi

input_dir="$1"

# Check directory exists
if [ ! -d "$input_dir" ]; then
  echo "Error: Directory '$input_dir' not found."
  exit 1
fi

# Loop through cluster marker files
for f in "$input_dir"/*_cluster_markers.csv; do

  # Skip if no matching files
  [ -e "$f" ] || continue

  echo "Processing $f"

  awk -F',' '
    NR==1 {
      for (i=1; i<=NF; i++) {
        gsub(/"/,"",$i)
        if ($i == "gene") col=i
      }
      next
    }
    {
      seq=$col
      gsub(/"/,"",seq)
      print ">" seq "\n" seq
    }
  ' "$f" > "${f%.csv}.fasta"

done

echo "Done."
