rule run_gene_prediction_helixer:
    input:
        assembly = base_out_dir + "/03_Polished_Assemblies/{sample}_polished.fasta.gz"
    output:
        gff = ensure(f"{gene_prediction_dir}/{{sample}}.gff3", non_empty=True),
    message:
        "Started ab initio gene prediction of {wildcards.sample} using Helixer"
    log:
        base_out_dir + "/logs/gene_prediction/{sample}.log"            
    params:
        lineage = tools_config["helixer"]["lineage"]
    container:
        "docker://gglyptodon/helixer-docker:helixer_v0.3.8_cuda_12.2.2-cudnn8"
    threads:
        pipeline_config["threads"]["threads_helixer"]    
    resources:
        mem_mb = pipeline_config["mem_gb"]["GPU"],                                        #### Fill this in
        queue = pipeline_config["queue"]["h100"],
        runtime_min = pipeline_config["runtime_min"]["GPU_short"] 
    shell:
        """
        Helixer.py --fasta-path {input.assembly:q} --lineage {params.lineage} --gff-output-path {output.gff:q} > {log:q} 2>&1
        """