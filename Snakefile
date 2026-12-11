import yaml

with open("config/pipeline_params.yaml") as f:
    pipeline_config=yaml.safe_load(f)

with open("config/tools_params.yaml") as f:
    tools_config=yaml.safe_load(f)

sample_sheet = config["sample_sheet"]
with open(sample_sheet) as f:
    samples = yaml.safe_load(f)

base_out_dir = config["output_dir"]

wildcard_constraints:
    sample="[^/]+"

######################
## define output dirs
######################
trimmed_dir = base_out_dir + "/01_Trimmed_reads"
assembly_dir = base_out_dir + "/02_Assemblies"
polishing_dir = base_out_dir + "/03_Polished_Assemblies"
mapping_dir = base_out_dir + "/04_Mappings"
gene_prediction_dir = base_out_dir + "/05_Gene_Predictions"
qc_dir = base_out_dir + "/06_QC_Reports"

######################
## Include workflow rules
######################

### I still need to make these qc scripts
#include: "workflow/rules/run_read_qc.smk"
#include: "workflow/rules/run_assembly_qc.smk"

include: "workflow/rules/run_illumina_trimming.smk"
include: "workflow/rules/run_illumina_assembly.smk"
include: "workflow/rules/run_illumina_polishing.smk"
include: "workflow/rules/run_gene_prediction.smk"

## These steps still need to be added, it wasnt a priority:
#include: "workflow/rules/run_nanopore_trimming.smk"
#include: "workflow/rules/run_nanopore_assembly.smk"
#include: "workflow/rules/run_nanopore_polishing.smk"


rule all:
    input:
        expand(f"{gene_prediction_dir}/{{sample}}.gff3", sample=samples.keys())

