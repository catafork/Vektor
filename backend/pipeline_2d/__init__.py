"""Fresh 6-stage 2D Manimator parallel rendering pipeline."""
from pipeline_2d.renderer import render_storyboard_2d
from pipeline_2d.schemas import SceneSpec, Storyboard

__all__ = ["SceneSpec", "Storyboard", "render_storyboard_2d"]
