rule run_create_mapping_illumina:
    input:
        r1_trimmed = trimmed_dir + "/{sample}_R1_trimmed.fastq.gz",
        r2_trimmed =  trimmed_dir + "/{sample}_R2_trimmed.fastq.gz",
        contigs =  assembly_dir + "/{sample}.fasta"                           
    output:               
        bam = mapping_dir + "/{sample}.sorted.bam",
        bai = mapping_dir + "/{sample}.sorted.bam.bai",
    message:
        "Started mapping reads of {wildcards.sample} to the SPAdes assembly using minibwa (needed for polishing)"
    conda:
        "../envs/mapping_illumina.yaml"                       ###needs samtools and minibwa
    threads:
        pipeline_config["threads"]["threads_mapping"]
    resources:
        mem_gb= pipeline_config["memory_gb"]["memory_mapping"],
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
        contigs =  assembly_dir + "/{sample}.fasta",                           
        bam = mapping_dir + "/{sample}.sorted.bam",
        bai = mapping_dir + "/{sample}.sorted.bam.bai",
    output:
        assembly = polishing_dir + "/{sample}_polished.fasta.gz"
    message:
        "Started polishing the assembly {wildcards.sample} using Pilon"
    params:                                                                 
        pilon_prefix = polishing_dir + "/.pilon_{sample}",
        flank = tools_config["pilon"]["flank"],
        mindepth = tools_config["pilon"]["mindepth"]
    conda:
        "../envs/polishing_illumina.yaml"                       ###needs pilon
    threads:
        pipeline_config["threads"]["threads_pilon"]
    resources:
        mem_gb = pipeline_config["memory_gb"]["memory_pilon"],
        queue = pipeline_config["queue"]["default"],
        runtime_min = pipeline_config["runtime_min"]["assembly_time"]
    log:
        base_out_dir + "/logs/polishing/{sample}.log"            
    shell:
        """
        {{ 
            pilon --genome {input.contigs:q} --frags {input.bam:q} --output {params.pilon_prefix:q} --threads {threads} --flank {params.flank} --mindepth {params.mindepth}
            
            gzip -c {params.pilon_prefix:q}.fasta > {output.assembly:q}
        }} > {log:q} 2>&1
        """