#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SIM_DIR="$ROOT_DIR/tech/ArrayCharacterization"
OUTPUT="$SIM_DIR/results/test.yaml"

# Remove the previous generated result
rm -f "$OUTPUT"

# Run the C++ simulator
cd "$SIM_DIR"
./msxac sample_configs/sample_CTT_32nm.yaml

# Make sure fresh results were generated
test -f "$OUTPUT"

# Run our Python regression tests
cd "$ROOT_DIR"
python -m pytest testing/test_arraycharacterization_regression.py -v

