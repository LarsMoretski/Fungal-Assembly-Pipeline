#!/usr/bin/env python3
"""Discover, validate and record Illumina FASTQ read pairs."""

import re
from collections import defaultdict
from pathlib import Path
import yaml


LANE_PATTERN = re.compile(
    r"^(?P<isolate>.+?)_S(?P<position>\d+)_"
    r"R(?P<read>[12])_(?P<bin>\d+)\.(?:fastq|fq)(?:\.gz)?$",
    re.IGNORECASE)
SIMPLE_PATTERN = re.compile(r"^(?P<sample>.+?)_R(?P<read>[12])\.(?:fastq|fq)(?:\.gz)?$", re.IGNORECASE,)
FASTQ_SUFFIXES = (".fastq", ".fastq.gz", ".fq", ".fq.gz")


def detect_samples(input_dir):
    """Find FASTQ files and group them into R1/R2 pairs.
    Returns:
        samples: Dictionary containing detected read files.
        errors: List of discovery errors.
    """
    input_dir = Path(input_dir).expanduser().resolve()

    if not input_dir.is_dir():
        raise FileNotFoundError(f"Input directory does not exist: {input_dir}")

    pair_files = defaultdict(dict)
    errors = []

    fastq_files = sorted(path for path in input_dir.iterdir() if path.is_file() and path.name.lower().endswith(FASTQ_SUFFIXES))

    if not fastq_files:
        raise RuntimeError(f"No FASTQ files found in {input_dir}")

    for path in fastq_files:
        match = LANE_PATTERN.match(path.name)

        if match:
            sample_id = (f"{match.group('isolate')}_S" f"{match.group('position')}_" f"{match.group('bin')}")
            read = match.group("read")

        else:
            match = SIMPLE_PATTERN.match(path.name)
            if match:
                sample_id = match.group("sample")
                read = match.group("read")
            else:
                errors.append(f"Unrecognised FASTQ filename: {path.name}")
                continue

        if read in pair_files[sample_id]:
            previous = pair_files[sample_id][read]
            errors.append(f"Duplicate R{read} for sample '{sample_id}': " f"{previous.name} and {path.name}")
            continue

        pair_files[sample_id][read] = path.resolve()

    return pair_files, errors


def validate_samples(pair_files, errors=None):
    """Validate detected read pairs and return the sample dictionary.

    Every sample must contain exactly one R1 and one R2.
    """
    if errors is None:
        errors = []

    samples = {}

    for sample_id, reads in sorted(pair_files.items()):
        missing = [read for read in ("1", "2") if read not in reads]
        if missing:
            missing_names = ", ".join(f"R{read}" for read in missing)
            errors.append(f"Incomplete pair for '{sample_id}': " f"missing {missing_names}")
            continue

        samples[sample_id] = {"R1": str(reads["1"]), "R2": str(reads["2"]),}

    if errors:
        message = ("FASTQ discovery found problem(s):\n  - "
            + "\n  - ".join(errors))
        raise RuntimeError(message)

    if not samples:
        raise RuntimeError("No complete Illumina R1/R2 pairs were discovered.")

    print("FASTQ discovery completed:")
    print(f"  Independent read pairs: {len(samples)}")

    for sample_id in samples:
        print(f"  - {sample_id}")

    return samples


def write_sample_sheet(samples, output_path):
    """Write validated samples to a YAML sample sheet."""
    if not samples:
        raise ValueError("Cannot write an empty sample sheet.")

    output_path = Path(output_path).expanduser().resolve()
    output_path.parent.mkdir(parents=True, exist_ok=True)

    with output_path.open("w") as handle:
        yaml.safe_dump(samples, handle, sort_keys=False, default_flow_style=False,)

    print(f"Sample sheet written to: {output_path}")
    return output_path


def discover_and_write(input_dir, output_path):
    """Run discovery, validation and sample-sheet generation."""
    pair_files, errors = detect_samples(input_dir)
    samples = validate_samples(pair_files, errors)

    sample_sheet = write_sample_sheet(samples, output_path)

    return samples, sample_sheet
