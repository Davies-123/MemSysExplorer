
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[1]

BASELINES = ROOT / "testing/baselines/arraycharacterization"
OUTPUTS = ROOT / "testing/current_outputs"


def get_numbers(data, path=""):
    """Extract numerical values from nested YAML data."""
    numbers = {}

    if isinstance(data, dict):
        for key, value in data.items():
            numbers.update(get_numbers(value, f"{path}.{key}"))

    elif isinstance(data, list):
        for i, value in enumerate(data):
            numbers.update(get_numbers(value, f"{path}[{i}]"))

    elif isinstance(data, (int, float)) and not isinstance(data, bool):
        numbers[path] = data

    return numbers


total = 0
changed = 0
max_relative = 0.0
max_absolute_at_zero = 0.0
worst_metric = None

for baseline_file in sorted(BASELINES.rglob("*.yaml")):

    relative = baseline_file.relative_to(BASELINES)
    current_file = OUTPUTS / relative

    with open(baseline_file) as f:
        expected = get_numbers(yaml.safe_load(f))

    with open(current_file) as f:
        actual = get_numbers(yaml.safe_load(f))

    if expected.keys() != actual.keys():
        raise ValueError(f"Different numerical fields: {relative}")

    for metric, expected_value in expected.items():

        actual_value = actual[metric]
        difference = abs(actual_value - expected_value)

        total += 1

        if difference != 0:
            changed += 1

        if expected_value != 0:
            relative_difference = difference / abs(expected_value)

            if relative_difference > max_relative:
                max_relative = relative_difference
                worst_metric = f"{relative}: {metric}"
        else:
            max_absolute_at_zero = max(
                max_absolute_at_zero, difference
            )

print("\n===== NUMERICAL STABILITY REPORT =====")
print(f"Numerical values compared : {total}")
print(f"Values that changed       : {changed}")
print(f"Maximum relative difference: {max_relative:.12e}")
print(f"Maximum difference at zero : {max_absolute_at_zero:.12e}")
print(f"Metric with largest relative change: {worst_metric}")
print("======================================")
