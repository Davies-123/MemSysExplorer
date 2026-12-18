#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SIM_DIR="$ROOT/tech/ArrayCharacterization"
BASELINE_DIR="$ROOT/testing/baselines/arraycharacterization"
OUTPUT_DIR="$ROOT/testing/current_outputs"
LOG_DIR="$ROOT/testing/msxac_results"

# Six representative memory technologies for our CI demo.
CONFIGS=(
  "sample_CTT_32nm.yaml"
  "sample_RRAM_32nm.yaml"
  "sample_FeFET_32nm.yaml"
  "sample_srams/samplesram_32nm.yaml"
  "sample_edram1ts/sampleedram1t_32nm.yaml"
  "sample_STTRAM_32nm.yaml"
)

if [[ ! -x "$SIM_DIR/msxac" ]]; then
  echo "ERROR: Simulator executable not found."
  echo "Build it first with: make -C tech/ArrayCharacterization"
  exit 1
fi

mkdir -p "$OUTPUT_DIR" "$LOG_DIR"

echo "=========================================="
echo " MemSysExplorer Quick Regression Demo"
echo " Running 6 of 24 sample configurations"
echo "=========================================="

for config in "${CONFIGS[@]}"; do
  baseline="$BASELINE_DIR/$config"
  input="$SIM_DIR/sample_configs/$config"
  current="$OUTPUT_DIR/$config"
  log="$LOG_DIR/${config%.yaml}.out"

  case "$config" in
    sample_FeFET_32nm.yaml)
      generated="$SIM_DIR/results/sample_FeFET_32nm_result.yaml"
      ;;
    sample_RRAM_32nm.yaml)
      generated="$SIM_DIR/results/sample_RRAM_32nm_result.yaml"
      ;;
    *)
      generated="$SIM_DIR/results/test.yaml"
      ;;
  esac

  if [[ ! -f "$baseline" || ! -f "$input" ]]; then
    echo "ERROR: Missing baseline or sample configuration: $config"
    exit 1
  fi

  mkdir -p "$(dirname "$current")" "$(dirname "$log")"

  # Prevent stale results from being mistaken for fresh results.
  rm -f "$generated" "$current"

  echo ""
  echo "Running: $config"

  if ! (cd "$SIM_DIR" && ./msxac "sample_configs/$config" > "$log" 2>&1); then
    echo "FAILED: Simulator error for $config"
    tail -n 30 "$log"
    exit 1
  fi

  if [[ ! -f "$generated" ]]; then
    echo "FAILED: No new result YAML produced for $config"
    tail -n 30 "$log"
    exit 1
  fi

  cp "$generated" "$current"
  echo "SUCCESS: Fresh result captured."
done

echo ""
echo "=========================================="
echo " Running 6 numerical regression tests"
echo "=========================================="

cd "$ROOT"

if [[ -x "$ROOT/.venv/bin/python" ]]; then
  PYTHON_CMD="$ROOT/.venv/bin/python"
else
  PYTHON_CMD="$(command -v python3)"
fi

"$PYTHON_CMD" -m pytest testing/test_all_arraycharacterization_regression.py \
  -v -s \
  -k "sample_CTT_32nm or sample_RRAM_32nm or sample_FeFET_32nm or samplesram_32nm or sampleedram1t_32nm or sample_STTRAM_32nm"

echo ""
echo "SUCCESS: All 6 demo regression tests passed."
