"""Unit tests for render cache key determinism."""
from __future__ import annotations

from app.cache import cache_key


def test_cache_key_independent_of_param_insertion_order():
    k1 = cache_key("3d_contyer", "projectile_motion", {"v0": 20.0, "angle_deg": 30.0, "height": 0.0, "gravity": 10.0})
    k2 = cache_key("3d_contyer", "projectile_motion", {"gravity": 10.0, "height": 0.0, "angle_deg": 30.0, "v0": 20.0})
    assert k1 == k2
    assert len(k1) == 64


def test_cache_key_changes_when_engine_or_param_changes():
    base = cache_key("3d_contyer", "projectile_motion", {"v0": 20.0})
    diff_val = cache_key("3d_contyer", "projectile_motion", {"v0": 25.0})
    diff_eng = cache_key("2d_math", "projectile_motion", {"v0": 20.0})
    assert base != diff_val
    assert base != diff_eng
