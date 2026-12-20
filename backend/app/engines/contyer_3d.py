import asyncio
import json
import math
import os
import subprocess
from typing import Any

from app.engines.base import BaseEngineAdapter
from app.config import settings


class Contyer3DAdapter(BaseEngineAdapter):
    """Adapter for the compiled C# Contyer.CLI 3D engine."""

    def __init__(self) -> None:
        self.dll_path = settings.contyer_dll_resolved

    _ALLOWED_KEYS = ("v0", "angle_deg", "height", "gravity")

    def validate_request(self, payload: dict) -> dict:
        raw_params = payload.get("params", {}) or {}
        defaults = {"v0": 40.0, "angle_deg": 45.0, "height": 12.0, "gravity": 9.81}
        validated: dict[str, float] = {}
        for k in self._ALLOWED_KEYS:
            val = raw_params.get(k, defaults[k])
            validated[k] = float(defaults[k] if val is None else val)

        if validated["v0"] <= 0:
            raise ValueError(f"v0 must be > 0, got {validated['v0']}")
        if validated["gravity"] <= 0:
            raise ValueError(f"gravity must be > 0, got {validated['gravity']}")
        if validated["height"] < 0:
            raise ValueError(f"height must be >= 0, got {validated['height']}")
        if not 0.0 <= validated["angle_deg"] <= 90.0:
            raise ValueError(f"angle_deg must be between 0 and 90, got {validated['angle_deg']}")
        return validated

    def canonical_cache_payload(self, params: dict) -> str:
        ordered = {k: params[k] for k in sorted(params)}
        return json.dumps(ordered, sort_keys=True, separators=(",", ":"))

    async def render(self, job_id: str, params: dict, work_dir: str,
                     narration: str | None = None,
                     voice: str = "en-US-AriaNeural",
                     audio_path: str | None = None) -> str:
        os.makedirs("outputs", exist_ok=True)
        out_path = os.path.join(work_dir, "output.mp4")

        # Compute duration from projectile flight time, clamped to 5-10s.
        clean_params = self.validate_request({"params": params})
        v0 = clean_params["v0"]
        angle = clean_params["angle_deg"]
        h = clean_params["height"]
        g = clean_params["gravity"]
        rad = math.radians(angle)
        vy = v0 * math.sin(rad)
        t_flight = (vy + math.sqrt(vy * vy + 2 * g * h)) / g
        duration_sec = max(5.0, min(10.0, round(t_flight + 0.5, 2)))

        scene_dict = {
            "scene": params.get("scene", "projectile"),
            "width": 1280,
            "height": 720,
            "fps": 30,
            "durationSec": duration_sec,
            "params": clean_params,
        }
        scene_path = os.path.join(work_dir, "scene.json")
        with open(scene_path, "w") as f:
            json.dump(scene_dict, f)

        cmd = ["dotnet", self.dll_path, "--input", scene_path, "--output", out_path]
        engine_dir = os.path.dirname(os.path.dirname(self.dll_path))
        env = dict(os.environ)
        env["PATH"] = f"{engine_dir}:{env.get('PATH', '')}"

        # .NET on Windows can choke on redirected pipes with verbose stdout; send stdout to DEVNULL,
        # capture stderr only for error diagnostics.
        creationflags = subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0
        proc = await asyncio.create_subprocess_exec(
            *cmd,
            stdin=asyncio.subprocess.DEVNULL,
            stdout=asyncio.subprocess.DEVNULL,
            stderr=asyncio.subprocess.PIPE,
            creationflags=creationflags,
            env=env,
        )
        try:
            _, stderr = await asyncio.wait_for(
                proc.communicate(), timeout=settings.RENDER_TIMEOUT_SEC
            )
        except asyncio.TimeoutError:
            proc.kill()
            await proc.wait()
            raise TimeoutError(f"Contyer.CLI render timed out after {settings.RENDER_TIMEOUT_SEC}s")

        if proc.returncode != 0:
            raise RuntimeError(
                f"Contyer.CLI failed (exit {proc.returncode}): "
                f"{stderr.decode(errors='replace')}"
            )

        if not os.path.exists(out_path) or os.path.getsize(out_path) == 0:
            raise RuntimeError("Contyer.CLI produced no output file")

        return out_path
