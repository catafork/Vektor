import asyncio
import json
import logging
import os
import shutil
import subprocess
import tempfile
import time
from collections import OrderedDict

from app.cache import cache_key, cached_output_path, cached_temp_path, is_cached, validate_cached
from app.config import settings
from app.engines import get_engine

logger = logging.getLogger("catalyst.workers")

JOBS: OrderedDict[str, dict] = OrderedDict()
RENDER_SEMAPHORE = asyncio.Semaphore(settings.MAX_CONCURRENT_RENDERS)

_STAGE_ORDER = ["queued", "routing", "rendering_video", "done", "failed"]


def _evict_if_needed() -> None:
    while len(JOBS) > settings.MAX_JOBS:
        JOBS.popitem(last=False)


def _new_job(
    job_id: str,
    engine: str,
    scene: str,
    params: dict,
    steps: list[str],
    explanation: dict | None = None,
    storyboard: dict | None = None,
) -> None:
    now = time.time()
    engine_used = "2d_manimator" if engine == "2d_math" else "3d_contyer"
    initial_narrations = [
        str(sc.get("narration") or sc.get("narration_note") or "").strip()
        for sc in (storyboard or {}).get("scenes", [])
        if isinstance(sc, dict) and str(sc.get("narration") or sc.get("narration_note") or "").strip()
    ]
    JOBS[job_id] = {
        "job_id": job_id,
        "status": "queued",
        "engine": engine,
        "engine_used": engine_used,
        "scene": scene,
        "params": params,
        "steps": steps,
        "narrations": initial_narrations,
        "explanation": explanation,
        "storyboard": storyboard,
        "stage": "queued",
        "video_url": None,
        "cached": False,
        "render_time_sec": None,
        "elapsed_sec": None,
        "error": None,
        "_started_at": now,
        "_stage_at": now,
    }
    _evict_if_needed()


def _set_stage(job_id: str, stage: str) -> None:
    if job_id in JOBS:
        JOBS[job_id]["stage"] = stage
        JOBS[job_id]["status"] = stage
        JOBS[job_id]["_stage_at"] = time.time()


def _set_job(job_id: str, **kwargs) -> None:
    if job_id in JOBS:
        JOBS[job_id].update(kwargs)


def get_job(job_id: str) -> dict | None:
    return JOBS.get(job_id)


async def render_job(job_id: str, engine: str, scene: str, params: dict,
                     steps: list[str], narration: str | None = None) -> None:
    start = time.time()
    try:
        if engine == "2d_math":
            params = {**params, "voice": params.get("voice") or "af_heart"}
        adapter = get_engine(engine)
        canonical = adapter.canonical_cache_payload(params)
        ckey = cache_key(engine, scene, params)
        out_path = cached_output_path(ckey)
        temp_path = cached_temp_path(ckey)

        # --- routing stage ---
        _set_stage(job_id, "routing")
        adapter.validate_request({"params": params})

        # --- cache check ---
        meta_sidecar = f"{out_path}.meta.json"
        if validate_cached(ckey):
            elapsed = time.time() - start
            logger.info("[render_job] cache_hit job_id=%s engine=%s key=%s elapsed=%.2fs", job_id, engine, ckey[:12], elapsed)
            updates: dict = {
                "status": "done",
                "stage": "done",
                "video_url": f"/videos/{ckey}.mp4",
                "cached": True,
                "render_time_sec": elapsed,
                "elapsed_sec": elapsed,
            }
            if os.path.exists(meta_sidecar):
                try:
                    with open(meta_sidecar, "r", encoding="utf-8") as mf:
                        cached_meta = json.load(mf)
                    if cached_meta.get("narrations"):
                        updates["narrations"] = cached_meta["narrations"]
                except Exception:
                    pass
            _set_job(job_id, **updates)
            return
        logger.info("[render_job] cache_miss job_id=%s engine=%s key=%s", job_id, engine, ckey[:12])
    except Exception as exc:
        _set_job(job_id, status="failed", stage="failed", error=str(exc),
                 render_time_sec=time.time() - start, elapsed_sec=time.time() - start)
        raise

    # --- rendering_video stage (guarded by semaphore) ---
    async with RENDER_SEMAPHORE:
        _set_stage(job_id, "rendering_video")

        work_dir = tempfile.mkdtemp(prefix=f"render_{job_id}_")
        try:
            rendered = await adapter.render(
                job_id=job_id,
                params={**params, "topic": params.get("topic") or scene},
                work_dir=work_dir,
                narration=narration,
            )

            meta_file = os.path.join(work_dir, "metadata.json")
            if os.path.exists(meta_file):
                try:
                    with open(meta_file, "r", encoding="utf-8") as mf:
                        meta = json.load(mf)
                    if meta.get("explanation"):
                        _set_job(job_id, explanation=meta["explanation"], steps=meta["explanation"].get("steps", steps))
                    if meta.get("narrations"):
                        _set_job(job_id, narrations=meta["narrations"])
                    if meta.get("storyboard"):
                        _set_job(job_id, storyboard=meta["storyboard"])
                    try:
                        with open(f"{out_path}.meta.json", "w", encoding="utf-8") as sf:
                            json.dump({"narrations": meta.get("narrations", [])}, sf)
                    except Exception:
                        pass
                except Exception:
                    pass

            # Atomic cache write: render to .tmp, verify, then os.replace.
            if os.path.getsize(rendered) == 0:
                raise RuntimeError("Render produced an empty file")

            shutil.copyfile(rendered, temp_path)

            # Verify the temp file is a valid MP4 before caching.
            verify = subprocess.run(
                ["ffprobe", "-v", "error", "-select_streams", "v:0",
                 "-show_entries", "stream=codec_type", "-of",
                 "default=noprint_wrappers=1:nokey=1", temp_path],
                capture_output=True, text=True, timeout=15,
            )
            if verify.returncode != 0 or "video" not in verify.stdout:
                raise RuntimeError("Rendered file failed ffprobe validation")

            os.replace(temp_path, out_path)

            elapsed = time.time() - start
            logger.info("[render_job] done job_id=%s engine=%s key=%s elapsed=%.2fs", job_id, engine, ckey[:12], elapsed)
            _set_job(job_id, status="done", stage="done", video_url=f"/videos/{ckey}.mp4",
                     cached=False, render_time_sec=elapsed,
                     elapsed_sec=elapsed)
        except Exception as exc:
            logger.warning("[render_job] failed job_id=%s engine=%s error=%s", job_id, engine, exc)
            _set_job(job_id, status="failed", stage="failed", error=str(exc),
                     render_time_sec=time.time() - start, elapsed_sec=time.time() - start)
            raise
        finally:
            if os.path.exists(temp_path):
                try:
                    os.remove(temp_path)
                except OSError:
                    pass
            shutil.rmtree(work_dir, ignore_errors=True)
