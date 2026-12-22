## This rule takes reads from the input dir (specified by the user), performs simple trimming using FastP, and dumps the output in another specified (trimmed) dir  

rule run_illumina_trimming:
    input:
        r1 = lambda wc: samples[wc.sample]["R1"],
        r2 = lambda wc: samples[wc.sample]["R2"],
    output:
        r1 = trimmed_dir + "/{sample}_R1_trimmed.fastq.gz",
        r2 = trimmed_dir + "/{sample}_R2_trimmed.fastq.gz"
    message:
        "Started trimming Illumina reads for {wildcards.sample}"
    params:                                                                 ## These params can be adjusted in the tools_params.yaml file
        trim_front1 = tools_config["fastp"]["trim_front1"],                  ## This flag trims N bases of the front/left of the reads from R1          | Default = 0
        trim_tail1 = tools_config["fastp"]["trim_tail1"],                    ## This flag trims N bases of the end/right of the reads from R1           | Default = 0
        trim_front2 = tools_config["fastp"]["trim_front2"],                  ## This flag trims N bases of the front/left of the reads from R2          | Default = 0
        trim_tail2 = tools_config["fastp"]["trim_tail2"],                    ## This flag trims N bases of the end/right of the reads from R2           | Default = 0
        average_qual = tools_config["fastp"]["average_qual"],                ## This flag adjusts the AVERAGE quality of the sequence reads in all file | Default = 0
        length_required = tools_config["fastp"]["length_required"],          ## This flag determines the minimal Nsize reads for a read to be retained  | Default = 0
    container:
        "docker://biocontainers/fastp:v0.20.1_cv1"
    threads:
        pipeline_config["threads"]["fastp"]
    resources:
        mem_mb         = pipeline_config["memory_gb"]["fastp"] * 1024,
        runtime        = pipeline_config["runtime_min"]["fastp"],
        slurm_partition = pipeline_config["queue"]["default"]
    log:
        base_out_dir + "/logs/trimming_{sample}.log"
    shell:
        r"""
        echo "Rule: run_illumina_trimming" >> {log}
        echo "Sample: {wildcards.sample}" >> {log}
        echo "Threads: {threads}" >> {log}
        echo "Resources: mem_mb={resources.mem_mb}, runtime_min={resources.runtime}, queue={resources.slurm_partition}" >> {log}

        echo "SLURM_JOB_ID: ${{SLURM_JOB_ID:-NA}}" >> {log}
        echo "SLURM_JOB_NAME: ${{SLURM_JOB_NAME:-NA}}" >> {log}
        echo "SLURM_JOB_PARTITION: ${{SLURM_JOB_PARTITION:-NA}}" >> {log}
        echo "SLURM_CPUS_ON_NODE: ${{SLURM_CPUS_ON_NODE:-NA}}" >> {log}
        echo "SLURM_MEM_PER_NODE: ${{SLURM_MEM_PER_NODE:-NA}}" >> {log}


        fastp -i {input.r1:q} -f {params.trim_front1} -t {params.trim_tail1} -o {output.r1:q} -I {input.r2:q} \
        -F {params.trim_front2} -T {params.trim_tail2} -O {output.r2:q} -w {threads} -e {params.average_qual} --length_required {params.length_required} >> {log:q} 2>&1
        """