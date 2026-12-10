
#!/usr/bin/env bash
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SIM="$ROOT/tech/ArrayCharacterization"

CONFIGS="$SIM/sample_configs"
RESULTS="$SIM/results"

BASELINES="$ROOT/testing/baselines/arraycharacterization"
OUTPUTS="$ROOT/testing/current_outputs"
LOGS="$ROOT/testing/msxac_results"

mkdir -p "$BASELINES" "$OUTPUTS" "$LOGS"

total=0
captured=0
skipped=0
failed=0

# Process every sample configuration
while IFS= read -r config; do

    relative="${config#$CONFIGS/}"
    name="${relative%.yaml}"

    baseline="$BASELINES/$name.yaml"
    output="$OUTPUTS/$name.yaml"
    log="$LOGS/$name.out"

    total=$((total + 1))

    mkdir -p "$(dirname "$baseline")" \
             "$(dirname "$output")" \
             "$(dirname "$log")"

    echo "Configuration: $relative"

    # Do not rerun configurations with existing baselines
    if [[ -s "$baseline" ]]; then
        echo "  SKIP: Baseline already exists"
        skipped=$((skipped + 1))
        continue
    fi

    # Do not overwrite an existing empty or invalid baseline
    if [[ -e "$baseline" ]]; then
        echo "  FAIL: Existing baseline is empty"
        failed=$((failed + 1))
        continue
    fi

    # Determine the simulator's output filename
    case "$relative" in
        sample_FeFET_32nm.yaml)
            generated="$RESULTS/sample_FeFET_32nm_result.yaml"
            ;;
        sample_RRAM_32nm.yaml)
            generated="$RESULTS/sample_RRAM_32nm_result.yaml"
            ;;
        *)
            generated="$RESULTS/test.yaml"
            ;;
    esac

    # Remove stale results before executing simulation
    rm -f "$generated" "$output"

    # Run MemSysExplorer
    if ! (
        cd "$SIM" &&
        ./msxac "sample_configs/$relative"
    ) > "$log" 2>&1; then
        echo "  FAIL: Simulation failed"
        failed=$((failed + 1))
        continue
    fi

    # Verify that the simulator generated YAML results
    if [[ ! -s "$generated" ]]; then
        echo "  FAIL: YAML results not generated"
        failed=$((failed + 1))
        continue
    fi

    # Save current simulation results
    if ! cp "$generated" "$output"; then
        echo "  FAIL: Could not save simulation output"
        failed=$((failed + 1))
        continue
    fi

    # Capture trusted baseline
    if ! cp "$output" "$baseline"; then
        echo "  FAIL: Could not save baseline"
        failed=$((failed + 1))
        continue
    fi

    echo "  PASS: Baseline captured"
    captured=$((captured + 1))

done < <(find "$CONFIGS" -type f -name "*.yaml" | sort)

echo
echo "=================================="
echo "  BASELINE CAPTURE SUMMARY"
echo "=================================="
echo "Total configurations : $total"
echo "New baselines        : $captured"
echo "Existing baselines   : $skipped"
echo "Failed               : $failed"
echo "=================================="

if [[ "$total" -eq 0 || "$failed" -gt 0 ]]; then
    exit 1
fi

exit 0
