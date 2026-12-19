from typing import Any, Literal
from pydantic import BaseModel, Field, model_validator


class ExplanationSpec(BaseModel):
    overview: str = ""
    key_formulas: list[str] = Field(default_factory=list)
    steps: list[str] = Field(default_factory=list)
    scene_notes: list[str] = Field(default_factory=list)
    takeaway: str = ""


class RouterOutput(BaseModel):
    engine: Literal["3d_contyer", "2d_math"]
    scene: str
    params: dict[str, Any]
    steps: list[str] = Field(default_factory=list)
    explanation: ExplanationSpec | None = None
    storyboard: dict[str, Any] | None = None

    @model_validator(mode="after")
    def _require_storyboard_for_2d(self) -> "RouterOutput":
        if self.engine == "2d_math" and not self.storyboard:
            raise ValueError("storyboard is required when engine is '2d_math'")
        return self


class RenderRequest(BaseModel):
    engine: Literal["3d_contyer", "2d_math"]
    scene: str
    params: dict[str, Any]
    storyboard: dict[str, Any] | None = None
    mode: Literal["direct", "topic"] = "direct"


class JobResponse(BaseModel):
    job_id: str
    status: Literal["queued", "routing", "rendering_video", "done", "failed"]
    engine: str
    engine_used: str | None = None
    scene: str
    params: dict[str, Any]
    steps: list[str]
    explanation: ExplanationSpec | None = None
    storyboard: dict[str, Any] | None = None
    stage: Literal["queued", "routing", "rendering_video", "done", "failed"]
    video_url: str | None = None
    cached: bool = False
    render_time_sec: float | None = None
    elapsed_sec: float | None = None
    error: str | None = None
