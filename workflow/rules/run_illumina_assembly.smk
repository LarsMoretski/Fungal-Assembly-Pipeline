rule run_illumina_assembly:
    input:
        r1_trimmed = base_out_dir + "/01_Trimmed_reads/{sample}_R1_trimmed.fastq.gz",
        r2_trimmed = base_out_dir + "/01_Trimmed_reads/{sample}_R2_trimmed.fastq.gz"
    output:
        contigs = assembly_dir + "/{sample}.fasta",                       
        temp_dir = temp(directory(assembly_dir + "/.spades/{sample}"))
    message:
        "Started assembling Illumina reads for {wildcards.sample}, discarding the scaffold.fasta file and retaining the contigs.fasta file"
    params:                                                                 ## These params can be adjusted in the tools_params.yaml file
        cov_cutoff = tools_config["spades"]["cov_cutoff"],                   ## This flag controls the coverage cutoff value for assembling             | Default = off (this param will remove low coverage contigs when turned on) 
    conda:
        "../envs/spades.yaml"
    threads:
        pipeline_config["threads"]["spades"]
    resources:
        mem_mb         = pipeline_config["memory_gb"]["spades"] * 1024,
        runtime        = pipeline_config["runtime_min"]["spades"],
        slurm_partition = pipeline_config["queue"]["extended"]
    log:
        base_out_dir + "/logs/assembly_{sample}.log"
    shell:
        r"""
        echo "Rule: run_illumina_assembly" >> {log}
        echo "Sample: {wildcards.sample}" >> {log}
        echo "Threads: {threads}" >> {log}
        echo "Resources: mem_mb={resources.mem_mb}, runtime_min={resources.runtime}, queue={resources.slurm_partition}" >> {log}

        echo "SLURM_JOB_ID: ${{SLURM_JOB_ID:-NA}}" >> {log}
        echo "SLURM_JOB_NAME: ${{SLURM_JOB_NAME:-NA}}" >> {log}
        echo "SLURM_JOB_PARTITION: ${{SLURM_JOB_PARTITION:-NA}}" >> {log}
        echo "SLURM_CPUS_ON_NODE: ${{SLURM_CPUS_ON_NODE:-NA}}" >> {log}
        echo "SLURM_MEM_PER_NODE: ${{SLURM_MEM_PER_NODE:-NA}}" >> {log}
        
        spades.py --isolate --pe1-1 {input.r1_trimmed:q} --pe1-2 {input.r2_trimmed:q} -t {threads} --cov-cutoff {params.cov_cutoff:q} -o {output.temp_dir:q} >> {log:q} 2>&1
        
        mv {output.temp_dir:q}/contigs.fasta {output.contigs:q}
        """
