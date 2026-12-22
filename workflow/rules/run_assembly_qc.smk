rule run_busco_polished_sample:
    input:
        assembly = polishing_dir + "/{sample}_polished.fasta"
    output:
        busco_dir = directory(qc_dir + "/busco/{sample}")
    message:
        "Started BUSCO analysis for {wildcards.sample}"
    conda:
        "../envs/busco_recent.yaml"
    threads:
        pipeline_config["threads"]["busco"]
    resources:
        mem_mb         = pipeline_config["memory_gb"]["busco"] * 1024,
        runtime        = pipeline_config["runtime_min"]["busco"],
        slurm_partition = pipeline_config["queue"]["extended"]
    log:
        base_out_dir + "/logs/busco_{sample}.log"
    shell:
        r"""
        echo "Rule: run_busco_polished_sample" >> {log}
        echo "Sample: {wildcards.sample}" >> {log}
        echo "Threads: {threads}" >> {log}
        echo "Resources: mem_mb={resources.mem_mb}, runtime_min={resources.runtime}, queue={resources.slurm_partition}" >> {log}

        echo "SLURM_JOB_ID: ${{SLURM_JOB_ID:-NA}}" >> {log}
        echo "SLURM_JOB_NAME: ${{SLURM_JOB_NAME:-NA}}" >> {log}
        echo "SLURM_JOB_PARTITION: ${{SLURM_JOB_PARTITION:-NA}}" >> {log}
        echo "SLURM_CPUS_ON_NODE: ${{SLURM_CPUS_ON_NODE:-NA}}" >> {log}
        echo "SLURM_MEM_PER_NODE: ${{SLURM_MEM_PER_NODE:-NA}}" >> {log}

        busco -i {input.assembly:q} -l fungi -m genome --out_path {output.busco_dir:q} -f -c {threads} > {log:q} 2>&1
        """


rule gzip_polishing_output:
    input:
        raw_assembly = polishing_dir + "/{sample}_polished.fasta"
    output:
        gzipped_file = polishing_dir + "/{sample}_polished.fasta.gz"
    message:
        "Started compressing the polished assembly for {wildcards.sample}"
    threads:
        pipeline_config["threads"]["default"]
    resources:
        mem_mb         = pipeline_config["memory_gb"]["default"] * 1024,
        runtime        = pipeline_config["runtime_min"]["default"],
        slurm_partition = pipeline_config["queue"]["default"]
    log:
        base_out_dir + "/logs/gzip_{sample}.log"
    shell:
        r"""
        echo "Rule: run_busco_plotting_isolates" >> {log}
        echo "Sample: {wildcards.sample}" >> {log}
        echo "Threads: {threads}" >> {log}
        echo "Resources: mem_mb={resources.mem_mb}, runtime_min={resources.runtime}, queue={resources.slurm_partition}" >> {log}

        echo "SLURM_JOB_ID: ${{SLURM_JOB_ID:-NA}}" >> {log}
        echo "SLURM_JOB_NAME: ${{SLURM_JOB_NAME:-NA}}" >> {log}
        echo "SLURM_JOB_PARTITION: ${{SLURM_JOB_PARTITION:-NA}}" >> {log}
        echo "SLURM_CPUS_ON_NODE: ${{SLURM_CPUS_ON_NODE:-NA}}" >> {log}
        echo "SLURM_MEM_PER_NODE: ${{SLURM_MEM_PER_NODE:-NA}}" >> {log}

        gzip -c {input.raw_assembly:q} > {output.gzipped_file:q}
        """