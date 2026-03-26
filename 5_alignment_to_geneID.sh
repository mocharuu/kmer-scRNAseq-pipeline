#!/bin/bash
#$ -N geneIDs
#$ -V
#$ -cwd
#$ -o logs/$JOB_NAME.$JOB_ID.$TASK_ID.out
#$ -e logs/$JOB_NAME.$JOB_ID.$TASK_ID.err
#$ -t 1-17
#$ -tc 8
#$ -pe shared 1
#$ -l h_rt=04:00:00
#$ -l h_data=8G

module load anaconda3
PYTHON=/u/home/m/mhuang/.conda/envs/htseq_env/bin/python

BAM_DIR=/u/scratch/m/mhuang/scripts/output_files_default/plots/bam
SCRIPT=/u/scratch/m/mhuang/scripts/pos_to_gene_htseq_PARALLEL.py

# Create array of BAM files
FILES=($BAM_DIR/*_cluster_markers.sorted.bam)

# Select file for this task
BAM_FILE=${FILES[$SGE_TASK_ID-1]}

echo "Using Python:"
$PYTHON --version

echo "Processing $BAM_FILE"

$PYTHON $SCRIPT $BAM_FILE
