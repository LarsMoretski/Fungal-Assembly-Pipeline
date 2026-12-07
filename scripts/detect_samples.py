
#!/usr/bin/env python3

## Author:       Lars Moret, intern mycologie 7-12-2026
## Description:  Discover and classify sequencing reads to matching pairs
## Usage:        Imported by the Snakefile

## Import packages
import re
import sys
from pathlib import Path
from collections import defaultdict

## Define the pattern for Illumina reads, based on the
## same naming template as V186-01_S3_R1_001.fastq.gz
ILLUMINA_PATTERN = re.compile(
    r"^(?P<sample>.+?)_S(?P<position>\d+)_"
    r"R(?P<read>[12])_(?P<bin>\d+)"
    r"\.(?:fastq|fq)(?:\.gz)?$")

## define functions
def detect_samples(input_dir):
    INPUT_DIR = Path(input_dir)
    if not INPUT_DIR.is_dir():
        raise FileNotFoundError(f"indir does not exist, can't find {INPUT_DIR}")

    ILLUMINA_READS = defaultdict(lambda: defaultdict(lambda: defaultdict(dict)))
    NANOPORE_READS = defaultdict(list)
    DISCOVERY_ERRORS = []
    INVALID_BINS = set()

    for file in sorted(INPUT_DIR.iterdir()):
        if not file.is_file():
            continue

        if not file.name.endswith((".fastq", ".fastq.gz", ".fq", ".fq.gz")):
            continue

        match = ILLUMINA_PATTERN.match(file.name)

        if match:
            sample = match.group("sample")
            position = match.group("position")
            bin_id = match.group("bin")
            read = match.group("read")
            bin_key = (sample, position, bin_id)
            pair = ILLUMINA_READS[sample][position][bin_id]

            if read in pair:
                DISCOVERY_ERRORS.append(f"Duplicates found, {read}: {file.name}")
                INVALID_BINS.add(bin_key)
                continue

            pair[read] = str(file)

        else:
            ## prov. nanopore string classifier
            sample = re.sub(r"\.(?:fastq|fq)(?:\.gz)?$","", file.name)
            NANOPORE_READS[sample].append(str(file))

    VALID_ILLUMINA_READS = {}
    for sample, positions in ILLUMINA_READS.items():
        for position, bins in positions.items():
            for bin_id, reads in bins.items():
                bin_key = (sample, position, bin_id)
                if bin_key in INVALID_BINS:
                    continue

                if "1" not in reads or "2" not in reads:
                    DISCOVERY_ERRORS.append(f"{sample} is incomplete, S{position}, bin {bin_id}")
                    continue

                VALID_ILLUMINA_READS.setdefault(sample, {}).setdefault(position, {})[bin_id] = reads

    return (VALID_ILLUMINA_READS, NANOPORE_READS, DISCOVERY_ERRORS)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: detect_samples.py INPUT_DIR")

    try:
        VALID_ILLUMINA_READS, NANOPORE_READS, DISCOVERY_ERRORS = (detect_samples(sys.argv[1]))
        n_illumina_samples = len(VALID_ILLUMINA_READS)
        n_illumina_bins = sum(len(bins) for positions in VALID_ILLUMINA_READS.values() for bins in positions.values())
        n_nanopore_files = sum(len(files) for files in NANOPORE_READS.values())

        print("Sequencing file discovery completed:")
        print(f"    Illumina samples: {n_illumina_samples}")
        print(f"    Valid Illumina bins: {n_illumina_bins}")
        print(f"    Nanopore files: {n_nanopore_files}")

        if DISCOVERY_ERRORS:
            print(f"{len(DISCOVERY_ERRORS)} discovery errors found:")
            
        else:
            print("No discovery errors found.")

    except FileNotFoundError as error:
        sys.exit(str(error))
