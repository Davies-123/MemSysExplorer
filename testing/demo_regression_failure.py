
from pathlib import Path
import subprocess
import sys
import yaml

# Current simulation output, NOT the baseline
path = Path("testing/current_outputs/sample_CTT_32nm.yaml")

# Keep an exact backup of the original
original = path.read_bytes()

try:
    # Load the current simulation results
    data = yaml.safe_load(original)

    # Deliberately introduce an incorrect latency
    data["CacheDesign"]["Timing"]["CacheHitLatency_ns"] = 30.0

    path.write_text(yaml.safe_dump(data, sort_keys=False))

    print("\nTesting deliberately incorrect latency...\n", flush=True)

    # Run just the CTT regression test
    result = subprocess.run([
        sys.executable, "-m", "pytest",
        "testing/test_all_arraycharacterization_regression.py",
        "-k", "sample_CTT_32nm",
        "-q"
    ])

    if result.returncode == 1:
        print("\nSUCCESS: Regression test detected the change!")
    else:
        print(f"\nUnexpected pytest exit code: {result.returncode}")

finally:
    # Always restore the original simulation output
    path.write_bytes(original)
    print("Original simulation output restored.")
