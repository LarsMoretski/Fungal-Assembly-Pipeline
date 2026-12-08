#!/usr/bin/env bash
#SBATCH --job-name=pipelinetest_fastp
#SBATCH --output=pipelinetest_fastp_%j.log
#SBATCH --error=pipelinetest_fastp_%j.err
#SBATCH --time=01:00:00
#SBATCH --cpus-per-task=1
#SBATCH --mem=16G
#SBATCH --account=rivm
#SBATCH --partition=cpu-medium

source ~/miniconda3/etc/profile.d/conda.sh

cd $SLURM_SUBMIT_DIR

snakemake --cores $SLURM_CPUS_PER_TASK --use-conda