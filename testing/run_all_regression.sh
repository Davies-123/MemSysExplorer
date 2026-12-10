
#!/usr/bin/env bash
set -uo pipefail


ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SIM="$ROOT/tech/ArrayCharacterization"

CONFIGS="$SIM/sample_configs"
RESULTS="$SIM/results"

BASELINES="$ROOT/testing/baselines/arraycharacterization"
OUTPUTS="$ROOT/testing/current_outputs"
LOGS="$ROOT/testing/msxac_results"

mkdir -p "$OUTPUTS" "$LOGS"

total=0
passed=0
failed=0

echo "=================================="
echo " MemSysExplorer Regression Testing"
echo "=================================="

# Ensure simulator exists
if [[ ! -x "$SIM/msxac" ]]; then
    echo "ERROR: Simulator executable not found."
    exit 1
fi

while IFS= read -r config; do

    relative="${config#$CONFIGS/}"
    name="${relative%.yaml}"

    baseline="$BASELINES/$name.yaml"
    output="$OUTPUTS/$name.yaml"
    log="$LOGS/$name.out"

    total=$((total + 1))

    mkdir -p "$(dirname "$output")" \
             "$(dirname "$log")"

    echo "Running: $relative"

    # Check that trusted baseline exists
    if [[ ! -s "$baseline" ]]; then
        echo "  FAIL: Trusted baseline missing"
        rm -f "$output"
        failed=$((failed + 1))
        continue
    fi

    # Handle simulator output filename differences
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

    # Remove previous generated/current results
    rm -f "$generated" "$output"

    # Execute the C++ simulator
    if ! (
        cd "$SIM" &&
        ./msxac "sample_configs/$relative"
    ) > "$log" 2>&1; then
        echo "  FAIL: Simulation execution failed"
        failed=$((failed + 1))
        continue
    fi

    # Check that new YAML output exists
    if [[ ! -s "$generated" ]]; then
        echo "  FAIL: No fresh YAML result"
        failed=$((failed + 1))
        continue
    fi

    # Preserve current result for regression comparison
    if ! cp "$generated" "$output"; then
        echo "  FAIL: Could not save result"
        failed=$((failed + 1))
        continue
    fi

    echo "  PASS: Fresh result generated"
    passed=$((passed + 1))

done < <(find "$CONFIGS" -type f -name "*.yaml" | sort)

echo
echo "========== SIMULATION SUMMARY =========="
echo "Total configurations: $total"
echo "Successful: $passed"
echo "Failed: $failed"
echo "========================================"

if [[ "$total" -eq 0 || "$failed" -ne 0 ]]; then
    echo "ERROR: Simulation stage incomplete."
    exit 1
fi

echo
echo "========== REGRESSION TESTS =========="

cd "$ROOT" || exit 1

python -m pytest \
    testing/test_all_arraycharacterization_regression.py \
    -v -s

exit $?
