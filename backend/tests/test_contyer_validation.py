"""Unit tests for Contyer3DAdapter parameter whitelisting and bounds validation."""
from __future__ import annotations

import pytest

from app.engines.contyer_3d import Contyer3DAdapter


def test_validate_request_ignores_metadata_keys():
    adapter = Contyer3DAdapter()
    cleaned = adapter.validate_request({
        "params": {
            "v0": 25,
            "angle_deg": 45,
            "height": 0,
            "gravity": 9.8,
            "topic": "A ball is launched from the ground...",
            "extra_unused": "ignored",
        }
    })
    assert cleaned == {"v0": 25.0, "angle_deg": 45.0, "height": 0.0, "gravity": 9.8}


def test_validate_request_rejects_invalid_bounds():
    adapter = Contyer3DAdapter()
    with pytest.raises(ValueError, match="v0"):
        adapter.validate_request({"params": {"v0": -5}})
    with pytest.raises(ValueError, match="gravity"):
        adapter.validate_request({"params": {"gravity": 0}})
    with pytest.raises(ValueError, match="height"):
        adapter.validate_request({"params": {"height": -2}})
    with pytest.raises(ValueError, match="angle_deg"):
        adapter.validate_request({"params": {"angle_deg": 120}})
