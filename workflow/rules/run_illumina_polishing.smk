rule run_create_mapping_illumina:
    input:
        r1_trimmed = base_out_dir + "/01_Trimmed_reads/{sample}_R1_trimmed.fastq.gz",
        r2_trimmed =  base_out_dir + "/01_Trimmed_reads/{sample}_R2_trimmed.fastq.gz",
        contigs =  base_out_dir + "/02_Assemblies/{sample}.fasta"                           
    output:               
        bam = base_out_dir + "/04_Mappings/{sample}.sorted.bam",
        bai = base_out_dir + "/04_Mappings/{sample}.sorted.bam.bai",
    message:
        "Started mapping reads of {wildcards.sample} to the SPAdes assembly using minibwa (needed for polishing)"
    conda:
        "../../envs/mapping/mapping_illumina.yaml"                       ### Fix this path, and prep that env (in singularity if possible), needs samtools and minibwa
    threads:
        pipeline_config["threads"]["threads_mapping"]
    resources:
        mem_mb= pipeline_config["memory_gb"]["memory_mapping"] * 1024,
        queue = pipeline_config["queue"]["default"],
        runtime_min = pipeline_config["runtime_min"]["assembly_time"]
    log:
        base_out_dir + "/logs/mapping/{sample}.log"
    shell:
        """
        {{
            minibwa index -t {threads} {input.contigs:q}
            minibwa map -t {threads} {input.contigs:q} {input.r1_trimmed:q} {input.r2_trimmed:q} | \
            samtools sort -@ 0 -o {output.bam:q} -
            samtools index {output.bam:q} {output.bai:q} }} > {log:q} 2>&1
        """


rule run_illumina_polishing_pilon:
    input:
        contigs =  base_out_dir + "/02_Assemblies/{sample}.fasta",                           
        bam = base_out_dir + "/04_Mappings/{sample}.sorted.bam",
        bai = base_out_dir + "/04_Mappings/{sample}.sorted.bam.bai",
    output:
        assembly = base_out_dir + "/03_Polished_Assemblies/{sample}_polished.fasta.gz"
    message:
        "Started polishing the assembly {wildcards.sample} using Pilon"
    params:                                                                  ## These params can be adjusted in the tools_params.yaml file
        pilon_prefix = base_out_dir + "/03_Polished_Assemblies/.pilon_{sample}"
    conda:
        "../../envs/polishing/polishing_illumina.yaml"                       ### Fix this path, and prep that env (in singularity if possible)
    threads:
        pipeline_config["threads"]["threads_pilon"]
    resources:
        mem_mb = pipeline_config["memory_gb"]["memory_pilon"] * 1024,       ## *1024 converts gb to mb
        queue = pipeline_config["queue"]["default"],
        runtime_min = pipeline_config["runtime_min"]["assembly_time"]
    log:
        base_out_dir + "/logs/polishing/{sample}.log"            
    shell:
        """
        {{ 
            pilon --genome {input.contigs:q} --frags {input.bam:q} --output {params.pilon_prefix:q} --threads {threads}
            
            gzip -c {params.pilon_prefix:q}.fasta > {output.assembly:q}
        }} > {log:q} 2>&1
        """