"""Parallel Manim scene renderer + FFmpeg stream-copy/re-encode concatenator."""
from __future__ import annotations

import logging
import os
import shutil
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

from app.config import settings
from pipeline_2d.scene_builder import write_fallback_script, write_scene_script
from pipeline_2d.schemas import SceneSpec, Storyboard

logger = logging.getLogger("catalyst.pipeline_2d")

_SCENE_TIMEOUT_SEC = 45


def _creationflags() -> int:
    return subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0


def _render_single_scene(
    scene: SceneSpec,
    job_dir: Path,
    python_exe: str,
    seconds: float = 4.5,
) -> tuple[str, Path]:
    """Render one SceneSpec in an isolated --media_dir with 45s timeout and fallback."""
    script_path = write_scene_script(scene, job_dir, seconds=seconds)
    media_dir = job_dir / f"media_{scene.scene_id}"
    media_dir.mkdir(parents=True, exist_ok=True)
    out_mp4 = job_dir / f"{scene.scene_id}.mp4"

    cmd = [
        python_exe,
        "-m",
        "manim",
        "render",
        "-ql",
        "--fps",
        "30",
        "--format",
        "mp4",
        "--media_dir",
        str(media_dir),
        "-o",
        f"{scene.scene_id}.mp4",
        str(script_path),
        "VektorScene",
    ]

    try:
        proc = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=_SCENE_TIMEOUT_SEC,
            creationflags=_creationflags(),
        )
        videos = sorted(media_dir.rglob(f"{scene.scene_id}.mp4"))
        if proc.returncode == 0 and videos and "Traceback" not in proc.stderr:
            shutil.copyfile(videos[0], out_mp4)
            return scene.scene_id, out_mp4
        logger.warning(
            f"[pipeline_2d] {scene.scene_id} ({scene.component}) failed (exit {proc.returncode}): "
            f"{proc.stderr[-600:]}"
        )
    except subprocess.TimeoutExpired:
        logger.warning(f"[pipeline_2d] {scene.scene_id} ({scene.component}) timed out after {_SCENE_TIMEOUT_SEC}s")
    except Exception as exc:
        logger.warning(f"[pipeline_2d] {scene.scene_id} ({scene.component}) error: {exc}")

    # Minimal fallback Text card so the multi-scene storyboard still completes
    fb_script = write_fallback_script(scene, job_dir)
    fb_media = job_dir / f"media_{scene.scene_id}_fb"
    fb_media.mkdir(parents=True, exist_ok=True)
    fb_cmd = [
        python_exe,
        "-m",
        "manim",
        "render",
        "-ql",
        "--fps",
        "30",
        "--format",
        "mp4",
        "--media_dir",
        str(fb_media),
        "-o",
        f"{scene.scene_id}.mp4",
        str(fb_script),
        "FallbackCardScene",
    ]
    fb_proc = subprocess.run(
        fb_cmd,
        capture_output=True,
        text=True,
        timeout=_SCENE_TIMEOUT_SEC,
        creationflags=_creationflags(),
    )
    fb_videos = sorted(fb_media.rglob(f"{scene.scene_id}.mp4"))
    if fb_proc.returncode != 0 or not fb_videos:
        raise RuntimeError(
            f"Scene {scene.scene_id} and fallback both failed: {fb_proc.stderr[-500:]}"
        )
    shutil.copyfile(fb_videos[0], out_mp4)
    return scene.scene_id, out_mp4


def _concat_mp4s(ordered_mp4s: list[Path], final_output: Path) -> None:
    """Concatenate ordered MP4 files via FFmpeg stream-copy, retrying with re-encode if needed."""
    final_output.parent.mkdir(parents=True, exist_ok=True)
    if len(ordered_mp4s) == 1:
        shutil.copyfile(ordered_mp4s[0], final_output)
        return

    concat_list = ordered_mp4s[0].parent / "concat_list.txt"
    lines = [f"file '{p.resolve().as_posix()}'" for p in ordered_mp4s]
    concat_list.write_text("\n".join(lines), encoding="utf-8")

    # Attempt 1: fast stream-copy
    cmd_copy = [
        "ffmpeg", "-y", "-f", "concat", "-safe", "0",
        "-i", str(concat_list), "-c", "copy", str(final_output),
    ]
    proc = subprocess.run(
        cmd_copy,
        capture_output=True,
        text=True,
        timeout=60,
        creationflags=_creationflags(),
    )
    if proc.returncode == 0 and final_output.exists() and final_output.stat().st_size > 0:
        return

    # Attempt 2: re-encode to uniform H.264 30fps yuv420p
    cmd_reencode = [
        "ffmpeg", "-y", "-f", "concat", "-safe", "0",
        "-i", str(concat_list),
        "-c:v", "libx264", "-preset", "veryfast", "-pix_fmt", "yuv420p", "-r", "30",
        str(final_output),
    ]
    proc2 = subprocess.run(
        cmd_reencode,
        capture_output=True,
        text=True,
        timeout=90,
        creationflags=_creationflags(),
    )
    if proc2.returncode != 0 or not final_output.exists() or final_output.stat().st_size == 0:
        raise RuntimeError(f"FFmpeg concat failed: {proc2.stderr[-800:]}")


def render_storyboard_2d(
    job_id: str,
    storyboard: Storyboard,
    output_mp4: Path,
    seconds_per_scene: float = 4.5,
) -> Path:
    """Render all storyboard scenes in parallel (isolated --media_dir) and concat into output_mp4."""
    python_exe = settings.manimater_python_resolved
    job_dir = Path(tempfile.mkdtemp(prefix=f"vektor_2d_{job_id}_"))
    try:
        rendered_by_id: dict[str, Path] = {}
        max_workers = max(1, min(len(storyboard.scenes), 4))
        with ThreadPoolExecutor(max_workers=max_workers) as pool:
            futures = [
                pool.submit(_render_single_scene, sc, job_dir, python_exe, seconds_per_scene)
                for sc in storyboard.scenes
            ]
            for fut in as_completed(futures):
                scene_id, mp4_path = fut.result()
                rendered_by_id[scene_id] = mp4_path

        ordered_mp4s = [rendered_by_id[sc.scene_id] for sc in storyboard.scenes]
        _concat_mp4s(ordered_mp4s, output_mp4)
        return output_mp4
    finally:
        shutil.rmtree(job_dir, ignore_errors=True)
