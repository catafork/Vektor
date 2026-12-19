import asyncio
import json
from pathlib import Path

from app.engines.base import BaseEngineAdapter
from pipeline_2d.renderer import render_storyboard_2d
from pipeline_2d.schemas import SceneSpec, Storyboard


class Manimater2DAdapter(BaseEngineAdapter):
    """Adapter for the parallel 2D Manimator component pipeline."""

    def validate_request(self, payload: dict) -> dict:
        return dict(payload.get("params", {}))

    def canonical_cache_payload(self, params: dict) -> str:
        ordered = {k: params[k] for k in sorted(params)} if params else {}
        return json.dumps(ordered, sort_keys=True, separators=(",", ":"))

    async def render(
        self,
        job_id: str,
        params: dict,
        work_dir: str,
        narration: str | None = None,
        voice: str = "en-US-AriaNeural",
        audio_path: str | None = None,
    ) -> str:
        raw_sb = params.get("storyboard")
        if isinstance(raw_sb, dict) and raw_sb.get("scenes"):
            sb = Storyboard(**raw_sb)
        else:
            sb = Storyboard(
                title=str(params.get("title", "2D Simulation")),
                scenes=[
                    SceneSpec(
                        scene_id="scene_01",
                        component=str(params.get("scene", "title_card")),
                        params={k: v for k, v in params.items() if k not in ("scene", "storyboard")},
                    )
                ],
            )

        out_path = Path(work_dir) / "output.mp4"
        seconds = float(params.get("seconds", 4.5))
        await asyncio.to_thread(render_storyboard_2d, job_id, sb, out_path, seconds)
        return str(out_path)
