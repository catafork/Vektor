"""Pydantic schemas and component registry validation for 2D Manimator storyboards."""
from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from pydantic import BaseModel, Field, field_validator

from app.schemas import ExplanationSpec

_CATALOG_PATH = (
    Path(__file__).resolve().parents[1]
    / "engines"
    / "math_2d"
    / "manimater"
    / "catalog.json"
)


def load_valid_components() -> set[str]:
    if not _CATALOG_PATH.exists():
        return {"title_card", "function_plot", "binary_search_tree", "neural_network", "bullet_points", "callout"}
    try:
        items = json.loads(_CATALOG_PATH.read_text(encoding="utf-8"))
        return {str(c["name"]) for c in items if isinstance(c, dict) and "name" in c}
    except Exception:
        return {"title_card", "function_plot", "binary_search_tree", "neural_network", "bullet_points", "callout"}


VALID_COMPONENTS: set[str] = load_valid_components()


class SceneSpec(BaseModel):
    scene_id: str = "scene_01"
    component: str
    narration_note: str = ""
    params: dict[str, Any] = Field(default_factory=dict)

    @field_validator("component")
    @classmethod
    def _sanitize_component(cls, v: str) -> str:
        name = str(v).strip()
        if name in VALID_COMPONENTS:
            return name
        return "bullet_points"


class Storyboard(BaseModel):
    title: str = "2D Simulation"
    explanation: ExplanationSpec = Field(default_factory=ExplanationSpec)
    scenes: list[SceneSpec] = Field(min_length=1, max_length=5)

    @field_validator("scenes")
    @classmethod
    def _normalize_scene_ids(cls, scenes: list[SceneSpec]) -> list[SceneSpec]:
        capped = scenes[:5]
        for idx, sc in enumerate(capped, start=1):
            sc.scene_id = f"scene_{idx:02d}"
        return capped
