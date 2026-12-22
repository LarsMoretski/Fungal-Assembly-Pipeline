import yaml

########## THIS PART LOADS THE SAMPLE SHEET (MADE BY THE WRAPPER) ##########
sample_sheet = config["sample_sheet"]

with open(sample_sheet) as f:
    samples = yaml.safe_load(f)

wildcard_constraints:
    sample = "[^/]+"

###########################################
## LOAD TOOL AND PIPELINE PARAMETERS
###########################################

base_out_dir = config["output_dir"]

with open("config/pipeline_params.yaml") as f:
    pipeline_config = yaml.safe_load(f)

with open("config/tools_params.yaml") as f:
    tools_config = yaml.safe_load(f)


###########################################
## SAFELY CONVERT NUMERIC PARAMS TO INT
###########################################

def ensure_ints(mapping, mapping_name):
    """
    This function converts strings that should be ints that are listed in the parameters settings:
    (pipeline_params.yaml and tools_params.yaml). Errors are strings that cannot be converted to ints
    """
    for key, value in mapping.items():
        if value is None:
            continue
        try:
            mapping[key] = int(value)
        except (TypeError, ValueError):
            raise ValueError(f"Invalid value for {mapping_name}['{key}']: {value!r}")

for section_name in ["threads", "memory_gb", "runtime_min"]:
    if section_name in pipeline_config:
        ensure_ints(pipeline_config[section_name], section_name)


###########################################
### DEFINE OUTPUT DIR NAMES
###########################################

trimmed_dir       = base_out_dir + "/01_Trimmed_reads"
assembly_dir      = base_out_dir + "/02_Assemblies"
polishing_dir     = base_out_dir + "/03_Polished_Assemblies"
mapping_dir       = base_out_dir + "/04_Mappings"
gene_prediction_dir = base_out_dir + "/05_Gene_Predictions"
qc_dir            = base_out_dir + "/06_QC_Reports"
transcript_dir    = base_out_dir + "/07_Transcript_Data"
orthofinder_dir   = base_out_dir + "/08_Orthofinder_Data"


###########################################
## INCLUDE RULE FILES
###########################################

include: "workflow/rules/run_illumina_trimming.smk"
include: "workflow/rules/run_illumina_assembly.smk"
include: "workflow/rules/run_illumina_polishing.smk"
include: "workflow/rules/run_assembly_qc.smk"
include: "workflow/rules/run_gene_prediction.smk"



###########################################
## Final needed output
###########################################

rule all:
    input:
        expand(polishing_dir + "/{sample}_polished.fasta.gz", sample=samples.keys()),
        expand(gene_prediction_dir + "/{sample}.gff3", sample=samples.keys()),
        expand(qc_dir + "/busco/{sample}", sample=samples.keys()),



#rule all:
#    input:
#        expand(trimmed_dir + "/{sample}_R1_trimmed.fastq.gz", sample=samples.keys()),
#        expand(trimmed_dir + "/{sample}_R2_trimmed.fastq.gz", sample=samples.keys())