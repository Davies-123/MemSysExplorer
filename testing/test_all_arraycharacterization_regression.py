
import math
from pathlib import Path

import pytest
import yaml


# Locate directories relative to the repository root
ROOT = Path(__file__).resolve().parents[1]

CONFIG_DIR = ROOT / "tech/ArrayCharacterization/sample_configs"
BASELINE_DIR = ROOT / "testing/baselines/arraycharacterization"
OUTPUT_DIR = ROOT / "testing/current_outputs"

# Find every sample configuration, including subdirectories
CONFIGS = sorted(CONFIG_DIR.rglob("*.yaml"))


def load_yaml(path):
    """Read a YAML file into a Python dictionary."""
    with open(path) as f:
        return yaml.safe_load(f)


def compare_results(expected, actual, path="root"):
    """
    Compare all fields recursively.
    Return the number of numerical metrics checked.
    """

    # Compare dictionaries
    if isinstance(expected, dict):
        assert isinstance(actual, dict), f"{path}: Expected dictionary"

        missing = expected.keys() - actual.keys()
        extra = actual.keys() - expected.keys()

        assert not missing, f"{path}: Missing fields: {missing}"
        assert not extra, f"{path}: Unexpected fields: {extra}"

        count = 0

        for key in expected:
            count += compare_results(
                expected[key],
                actual[key],
                f"{path}.{key}"
            )

        return count

    # Compare lists
    if isinstance(expected, list):
        assert isinstance(actual, list), f"{path}: Expected list"
        assert len(expected) == len(actual), f"{path}: List length changed"

        return sum(
            compare_results(e, a, f"{path}[{i}]")
            for i, (e, a) in enumerate(zip(expected, actual))
        )

    # Compare numbers
    if isinstance(expected, (int, float)) and not isinstance(expected, bool):
        assert isinstance(actual, (int, float)) and not isinstance(actual, bool), (
            f"{path}: Expected a numerical value"
        )

        assert math.isfinite(expected), f"{path}: Invalid baseline value"
        assert math.isfinite(actual), f"{path}: Invalid actual value"

        if isinstance(expected, int) and isinstance(actual, int):
            assert actual == expected, (
                f"{path}: Expected {expected}, got {actual}"
            )
        else:
            assert actual == pytest.approx(
                expected, rel=1e-6, abs=1e-12
            ), f"{path}: Expected {expected}, got {actual}"

        return 1

    # Compare other values exactly
    assert actual == expected, (
        f"{path}: Expected {expected!r}, got {actual!r}"
    )

    return 0


def test_all_sample_configs_have_results():
    """Ensure every sample has a baseline and current output."""
    assert CONFIGS, "No sample configurations found"

    for config in CONFIGS:
        relative = config.relative_to(CONFIG_DIR)

        baseline = BASELINE_DIR / relative
        output = OUTPUT_DIR / relative

        assert baseline.is_file(), f"Missing baseline: {relative}"
        assert output.is_file(), f"Missing output: {relative}"


@pytest.mark.parametrize(
    "config",
    CONFIGS,
    ids=[str(p.relative_to(CONFIG_DIR)) for p in CONFIGS]
)
def test_simulation_regression(config):
    """Compare every saved metric against its trusted baseline."""

    relative = config.relative_to(CONFIG_DIR)

    baseline_path = BASELINE_DIR / relative
    output_path = OUTPUT_DIR / relative

    assert baseline_path.is_file(), f"Missing baseline: {relative}"
    assert output_path.is_file(), f"Missing output: {relative}"

    expected = load_yaml(baseline_path)
    actual = load_yaml(output_path)

    assert expected is not None, f"Empty baseline: {relative}"
    assert actual is not None, f"Empty output: {relative}"

    metric_count = compare_results(expected, actual)

    assert metric_count > 0, f"No numerical metrics found: {relative}"

    print(
        f"\nPASS: {relative} "
        f"({metric_count} numerical metrics checked)"
    )
