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
        pipeline_config["threads"]["mapping"]
    resources:
        mem_mb         = pipeline_config["memory_gb"]["mapping"] * 1024,
        runtime        = pipeline_config["runtime_min"]["spades"],
        slurm_partition = pipeline_config["queue"]["extended"]
    log:
        base_out_dir + "/logs/mapping_{sample}.log"
    shell:
        r"""
        echo "Rule: run_create_mapping_illumina" >> {log}
        echo "Sample: {wildcards.sample}" >> {log}
        echo "Threads: {threads}" >> {log}
        echo "Resources: mem_mb={resources.mem_mb}, runtime_min={resources.runtime}, queue={resources.slurm_partition}" >> {log}

        echo "SLURM_JOB_ID: ${{SLURM_JOB_ID:-NA}}" >> {log}
        echo "SLURM_JOB_NAME: ${{SLURM_JOB_NAME:-NA}}" >> {log}
        echo "SLURM_JOB_PARTITION: ${{SLURM_JOB_PARTITION:-NA}}" >> {log}
        echo "SLURM_CPUS_ON_NODE: ${{SLURM_CPUS_ON_NODE:-NA}}" >> {log}
        echo "SLURM_MEM_PER_NODE: ${{SLURM_MEM_PER_NODE:-NA}}" >> {log}

        minibwa index -t {threads} {input.contigs:q}
        minibwa map -t {threads} {input.contigs:q} {input.r1_trimmed:q} {input.r2_trimmed:q} | \
            samtools sort -@ 0 -o {output.bam:q} - \
        && samtools index {output.bam:q} {output.bai:q} \
        >> {log:q} 2>&1
        """



rule run_illumina_polishing_pilon:
    input:
        contigs = assembly_dir + "/{sample}.fasta",
        bam = mapping_dir + "/{sample}.sorted.bam",
        bai = mapping_dir + "/{sample}.sorted.bam.bai",
    output:
        raw_assembly = temp(polishing_dir + "/{sample}_polished.fasta")
    message:
        "Started polishing the assembly {wildcards.sample} using Pilon"
    params:
        pilon_prefix = polishing_dir + "/{sample}_polished",
        flank = tools_config["pilon"]["flank"],
        mindepth = tools_config["pilon"]["mindepth"],
        pilon_jar = "/mnt/scratch_dir/moretl/conda/envs/polishing_illumina/share/pilon-1.24-0/pilon.jar",  ## This is needed to increase java heapspace, CHANGE THIS TO YOUR ENV
        heap_gb = tools_config["pilon"]["heap_gb"]
    conda:
        "../envs/polishing_illumina.yaml"
    threads:
        pipeline_config["threads"]["pilon"]
    resources:
        mem_mb         = pipeline_config["memory_gb"]["pilon"] * 1024,
        runtime        = pipeline_config["runtime_min"]["spades"],
        slurm_partition = pipeline_config["queue"]["extended"]
    log:
        base_out_dir + "/logs/polishing_{sample}.log"
    shell:
        r"""
        echo "Rule: run_illumina_polishing" >> {log}
        echo "Sample: {wildcards.sample}" >> {log}
        echo "Threads: {threads}" >> {log}
        echo "Resources: mem_mb={resources.mem_mb}, runtime_min={resources.runtime}, queue={resources.slurm_partition}" >> {log}

        echo "SLURM_JOB_ID: ${{SLURM_JOB_ID:-NA}}" >> {log}
        echo "SLURM_JOB_NAME: ${{SLURM_JOB_NAME:-NA}}" >> {log}
        echo "SLURM_JOB_PARTITION: ${{SLURM_JOB_PARTITION:-NA}}" >> {log}
        echo "SLURM_CPUS_ON_NODE: ${{SLURM_CPUS_ON_NODE:-NA}}" >> {log}
        echo "SLURM_MEM_PER_NODE: ${{SLURM_MEM_PER_NODE:-NA}}" >> {log}

        java -Xmx{params.heap_gb}G -jar {params.pilon_jar:q} \
            --genome {input.contigs:q} \
            --frags {input.bam:q} \
            --output {params.pilon_prefix:q} \
            --flank {params.flank} \
            --mindepth {params.mindepth} \
            > {log:q} 2>&1
        """