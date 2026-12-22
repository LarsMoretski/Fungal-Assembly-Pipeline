#!/usr/bin/env python3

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
    def __init__(self, user_parameters_path: Path, pipeline_dir: Path | None = None):
        self.pipeline_dir = (pipeline_dir or Path(__file__).resolve().parent).resolve()
        self.user_parameters_path = user_parameters_path.expanduser().resolve()
        self.user_parameters: dict[str, Any] = self._load_yaml(self.user_parameters_path)
        self.input_dir = self._required_path("input_dir", must_exist=True)
        self.output_dir = self._required_path("output_dir", must_exist=False)
        self.log_dir = self.input_dir / "logs"
        self.conf_dir = self.input_dir / "conf"
        self.use_conda = self._as_bool(self.user_parameters.get("use_conda", True), "use_conda")
        self.use_singularity = self._as_bool(self.user_parameters.get("use_singularity", True), "use_singularity")
        ## This controlls the maximum number of parallel jobs for Snakemake to run (change this value in user_parameters.yaml, not here!)
        jobs_raw = self.user_parameters.get("number_of_parallel_jobs", 2)
        try:
            self.jobs = int(jobs_raw)
        except (TypeError, ValueError):
            raise ValueError(f"'number_of_parallel_jobs' must be an integer, got {jobs_raw!r}")
        if self.jobs < 1:
            raise ValueError("'number_of_parallel_jobs' must be a positive integer.")
        pipeline_params_path = self.pipeline_dir / "config" / "pipeline_params.yaml"
        self.pipeline_params = self._load_yaml(pipeline_params_path)
        ## The Default parameters are taken from pipeline_params.yaml (default : x), so this is just a safety net if there is nothing filled in
        mem_default_gb = int(self.pipeline_params["memory_gb"]["default"])
        self.default_mem_mb = mem_default_gb * 1024
        self.default_runtime_min = int(self.pipeline_params["runtime_min"]["default"])
        self.default_queue = self.pipeline_params["queue"]["default"]
        ## This part makes the config directory for sample_sheet.yaml 
        self.generated_config_dir = self.output_dir / "config"
        self.generated_config_dir.mkdir(parents=True, exist_ok=True)
        self.sample_sheet = self.generated_config_dir / "sample_sheet.yaml"
        
    @staticmethod
    def _load_yaml(path: Path) -> dict[str, Any]:
        """
        Load a YAML file into a dictionary
        """
        if not path.is_file():
            raise FileNotFoundError(f"Configuration file does not exist at {path}")
        with path.open() as handle:
            data = yaml.safe_load(handle)
        if not isinstance(data, dict):
            raise ValueError(f"Expected a YAML config file in {path}")
        return data

    def _required_path(self, key: str, must_exist: bool) -> Path:
        """
        Reads a path from user_parameters.yaml and validates
        """
        value = self.user_parameters.get(key)
        if not value:
            raise ValueError(f"Missing required setting '{key}' in {self.user_parameters_path}")
        path = Path(value).expanduser().resolve()
        if must_exist and not path.is_dir():
            raise FileNotFoundError(f"'{key}' is not an existing directory in {path}")
        return path

    @staticmethod
    def _as_bool(value: Any, key: str) -> bool:
        """
        Checks if the bools are defined correctly (true or false)
        """
        if isinstance(value, bool):
            return value
        if isinstance(value, str):
            lowered = value.strip().lower()
            if lowered == "true":
                return True
            if lowered == "false":
                return False
        raise ValueError(f"'{key}' must be 'true' or 'false', got {value!r}")
    
    def init_run_dirs(self) -> None:
        """
        Create log and conf dirs in input_dir
        This is needed cause else the submission bricks (since the dirs dont exist)
        """
        self.log_dir.mkdir(parents=True, exist_ok=True)
        self.conf_dir.mkdir(parents=True, exist_ok=True)


    def discover_samples_and_update_config(self) -> Path:
        """
        Discover samples from input_dir (the path specified in user_parameters.yaml) 
        write sample_sheet.yaml, and update user_parameters.yaml with the 'sample_sheet' key 
        so the Snakefile can access it via config['sample_sheet']
        """
        _, self.sample_sheet = discover_and_write(self.input_dir, self.sample_sheet)
        self.user_parameters["sample_sheet"] = str(self.sample_sheet)
        with self.user_parameters_path.open("w") as handle:
            yaml.safe_dump(self.user_parameters, handle, sort_keys=False)
        return self.user_parameters_path


    def create_audit_trail(self) -> Path:
        """
        Preserve the settings and run configs
        """
        audit_dir = self.output_dir / "audit_trail"
        audit_dir.mkdir(parents=True, exist_ok=True)
        for source in (self.user_parameters_path, self.sample_sheet):
            if source.is_file():
                shutil.copy2(source, audit_dir / source.name)

        for name in ("pipeline_params.yaml", "tools_params.yaml"):
            source = self.pipeline_dir / "config" / name
            if source.is_file():
                shutil.copy2(source, audit_dir / name)

        return audit_dir


    def run_snakemake(self) -> None:
        """
        Runs Snakemake, which takes care of SLURM submissions,
        Amount of parallel jobs can be configured in user_parameters.yaml
        Default pipeline parameters are in pipeline_parameters.yaml
            - These can be changed per tool in this file too!
        Errors in the workflow are printed both to a log and stdout
        """
        snakefile = self.pipeline_dir / "Snakefile"
        if not snakefile.is_file():
            raise FileNotFoundError(f"Could not find Snakefile: {snakefile}")
                                                                                        ## Note that in Snakemake v9.27.2, the --cluster and --cluster-logs are depricated. 
        command = [sys.executable, "-m", "snakemake",
            "--snakefile", str(snakefile),
            "--directory", str(self.pipeline_dir),
            "--executor", "slurm",
            "--jobs", str(self.jobs),
            "--configfile", str(self.user_parameters_path),
            "--printshellcmds", "--keep-going", 
            "--rerun-incomplete", "--show-failed-logs", "--slurm-efficiency-report", 
            "--default-resources", f"runtime={self.default_runtime_min}", f"mem_mb={self.default_mem_mb}", f"slurm_partition={self.default_queue}",]

        if self.use_conda:
            command.append("--use-conda")
            command.extend(["--conda-frontend", "mamba"])
        if self.use_singularity:
            command.append("--use-apptainer")
            command.append("--apptainer-args")
            command.append("--nv --bind /mnt/scratch_dir")                          ### might need to go back to this, check with Helixer

        subprocess.run(command, cwd=self.pipeline_dir, check=True)

    def run(self) -> None:
        """
        preps pipeline and executor; makes dirs, discovers samples,
        makes sure the path in user_parameters.yaml is valid, creates the
        audit trail, and at last runs snakemake
        """
        self.init_run_dirs()
        self.discover_samples_and_update_config()
        self.create_audit_trail()
        self.run_snakemake()


def main() -> None:
    parser = argparse.ArgumentParser(description="Run the fungal Illumina assembly pipeline.")
    parser.add_argument("--config", type=Path, default=Path("user_parameters.yaml"), help="path to the user_parameters.yaml, see github if its not working",)
    args = parser.parse_args()

    try:
        pipeline = FungalAssembly(args.config)
        pipeline.run()
    except (FileNotFoundError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(f"ERROR: {error}")


if __name__ == "__main__":
    main()