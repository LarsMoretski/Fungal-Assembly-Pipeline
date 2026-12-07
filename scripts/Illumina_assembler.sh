#!/usr/bin/env bash

## Author:       Lars Moret, intern mycologie 7-12-2026
## Description:  De novo assembly of trimmed Illumina reads using SPAdes
## Usage:        assemble.sh INPUT_DIR OUTPUT_DIR

set -Eeuo pipefail

R1="$1"
R2="$2"
CONTIGS="$3"
SCAFFOLDS="$4"
THREADS="$5"
MEMORY="$6"

mkdir -p "$(dirname "$CONTIGS")"

temp_dir="${CONTIGS%.fasta}_spades_tmp"
rm -rf -- "$temp_dir"
mkdir -p "$temp_dir"

spades.py --pe1-1 "$R1" --pe1-2 "$R2" -o "$temp_dir" -t "$THREADS" -m "$MEMORY"

if [[ ! -s "$temp_dir/contigs.fasta" ]]; then
    echo "ERROR: SPAdes did not produce contigs."
    exit 1
fi

cp "$temp_dir/contigs.fasta" "$CONTIGS"
cp "$temp_dir/scaffolds.fasta" "$SCAFFOLDS"

rm -rf -- "$temp_dir"