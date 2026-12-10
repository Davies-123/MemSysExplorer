import yaml
import pytest
import yaml


def test_ctt_total_area():
    with open("tech/ArrayCharacterization/results/test.yaml") as f:
        results = yaml.safe_load(f)

    actual_area = results["CacheDesign"]["Area"]["Total_mm2"]
    expected_area = 0.021807928818253046

    assert actual_area == pytest.approx(expected_area, rel=1e-6)

def test_ctt_cache_hit_latency():
    with open("tech/ArrayCharacterization/results/test.yaml") as f:
        results = yaml.safe_load(f)

    actual_latency = results["CacheDesign"]["Timing"]["CacheHitLatency_ns"]
    expected_latency = 25.200254989708892

    assert actual_latency == pytest.approx(expected_latency, rel=1e-6)

def test_ctt_cache_hit_dynamic_energy():
    with open("tech/ArrayCharacterization/results/test.yaml") as f:
        results = yaml.safe_load(f)

    actual_energy = results["CacheDesign"]["Power"]["CacheHitDynamicEnergy_nJ"]
    expected_energy = 0.105948491072017

    assert actual_energy == pytest.approx(expected_energy, rel=1e-6)


def test_ctt_cache_write_dynamic_energy():
    with open("tech/ArrayCharacterization/results/test.yaml") as f:
        results = yaml.safe_load(f)
    actual_energy = results["CacheDesign"]["Power"]["CacheWriteDynamicEnergy_nJ"]
    expected_energy = 0.005113725936087259

    assert actual_energy == pytest.approx(expected_energy, rel=1e-6)