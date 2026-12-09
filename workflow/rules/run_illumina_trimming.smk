## This rule takes reads from the input dir (specified by the user), performs simple trimming using FastP, and dumps the output in another specified (trimmed) dir  

rule run_illumina_trimming:
    input:
        r1 = lambda wc: samples[wc.sample]["R1"],
        r2 = lambda wc: samples[wc.sample]["R2"],
    output:
        r1 = base_out_dir + "/01_Trimmed_reads/{{sample}}_R1_trimmed.fastq.gz",
        r2 = base_out_dir + "/01_Trimmed_reads/{{sample}}_R2_trimmed.fastq.gz"
    message:
        "Started trimming Illumina reads for {wildcards.sample}"
    params:                                                                 ## These params can be adjusted in the tools_params.yaml file
        trim_front1 = tools_config["fastp"]["trim_front1"],                  ## This flag trims N bases of the front/left of the reads from R1          | Default = 0
        trim_tail1 = tools_config["fastp"]["trim_tail1"],                    ## This flag trims N bases of the end/right of the reads from R1           | Default = 0
        trim_front2 = tools_config["fastp"]["trim_front2"],                  ## This flag trims N bases of the front/left of the reads from R2          | Default = 0
        trim_tail2 = tools_config["fastp"]["trim_tail2"],                    ## This flag trims N bases of the end/right of the reads from R2           | Default = 0
        average_qual = tools_config["fastp"]["average_qual"],                ## This flag adjusts the AVERAGE quality of the sequence reads in all file | Default = 0
        length_required = tools_config["fastp"]["length_required"],          ## This flag determines the minimal N reads for a read to be retained      | Default = 0
    container:
        "docker://biocontainers/fastp:v0.20.1_cv1"
    threads:
        pipeline_config["threads"]["threads_fastp"]
    resources:
        mem_mb = pipeline_config["memory_gb"]["memory_fastp"] * 1024,
        queue = pipeline_config["queue"]["default"],
        runtime_min = pipeline_config["runtime_min"]["fastp"]
    log:
        base_out_dir + "/logs/trimming/{{sample}}.log"
    shell:
        """
        fastp -i {input.r1} -f {params.trim_front1} -t {params.trim_tail1} -o {output.r1} -I {input.r2} \
        -F {params.trim_front2} -T {params.trim_tail2} -O {output.r2} -w {threads} -e {params.average_qual} --length_required {params.length_required}
        """