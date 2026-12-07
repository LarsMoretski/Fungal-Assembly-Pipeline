#!/usr/bin/env bash

## Author:       Lars Moret, intern mycologie 7-12-2026
## Description:  Trim paired-end Illumina reads using FastP
## Usage:        trim_illumina.sh R1 R2 OUT_R1 OUT_R2 THREADS REPORT_PREFIX
##                  This is all done by the pipeline

set -Eeuo pipefail

if [[ $# -ne 5 ]]; then
    echo "Usage: trim_illumina.sh R1 R2 OUT_R1 OUT_R2 THREADS REPORT_PREFIX"
    exit 1
fi

R1="$1"
R2="$2"
OUT_R1="$3"
OUT_R2="$4"
THREADS="$5"

if [[ ! -s "$R1" || ! -s "$R2" ]]; then
    echo "ERROR: Input reads missing or empty."
    exit 1
fi

mkdir -p "$(dirname "$OUT_R1")"
mkdir -p "$(dirname "$OUT_R2")"

fastp -i "$R1" -o "$OUT_R1" -I "$R2" -O "$OUT_R2" --dont_eval_duplication --thread "$THREADS" 
