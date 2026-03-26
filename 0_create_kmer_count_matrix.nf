#!/usr/bin/env nextflow
nextflow.enable.dsl=2

//////////////////////////////////////////////////////////////
// PARAMETERS
//////////////////////////////////////////////////////////////
params.fastq_dir   = "./fastq"       // default FASTQ input folder
params.kmer_len    = 28              // leader/k-mer length
params.threads     = 16              // number of threads
params.min_frac    = 0.01            // min fraction of barcodes a k-mer must appear in
params.output_name = "default"       // tag for output directory

//////////////////////////////////////////////////////////////
// PROCESS: RUN_BKC
//////////////////////////////////////////////////////////////
process RUN_BKC {

    tag "BKC"

    input:
    path fastq_dir
    path script_file

    output:
    path "bkc_output.txt"

    script:
    """
    # Run BKC shell script; output goes to 'bkc_out' inside the work dir
    bash ${script_file} ${fastq_dir} ${params.kmer_len} ${params.threads} bkc_out

    # Copy the text output from the folder created by the script to a standardized name
    cp bkc_out/bkc_output_${params.kmer_len}.txt bkc_output.txt
    """
}

//////////////////////////////////////////////////////////////
// PROCESS: TXT_TO_MTX
//////////////////////////////////////////////////////////////
process TXT_TO_MTX {

    tag "MTX"

    input:
    path bkc_txt
    path py_script

    output:
    path "output_files_*"

    script:
    """
    # Run Python script to convert BKC output to sparse matrix
    python3 ${py_script} ${bkc_txt} ${params.min_frac} ${params.output_name}
    """
}

//////////////////////////////////////////////////////////////
// WORKFLOW
//////////////////////////////////////////////////////////////
workflow {

    // Channels for inputs
    fastq_ch      = Channel.fromPath(params.fastq_dir)
    bkc_script_ch = Channel.fromPath("run_bkc.sh")
    py_script_ch  = Channel.fromPath("txt_to_mtx.py")

    // Run BKC step
    bkc_out = RUN_BKC(fastq_ch, bkc_script_ch)

    // Convert BKC output to matrix
    TXT_TO_MTX(bkc_out, py_script_ch)
}
