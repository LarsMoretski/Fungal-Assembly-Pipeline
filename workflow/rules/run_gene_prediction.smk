rule run_gene_prediction_helixer:
    input:
        assembly = polishing_dir + "/{sample}_polished.fasta.gz"
    output:
        gff = gene_prediction_dir + "/{sample}.gff3"
    message:
        "Started ab initio gene prediction of {wildcards.sample} using Helixer"
    log:
        base_out_dir + "/logs/{sample}_gene_prediction.log"            
    params:
        lineage = tools_config["helixer"]["lineage"]
    container:
        "docker://gglyptodon/helixer-docker:helixer_v0.3.8_cuda_12.2.2-cudnn8"
    threads:
        pipeline_config["threads"]["helixer"]
    resources:
        mem_mb         = pipeline_config["memory_gb"]["helixer"] * 1024,
        runtime        = pipeline_config["runtime_min"]["GPU_long"],
        slurm_partition = pipeline_config["queue"]["gpu"]
    log:
        base_out_dir + "/logs/helixer_{sample}.log"
    shell:
        r"""
        echo "Rule: run_gene_prediction_helixer" >> {log}
        echo "Sample: {wildcards.sample}" >> {log}
        echo "Threads: {threads}" >> {log}
        echo "Resources: mem_mb={resources.mem_mb}, runtime_min={resources.runtime}, queue={resources.slurm_partition}" >> {log}

        echo "SLURM_JOB_ID: ${{SLURM_JOB_ID:-NA}}" >> {log}
        echo "SLURM_JOB_NAME: ${{SLURM_JOB_NAME:-NA}}" >> {log}
        echo "SLURM_JOB_PARTITION: ${{SLURM_JOB_PARTITION:-NA}}" >> {log}
        echo "SLURM_CPUS_ON_NODE: ${{SLURM_CPUS_ON_NODE:-NA}}" >> {log}
        echo "SLURM_MEM_PER_NODE: ${{SLURM_MEM_PER_NODE:-NA}}" >> {log}
        Helixer.py --fasta-path {input.assembly:q} --lineage {params.lineage} --gff-output-path {output.gff:q} > {log:q} 2>&1
        """