"""Unit tests for deterministic 3D projectile motion solver."""
from __future__ import annotations

import math

from app.router_llm import compute_projectile_solution, offline_mock_3d


def test_ground_launch_custom_gravity():
    ro = offline_mock_3d(
        "A ball is launched from the ground at 20 m/s at an angle of 30 degrees. Take g = 10 m/s²."
    )
    assert ro.params["v0"] == 20.0
    assert ro.params["angle_deg"] == 30.0
    assert ro.params["height"] == 0.0
    assert ro.params["gravity"] == 10.0

    text = "\n".join(ro.steps)
    assert "17.32 m/s" in text
    assert "10.00 m/s" in text
    assert "2.00 s" in text
    assert "34.64 m" in text
    assert "5.00 m" in text


def test_cliff_launch_earth_gravity():
    ro = offline_mock_3d(
        "A projectile is launched from a 15 m cliff at 30 m/s at an angle of 30 degrees. Take g = 9.8 m/s²."
    )
    assert ro.params["height"] == 15.0
    assert ro.params["gravity"] == 9.8
    text = "\n".join(ro.steps)
    assert "3.86 s" in text
    assert "100.16 m" in text
    assert "26.48 m" in text


def test_moon_gravity_preset():
    ro = offline_mock_3d("Launch a ball from the ground on the Moon at 18 m/s at 45 degrees.")
    assert math.isclose(ro.params["gravity"], 1.62, rel_tol=1e-4)
    assert ro.params["height"] == 0.0


def test_vertical_boundary_angle():
    steps, exp = compute_projectile_solution(v0=20.0, angle=90.0, h=0.0, g=10.0)
    assert "0.00 m/s" in steps[0]
    assert "4.00 s" in steps[1]
    assert "0.00 m" in steps[2]
    assert "20.00 m" in steps[3]
    assert "20.00 m" in exp.takeaway
