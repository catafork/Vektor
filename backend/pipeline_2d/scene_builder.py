"""Generates isolated runnable Manim scene scripts from Storyboard SceneSpecs."""
from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from pipeline_2d.schemas import SceneSpec

MANIMATER_DIR = Path(__file__).resolve().parents[1] / "engines" / "math_2d" / "manimater"

_SCENE_TEMPLATE = '''import json
import sys
from pathlib import Path

_MANIMATER_DIR = {manimater_dir!r}
if _MANIMATER_DIR not in sys.path:
    sys.path.insert(0, _MANIMATER_DIR)

from manim import Scene, config
from manimate import registry, theme
from manimate.components import load_all
from manimate.ctx import Ctx

config.background_color = theme.BG


class VektorScene(Scene):
    def construct(self) -> None:
        load_all()
        component_name = {component!r}
        raw_params = json.loads({params_json!r})
        seconds = float({seconds!r})

        comp = registry.get(component_name)
        if comp is None:
            comp = registry.get("title_card")
            raw_params = {{"title": component_name, "subtitle": {note!r}}}

        clean, errors = registry.validate_params(comp, raw_params)
        if errors:
            clean = dict(comp.example)

        self.camera.background_color = theme.BG
        ctx = Ctx(self, seconds)
        comp.fn(ctx, **clean)
        ctx.finish()
'''

_FALLBACK_TEMPLATE = '''from manim import DOWN, FadeIn, Scene, Text, VGroup, config

config.background_color = "#0B0C0F"


class FallbackCardScene(Scene):
    def construct(self) -> None:
        title = Text({title!r}, font_size=36, color="#FF6B2C", weight="BOLD")
        body = Text({body!r}, font_size=24, color="#F4F5F7")
        grp = VGroup(title, body).arrange(DOWN, buff=0.45)
        self.play(FadeIn(grp), run_time=0.6)
        self.wait(2.4)
'''


def write_scene_script(
    scene: SceneSpec,
    job_dir: Path,
    seconds: float = 4.5,
) -> Path:
    """Write an isolated Manim scene script (e.g. scene_01.py) into job_dir."""
    script_path = job_dir / f"{scene.scene_id}.py"
    code = _SCENE_TEMPLATE.format(
        manimater_dir=str(MANIMATER_DIR),
        component=scene.component,
        params_json=json.dumps(scene.params),
        seconds=seconds,
        note=scene.narration_note[:120],
    )
    script_path.write_text(code, encoding="utf-8")
    return script_path


def write_fallback_script(
    scene: SceneSpec,
    job_dir: Path,
) -> Path:
    """Write a minimal Text-only fallback card script if a component render fails."""
    script_path = job_dir / f"{scene.scene_id}_fallback.py"
    title = scene.component.replace("_", " ").title()
    body = (scene.narration_note or "2D visualization step")[:90]
    code = _FALLBACK_TEMPLATE.format(title=title, body=body)
    script_path.write_text(code, encoding="utf-8")
    return script_path
