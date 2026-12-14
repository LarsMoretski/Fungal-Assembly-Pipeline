#!/usr/bin/env bash

#SBATCH --job-name=fungal_assembly
#SBATCH --partition=cpu-ood
#SBATCH --cpus-per-task=1
#SBATCH --mem=10G
#SBATCH --time=02:00:00
#SBATCH --output=logs/controller_%j.out
#SBATCH --error=logs/controller_%j.err

set -euo pipefail

cd "${SLURM_SUBMIT_DIR:?SLURM_SUBMIT_DIR is not set}"

python fungal_pipeline_wrapper.py --submission-config user_parameters.yaml
