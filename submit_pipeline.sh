#!/usr/bin/env bash
set -euo pipefail

PIPELINE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PIPELINE_DIR"

LOG_DIR="$(python - <<'PY'
import yaml
from pathlib import Path

with open("user_parameters.yaml") as f:
    config = yaml.safe_load(f)

print(Path(config["input_dir"]).expanduser().resolve() / "conf")
PY
)"

mkdir -p "$LOG_DIR"

sbatch \
  --output="$LOG_DIR/controller_%j.out" \
  --error="$LOG_DIR/controller_%j.err" \
  "$PIPELINE_DIR/SLURM_submission.sh"