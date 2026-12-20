from typing import Any, Literal
from pydantic import BaseModel, Field, field_validator, model_validator


class ExplanationSpec(BaseModel):
    overview: str = ""
    key_formulas: list[str] = Field(default_factory=list)
    steps: list[str] = Field(default_factory=list)
    scene_notes: list[str] = Field(default_factory=list)
    takeaway: str = ""

    @field_validator("overview", "takeaway", mode="before")
    @classmethod
    def _strip_text(cls, value: Any) -> str:
        return str(value or "").strip()

    @field_validator("key_formulas", "steps", "scene_notes", mode="before")
    @classmethod
    def _strip_list(cls, value: Any) -> list[str]:
        if not value:
            return []
        return [str(item).strip() for item in value if str(item).strip()]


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
    scene: str = Field(min_length=1)
    params: dict[str, Any] = Field(default_factory=dict)
    storyboard: dict[str, Any] | None = None
    mode: Literal["direct", "topic"] = "direct"

    @field_validator("scene", mode="before")
    @classmethod
    def _strip_scene(cls, value: Any) -> str:
        return str(value or "").strip()


class JobResponse(BaseModel):
    job_id: str
    status: Literal["queued", "routing", "rendering_video", "done", "failed"]
    engine: str
    engine_used: str | None = None
    scene: str
    params: dict[str, Any]
    steps: list[str]
    narrations: list[str] = Field(default_factory=list)
    explanation: ExplanationSpec | None = None
    storyboard: dict[str, Any] | None = None
    stage: Literal["queued", "routing", "rendering_video", "done", "failed"]
    video_url: str | None = None
    cached: bool = False
    render_time_sec: float | None = None
    elapsed_sec: float | None = None
    error: str | None = None
