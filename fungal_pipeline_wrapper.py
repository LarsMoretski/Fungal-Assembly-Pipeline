#!/usr/bin/env python3
"""Entry point and run manager for the fungal Illumina assembly pipeline.

Expected user configuration (YAML):
    input_dir: /path/to/fastq_files
    output_dir: /path/to/results
    use_conda: true
    use_singularity: true

FASTQ naming conventions currently recognised:
    sample_R1.fastq[.gz] / sample_R2.fastq[.gz]
    sample_S3_R1_001.fastq[.gz] / sample_S3_R2_001.fastq[.gz]

Each R1/R2 pair is treated as an independent Snakemake sample. Files are
searched for in the top level of input_dir (not recursively).
"""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Any

PIPELINE_ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(PIPELINE_ROOT / "scripts"))

from sample_discovery import discover_and_write
import yaml


class FungalAssembly:
    """Prepare inputs/configuration and launch the Snakemake workflow."""

    def __init__(self, submission_config: Path, pipeline_dir: Path | None = None):
        self.pipeline_dir = (pipeline_dir or Path(__file__).resolve().parent).resolve()
        self.submission_config = submission_config.expanduser().resolve()
        self.submission: dict[str, Any] = self._load_yaml(self.submission_config)

        self.input_dir = self._required_path("input_dir", must_exist=True)
        self.output_dir = self._required_path("output_dir", must_exist=False)
        self.use_conda = self._as_bool(self.submission.get("use_conda", True), "use_conda")
        self.use_singularity = self._as_bool(
            self.submission.get("use_singularity", True), "use_singularity"
        )
        self.jobs = int(self.submission.get("jobs", 20))
        if self.jobs < 1:
            raise ValueError("'jobs' must be a positive integer.")

        self.generated_config_dir = self.output_dir / "config"
        self.sample_sheet = self.generated_config_dir / "sample_sheet.yaml"
        self.user_parameters = self.generated_config_dir / "user_parameters.yaml"

    @staticmethod
    def _load_yaml(path: Path) -> dict[str, Any]:
        if not path.is_file():
            raise FileNotFoundError(f"Configuration file does not exist: {path}")
        with path.open() as handle:
            data = yaml.safe_load(handle)
        if not isinstance(data, dict):
            raise ValueError(f"Expected a YAML mapping in {path}")
        return data

    def _required_path(self, key: str, must_exist: bool) -> Path:
        value = self.submission.get(key)
        if not value:
            raise ValueError(f"Missing required setting '{key}' in {self.submission_config}")
        path = Path(value).expanduser().resolve()
        if must_exist and not path.is_dir():
            raise FileNotFoundError(f"'{key}' is not an existing directory: {path}")
        return path

    @staticmethod
    def _as_bool(value: Any, key: str) -> bool:
        if isinstance(value, bool):
            return value
        if isinstance(value, str):
            lowered = value.strip().lower()
            if lowered in {"true", "yes", "1"}:
                return True
            if lowered in {"false", "no", "0"}:
                return False
        raise ValueError(f"'{key}' must be true or false, got {value!r}")


    def write_user_parameters(self) -> Path:
        """Write the run-specific config consumed by the root Snakefile."""
        parameters = {
            "input_dir": str(self.input_dir),
            "output_dir": str(self.output_dir),
            "sample_sheet": str(self.sample_sheet),
        }
        with self.user_parameters.open("w") as handle:
            yaml.safe_dump(parameters, handle, sort_keys=False)

        print(f"Run parameters written to: {self.user_parameters}")
        return self.user_parameters

    def create_audit_trail(self) -> Path:
        """Preserve the user settings and generated run configuration."""
        audit_dir = self.output_dir / "audit_trail"
        audit_dir.mkdir(parents=True, exist_ok=True)

        files_to_copy = [self.submission_config, self.sample_sheet, self.user_parameters]
        for source in files_to_copy:
            if source.is_file():
                shutil.copy2(source, audit_dir / source.name)

        # Keep copies of the fixed pipeline settings when they are present.
        for name in ("pipeline_params.yaml", "tools_params.yaml"):
            source = self.pipeline_dir / "config" / name
            if source.is_file():
                shutil.copy2(source, audit_dir / name)

        # Record the exact Git revision when this directory is a Git checkout.
        try:
            revision = subprocess.run(
                ["git", "-C", str(self.pipeline_dir), "rev-parse", "HEAD"],
                check=True, capture_output=True, text=True,
            ).stdout.strip()
            (audit_dir / "git_revision.txt").write_text(revision + "\n")
        except (FileNotFoundError, subprocess.CalledProcessError):
            pass

        print(f"Audit files saved to: {audit_dir}")
        return audit_dir

    def run_snakemake(self) -> None:
        """Run Snakemake using its modern SLURM executor plugin.

        Requires Snakemake >= 8.6 and snakemake-executor-plugin-slurm in the
        controller environment. Rule-level CPU, memory, runtime and partition
        requests remain defined in pipeline_params.yaml and the Snakefile.
        """
        snakefile = self.pipeline_dir / "Snakefile"
        if not snakefile.is_file():
            raise FileNotFoundError(f"Could not find Snakefile: {snakefile}")

        command = [
            sys.executable, "-m", "snakemake",
            "--snakefile", str(snakefile),
            "--directory", str(self.pipeline_dir),
            "--executor", "slurm",
            "--jobs", str(self.jobs),
            "--configfile", str(self.user_parameters),
            "--printshellcmds",
            "--keep-going",
            "--rerun-incomplete",]

        if self.use_conda:
            command.append("--use-conda")
            command.extend(["--conda-frontend", "mamba"])
        if self.use_singularity:
            command.append("--use-apptainer")
            command.append("--apptainer-args=--nv")

        print("Starting Snakemake with the SLURM executor:")
        print(" ".join(command))
        subprocess.run(command, cwd=self.pipeline_dir, check=True)

    def run(self) -> None:
        """Prepare the pipeline and execute the Snakemake workflow."""
        _, self.sample_sheet = discover_and_write(self.input_dir, self.sample_sheet)
            
        self.write_user_parameters()
        self.create_audit_trail()
        self.run_snakemake()

def main() -> None:
    parser = argparse.ArgumentParser(description="Run the fungal Illumina assembly pipeline.")
    parser.add_argument("--submission-config", type=Path, default=Path("user_submission_sheet.yaml"), help="YAML file containing input_dir, output_dir and deployment settings.",)
    args = parser.parse_args()

    try:
        pipeline = FungalAssembly(args.submission_config)
        pipeline.run()
    except (FileNotFoundError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(f"ERROR: {error}")


if __name__ == "__main__":
    main()
