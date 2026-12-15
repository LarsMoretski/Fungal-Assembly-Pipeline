# Fungal-Assembly-Pipeline
________________

### The Snakemake based pipeline for WGS _de novo_ assemblies. 
This pipeline contains workflow rules for:
  - Short read (Illumina) _de novo_ assemblies,
  - Long read (Nanopore) _de novo_ assemblies,
  - Hybrid (Illumina & Nanopore) _de novo_ assemblies.

_________________________

<img width="1650" height="4500" alt="Clonal pipeline" src="https://github.com/user-attachments/assets/8ee77aca-e04b-4ebf-a7ec-e5437840b47e" />

____________________________
# Installing the Fungal-Assembly-Pipeline:

_To be implemented (e.g. makefile oid.)_
_________________
# Input/Change:

#### user_parameters.yaml:
This yaml config file holds the input and output directory, together with some things that should not be changed!
The input_dir should be set to a directory containing the raw reads (ending in either: ".fastq.gz", ".fastq", ".fa", or ".fa.gz").


```yaml
input_dir: /mnt/scratch_dir/moretl/fungal_assembly_pipeline/pipelinetest/00_Raw_Reads
output_dir: /mnt/scratch_dir/moretl/fungal_assembly_pipeline/pipelinetest/00_Raw_Reads
use_conda: true
use_singularity: true
```

#### /config/tools_params.yaml:
This yaml config file holds additional flags per-tool, which are loaded in by the snakemake rules ("/workflow/rules/some_rule.smk").
The values within this yaml file are based on the default parameters for each tool, but can be changed depending on the users preferences. 

```yaml
fastp:
  trim_front1: 0
  trim_tail1: 0
  trim_front2: 0
spades:
  cov_cutoff: 'off'
pilon:
  flank: 10
```
#### /config/pipeline_params.yaml:
This yaml config file holds the hardware allocation (i.e. how many threads, how much memory, etc. for each process), like tools_params.yaml,
these values can be changed, depending on the required necessities per rule. 

```yaml
threads:
  threads_fastp: 1
  threads_spades: 1
  threads_mapping: 1
memory_gb:
  memory_fastp: 4
  memory_spades: 10
  memory_mapping: 8
untime_min:
  default: 30
  fastp: 60
  fastqc: 60
  assembly_time: 240
  GPU_short: 20
  GPU_long: 60
queue:
  default: "cpu-ood"
  v100: "bio-gpu-v100"
  m10: "bio-gpu-m10"
  h100: "bio-gpu-h100"
```
______________
# Output:

______________
# Acknowledgements & Noes:
The Fungal-Assembly-Pipeline is a redesigned pipeline of the Juno Assembly (https://github.com/RIVM-bioinformatics/juno-assembly), specifically designed for fungal assemblies (since the Juno Assembly pipeline is designed for bacteria).
The tools in this pipeline are not benchmarked, and as of 15-12-2026, only the Illumina workflow can be ran.

- Post read trimming quality control, and Post assembly (after polishing) quality control will be added in the near future.
