#!/usr/bin/env bash

# Text file with one sample ID per line
SAMPLE_LIST="samples.txt"

# Local target directory on HPC
LOCAL_DIR="/home/moretl/my_scratch_dir/fungal_assembly_pipeline/pipelinetest/00_raw_reads"

mkdir -p "$LOCAL_DIR"

# Run `iinit` before this script

while read -r sample; do
    # Skip empty lines or comment lines
    [ -z "$sample" ] && continue
    [[ "$sample" =~ ^# ]] && continue

    echo "Processing sample: $sample"

    iquest "SELECT DATA_NAME, COLL_NAME WHERE DATA_NAME LIKE '%${sample}%'" | \
    awk '
        /^DATA_NAME/ {name=$3}
        /^COLL_NAME/ {coll=$3; print coll "/" name}
    ' | while read -r path; do

        # Only pull *.fastq.gz files
        case "$path" in
            *.fastq.gz)
                echo "  Found FASTQ: $path"
                echo "  Pulling..."
                iget "$path" "$LOCAL_DIR/" || echo "  WARNING: could not get $path"
                ;;
            *)
                echo "  Skipping non-FASTQ: $path"
                ;;
        esac

    done

done < "$SAMPLE_LIST"