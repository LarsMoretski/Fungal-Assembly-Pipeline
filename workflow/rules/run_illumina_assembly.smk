rule run_illumina_assembly:
    input:
        r1_trimmed = base_out_dir + "/01_Trimmed_reads/{sample}_R1_trimmed.fastq.gz",
        r2_trimmed = base_out_dir + "/01_Trimmed_reads/{sample}_R2_trimmed.fastq.gz"
    output:
        contigs = base_out_dir + "/02_Assemblies/{sample}.fasta",                       
        temp_dir = temp(directory(base_out_dir + "/02_Assemblies/.spades/{sample}"))
    message:
        "Started assembling Illumina reads for {wildcards.sample}, discarding the scaffold.fasta file and retaining the contig.fasta file"
    params:                                                                 ## These params can be adjusted in the tools_params.yaml file
        cov_cutoff = tools_config["spades"]["cov_cutoff"],                   ## This flag controls the coverage cutoff value for assembling             | Default = off (this param will remove low coverage contigs when turned on) 
        mem_gb = pipeline_config["memory_gb"]["memory_spades"]
    conda:
        base_out_dir + "/envs/spades_env.yaml"                       ################# I've got that env, but its probably not at the right path ################################
    threads:
        pipeline_config["threads"]["threads_spades"]
    resources:
        mem_mb = pipeline_config["memory_gb"]["memory_spades"] * 1024,       ## *1024 converts gb to mb
        queue = pipeline_config["queue"]["default"],
        runtime_min = pipeline_config["runtime_min"]["assembly_time"]
    log:
        base_out_dir + "/logs/spades/{sample}.log"            
    shell:
        """
        spades.py --isolate --pe1-1 {input.r1_trimmed:q} --pe1-2 {input.r2_trimmed:q} -t {threads} -m {params.mem_gb} --cov-cutoff {params.cov_cutoff:q} -o {output.temp_dir:q} > {log:q} 2>&1
        
        mv {output.temp_dir:q}/contigs.fasta {output.contigs:q}
        """