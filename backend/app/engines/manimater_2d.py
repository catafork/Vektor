import asyncio
import json
import os
import subprocess
from pathlib import Path

from app.config import settings
from app.engines.base import BaseEngineAdapter

_BACKEND_ROOT = Path(__file__).resolve().parents[2]
_PIPELINE_2D_DIR = _BACKEND_ROOT / "2d_pipeline"


class Manimater2DAdapter(BaseEngineAdapter):
    """Adapter that invokes 2d_pipeline/manimation_agent/pipeline.py (run_pipeline)."""

    def __init__(self) -> None:
        self.python = settings.manimater_python_resolved

    def validate_request(self, payload: dict) -> dict:
        return dict(payload.get("params", {}))

    def canonical_cache_payload(self, params: dict) -> str:
        enriched = dict(params) if params else {}
        enriched.setdefault("voice", "af_heart")
        ordered = {k: enriched[k] for k in sorted(enriched)}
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
        topic = str(
            params.get("topic")
            or (params.get("storyboard") or {}).get("title")
            or params.get("scene")
            or "2D math visualization"
        )
        seconds = str(float(params.get("seconds", 4.5)))
        quality = str(params.get("quality", "low"))
        workers = str(int(params.get("workers", 4)))
        voice = str(params.get("voice") or "af_heart")

        env = dict(os.environ)
        env["PYTHONPATH"] = os.pathsep.join(
            filter(None, [str(_PIPELINE_2D_DIR), str(_BACKEND_ROOT), env.get("PYTHONPATH", "")])
        )
        env["OLLAMA_BASE_URL"] = settings.ollama_base_url
        env["OLLAMA_MODEL"] = settings.OLLAMA_MODEL
        env["OLLAMA_EMBED_MODEL"] = settings.OLLAMA_EMBED_MODEL
        env["OLLAMA_NUM_CTX"] = str(settings.OLLAMA_NUM_CTX)

        cmd = [
            self.python,
            "-m",
            "manimation_agent.pipeline",
            topic,
            work_dir,
            seconds,
            quality,
            workers,
            voice,
        ]
        creationflags = subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0
        proc = await asyncio.create_subprocess_exec(
            *cmd,
            cwd=str(_PIPELINE_2D_DIR),
            env=env,
            stdin=asyncio.subprocess.DEVNULL,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE,
            creationflags=creationflags,
        )
        try:
            stdout, stderr = await asyncio.wait_for(
                proc.communicate(), timeout=settings.RENDER_TIMEOUT_SEC
            )
        except asyncio.TimeoutError:
            proc.kill()
            await proc.wait()
            raise TimeoutError(
                f"2D run_pipeline timed out after {settings.RENDER_TIMEOUT_SEC}s"
            )

        out_path = os.path.join(work_dir, "final_vid.mp4")
        if proc.returncode != 0 or not os.path.exists(out_path) or os.path.getsize(out_path) == 0:
            err_tail = (stderr or stdout).decode(errors="replace")[-1500:]
            raise RuntimeError(f"2D run_pipeline failed (exit {proc.returncode}): {err_tail}")

        return out_path
