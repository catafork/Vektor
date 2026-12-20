"""Pipeline: prompt -> lesson plan -> storyboard params -> voice/render -> final_vid.mp4."""
from __future__ import annotations

import json
import math
import re
import subprocess
import sys
import tempfile
from collections.abc import Callable, Sequence
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from typing import Any

import imageio_ffmpeg

from manimate.preview import QUALITY_FLAGS, render
from manimate.storyboard import spoken_text, validate
from manimation_agent.gen import (
    generate_plan,
    generate_storyboard_response,
    scrape_json_from_response,
)
from manimation_agent.voice import AVAILABLE_VOICES, synthesize_voiceover

# Ensure backend/ is importable so rag.vector_db and app.router_llm are available
_BACKEND_ROOT = Path(__file__).resolve().parents[2]
if str(_BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(_BACKEND_ROOT))

from rag.vector_db import search as rag_search

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
MAX_STORYBOARD_REPAIR_ATTEMPTS = 1


class PipelineError(RuntimeError):
    """A pipeline stage failed with an actionable message."""


def _render_one(scene, index: int, seconds: float, quality: str, out_dir: Path) -> Path:
    """Render a single scene to a numbered MP4 in out_dir."""
    return render(
        name=scene.component,
        params=scene.params,
        seconds=seconds,
        quality=quality,
        out=out_dir / f"scene_{index:02d}",
    )


def render_scenes(
    scenes: Sequence[Any],
    seconds: float | Sequence[float],
    quality: str,
    out_dir: Path,
    workers: int = 4,
    on_complete: Callable[[int, Path], None] | None = None,
) -> list[Path]:
    """Render storyboard scenes concurrently and return videos in storyboard order."""
    if not scenes:
        raise ValueError("At least one scene is required.")
    if workers < 1:
        raise ValueError("workers must be at least 1")
    if quality not in QUALITY_FLAGS:
        raise ValueError(f"Unsupported render quality: {quality}")

    scene_seconds = [seconds] * len(scenes) if isinstance(seconds, (int, float)) else list(seconds)
    try:
        durations_valid = all(math.isfinite(value) and value > 0 for value in scene_seconds)
    except TypeError:
        durations_valid = False
    if len(scene_seconds) != len(scenes) or not durations_valid:
        raise ValueError("seconds must be finite, positive, and provide one duration per scene")

    out_dir.mkdir(parents=True, exist_ok=True)
    rendered: list[Path | None] = [None] * len(scenes)

    with ThreadPoolExecutor(max_workers=workers) as pool:
        futures = {
            pool.submit(_render_one, scene, i, scene_seconds[i - 1], quality, out_dir): i
            for i, scene in enumerate(scenes, start=1)
        }
        for future in as_completed(futures):
            index = futures[future]
            try:
                video = future.result()
            except SystemExit as error:
                raise RuntimeError(f"Rendering scene {index} failed: {error}") from error
            if not video.is_file() or video.stat().st_size == 0:
                raise RuntimeError(f"Rendering scene {index} did not produce a non-empty video.")
            rendered[index - 1] = video
            if on_complete is not None:
                on_complete(index, video)

    if any(video is None for video in rendered):
        raise RuntimeError("One or more scene renders did not produce a video.")
    return [video for video in rendered if video is not None]


def _format_rag_context(docs: list[dict[str, Any]]) -> str:
    if not docs:
        return ""
    parts = ["Retrieved Component Documentation:"]
    for i, d in enumerate(docs, start=1):
        parts.append(f"[{i}] {d['source_file']}:{d['component']} (score={d['score']}):\n{d['chunk_text']}")
    return "\n\n".join(parts)


_COMPONENT_ALIASES = {
    "function_2d": "function_plot",
    "derivative": "function_plot",
    "tangent_line": "function_plot",
    "plot": "function_plot",
    "bst_insert": "binary_search_tree",
    "bst": "binary_search_tree",
    "nn_forward": "neural_network",
    "mlp": "neural_network",
}


def _normalize_storyboard_aliases(generated: dict[str, Any]) -> dict[str, Any]:
    """Normalize common LLM component aliases to real Manimator component names."""
    scenes = generated.get("scenes")
    if not isinstance(scenes, list):
        return generated
    for sc in scenes:
        if not isinstance(sc, dict):
            continue
        comp = str(sc.get("component") or "").strip().lower()
        mapped = _COMPONENT_ALIASES.get(comp, comp)
        sc["component"] = mapped
        params = sc.get("params")
        if not isinstance(params, dict):
            params = {}
            sc["params"] = params
        if mapped == "function_plot" and not params.get("expression"):
            a = float(params.pop("a", 0) or 0)
            b = float(params.pop("b", 1) or 0)
            c = float(params.pop("c", -4) or 0)
            d = float(params.pop("d", 3) or 0)
            params.pop("x0", None)
            terms = []
            if a:
                terms.append(f"{a:g}*x^3")
            if b:
                terms.append(f"{b:g}*x^2")
            if c:
                terms.append(f"{c:g}*x")
            if d or not terms:
                terms.append(f"{d:g}")
            params["expression"] = " + ".join(terms).replace("+ -", "- ")
        elif mapped == "binary_search_tree":
            vals = params.get("values")
            if isinstance(vals, list):
                dedup: list[int] = []
                for v in vals:
                    try:
                        iv = int(round(float(v)))
                    except (TypeError, ValueError):
                        continue
                    if 0 <= iv <= 99 and iv not in dedup:
                        dedup.append(iv)
                if len(dedup) >= 2:
                    params["values"] = dedup[:8]
                else:
                    params["values"] = [40, 20, 60, 10, 30, 50, 70]
            else:
                params["values"] = [40, 20, 60, 10, 30, 50, 70]
        elif mapped == "neural_network":
            if "layers" not in params:
                arch = params.pop("architecture", None)
                if isinstance(arch, list) and len(arch) >= 2:
                    params["layers"] = [max(1, min(8, int(x))) for x in arch[:6]]
                else:
                    params["layers"] = [2, 3, 1]
        elif mapped == "solution_steps":
            raw_steps = params.get("steps")
            if isinstance(raw_steps, list):
                fixed_steps: list[dict[str, str]] = []
                for idx, item in enumerate(raw_steps[:6], start=1):
                    if isinstance(item, dict):
                        fixed_steps.append({
                            "label": str(item.get("label") or f"Step {idx}")[:40],
                            "math": str(item.get("math") or item.get("expr") or "")[:160],
                            "note": str(item.get("note") or "")[:90],
                        })
                    else:
                        text = str(item).strip()
                        fixed_steps.append({"label": f"Step {idx}", "math": text[:80], "note": ""})
                params["steps"] = fixed_steps
        elif mapped == "code_walkthrough":
            lines = params.get("lines")
            if isinstance(lines, list) and len(lines) > 8:
                params["lines"] = lines[:8]
    return generated


def generate_valid_storyboard(
    plan: str,
    rag_context: str = "",
    image_path: str | None = None,
) -> Any:
    """Generate a storyboard and repair invalid responses with a 1-retry guard."""
    previous_response: str | None = None
    failure = "No response has been generated yet."
    for attempt in range(MAX_STORYBOARD_REPAIR_ATTEMPTS + 1):
        repair = attempt > 0
        if repair:
            print(
                "Storyboard was invalid; requesting repair "
                f"({attempt}/{MAX_STORYBOARD_REPAIR_ATTEMPTS})..."
            )
            prompt = (
                f"Original lesson plan:\n{plan}\n\n"
                "Previous response to repair:\n"
                f"<previous_response>\n{previous_response or '(empty response)'}\n</previous_response>\n\n"
                f"Failure details:\n{failure}\n\n"
                "Repair the response as a complete storyboard. Return only raw JSON."
            )
        else:
            prompt = plan

        response = generate_storyboard_response(
            prompt,
            repair=repair,
            rag_context=rag_context,
            image_path=image_path,
        )
        if response is None:
            previous_response = None
            failure = "The model returned no text."
            continue

        previous_response = response
        generated = scrape_json_from_response(response)
        if generated is None:
            failure = "The previous response did not contain parseable storyboard JSON."
            continue

        generated = _normalize_storyboard_aliases(generated)
        storyboard, errors = validate(generated)
        if storyboard is not None and not errors:
            return storyboard

        details = "\n".join(f"- {error}" for error in errors) or "- Validator returned no storyboard."
        failure = f"Storyboard validation failed:\n{details}"

    raise PipelineError(
        "Storyboard generation failed after "
        f"1 generation and {MAX_STORYBOARD_REPAIR_ATTEMPTS} repair attempts. {failure}"
    )


def _fallback_storyboard_and_explanation(topic: str) -> tuple[Any, dict[str, Any]]:
    from app.router_llm import offline_mock_2d
    ro = offline_mock_2d(topic)
    sb_dict = dict(ro.storyboard or {})
    clean_scenes = [
        {"component": sc["component"], "params": sc.get("params", {}), "narration": sc.get("narration_note", "")}
        for sc in sb_dict.get("scenes", [])
    ]
    normalized = _normalize_storyboard_aliases({"title": sb_dict.get("title", "2D Simulation"), "scenes": clean_scenes})
    sb, errors = validate(normalized)
    if sb is None or errors:
        sb, _ = validate({
            "title": "2D Simulation",
            "scenes": [
                {"component": "title_card", "params": {"title": topic[:60], "subtitle": "Visual breakdown"}},
                {"component": "callout", "params": {"text": topic[:120], "kind": "takeaway"}},
            ],
        })
    exp = ro.explanation.model_dump() if ro.explanation else {
        "overview": f"Visualizing {topic}.",
        "key_formulas": [],
        "steps": ro.steps,
        "scene_notes": [],
        "takeaway": ro.steps[-1] if ro.steps else topic,
    }
    return sb, exp


def run_pipeline(
    topic: str,
    out: str = ".",
    seconds: float = 8.0,
    quality: str = "low",
    workers: int = 4,
    voice: str | None = None,
    image_path: str | None = None,
) -> Path:
    """
    Generate, validate, and render a storyboard via RAG + local gemma4:e4b.

    Returns the path to final_vid.mp4 and writes metadata.json beside it.
    """
    if not topic.strip():
        raise ValueError("Topic must not be empty.")
    if not math.isfinite(seconds) or seconds <= 0:
        raise ValueError("seconds must be finite and greater than zero.")
    if quality not in QUALITY_FLAGS:
        raise ValueError(f"Unsupported render quality: {quality}")
    if workers < 1:
        raise ValueError("workers must be at least 1")
    if voice is not None and voice not in AVAILABLE_VOICES:
        raise ValueError(f"Unsupported Kokoro voice: {voice}")

    out_dir = Path(out)
    out_dir.mkdir(parents=True, exist_ok=True)

    retrieved = rag_search(topic, top_k=5, engine="2d")
    rag_context = _format_rag_context(retrieved)
    print(f"[2d_pipeline] RAG retrieved: {[(d['source_file'], d['component'], d['score']) for d in retrieved]}")

    explanation_meta: dict[str, Any] | None = None
    plan = generate_plan(topic, image_path=image_path)
    if plan is not None:
        try:
            storyboard = generate_valid_storyboard(plan, rag_context=rag_context, image_path=image_path)
        except Exception as exc:
            print(f"[2d_pipeline] gemma4:e4b storyboard failed ({exc}); using deterministic 2D fallback")
            storyboard, explanation_meta = _fallback_storyboard_and_explanation(topic)
    else:
        print("[2d_pipeline] Ollama unavailable; using deterministic 2D fallback")
        storyboard, explanation_meta = _fallback_storyboard_and_explanation(topic)

    scenes = storyboard.scenes
    for sc in scenes:
        if not spoken_text(sc):
            sc.narration = f"Visualizing {sc.component.replace('_', ' ')}."
    narrations = [spoken_text(sc) for sc in scenes]

    if explanation_meta is None:
        scene_notes = [
            f"Scene {i}: {sc.component} — {sc.narration or 'Visual step'}"
            for i, sc in enumerate(scenes, start=1)
        ]
        plan_lines = [ln.strip() for ln in (plan or "").splitlines() if ln.strip()]
        explanation_meta = {
            "overview": plan_lines[0] if plan_lines else f"Animated breakdown of {storyboard.title}.",
            "key_formulas": [],
            "steps": [re.sub(r"^\s*\d+\.\s*", "", str(sc.narration)) for sc in scenes if sc.narration] or plan_lines[:5],
            "scene_notes": scene_notes,
            "takeaway": (scenes[-1].narration if scenes and scenes[-1].narration else storyboard.title),
        }
        try:
            from app.router_llm import _classify_2d, offline_mock_2d
            slug = _classify_2d(topic.lower())
            if slug in ("function_2d", "bst_insert", "nn_forward"):
                det = offline_mock_2d(topic)
                if det.explanation:
                    explanation_meta["overview"] = det.explanation.overview
                    explanation_meta["key_formulas"] = det.explanation.key_formulas
                    explanation_meta["steps"] = det.explanation.steps
                    explanation_meta["takeaway"] = det.explanation.takeaway
        except Exception:
            pass

    meta_path = out_dir / "metadata.json"
    meta_path.write_text(
        json.dumps(
            {
                "title": storyboard.title,
                "narrations": narrations,
                "explanation": explanation_meta,
                "storyboard": {
                    "title": storyboard.title,
                    "scenes": [
                        {
                            "scene_id": f"scene_{i:02d}",
                            "component": sc.component,
                            "narration": narrations[i - 1],
                            "narration_note": narrations[i - 1],
                            "params": sc.params,
                        }
                        for i, sc in enumerate(scenes, start=1)
                    ],
                },
            },
            indent=2,
        ),
        encoding="utf-8",
    )

    components = ", ".join(scene.component for scene in scenes)
    print(f"Storyboard: {len(scenes)} scene(s): {components}")

    final = out_dir / "final_vid.mp4"
    with tempfile.TemporaryDirectory(prefix="manimater-pipeline-") as temp_dir:
        narration_path = None
        scene_seconds: float | Sequence[float] = seconds
        if voice is not None:
            print(
                f"Generating voiceover with Kokoro-82M "
                f"({voice}; gTTS fallback enabled)..."
            )
            narration_path, scene_seconds = synthesize_voiceover(
                scenes,
                Path(temp_dir) / "narration.wav",
                min_scene_seconds=seconds,
                voice=voice,
                on_progress=lambda label, fraction: print(f"  Voiceover {fraction:.0%}: {label}"),
            )

        videos = render_scenes(
            scenes,
            seconds=scene_seconds,
            quality=quality,
            out_dir=Path(temp_dir) / "scenes",
            workers=workers,
            on_complete=lambda index, video: print(f"  [{index}/{len(scenes)}] -> {video.name}"),
        )

        if narration_path is None:
            _concat_with_ffmpeg(videos, final)
        else:
            silent_video = Path(temp_dir) / "silent_video.mp4"
            _concat_with_ffmpeg(videos, silent_video)
            add_audio_track(silent_video, narration_path, final)

    print(f"\nPipeline complete. Final video: {final}")
    return final


def _ffmpeg_concat_entry(path: Path) -> str:
    path_text = str(path.resolve())
    if "\n" in path_text or "\r" in path_text:
        raise ValueError("ffmpeg concat paths cannot contain newline characters.")
    escaped = path_text.replace("\\", "\\\\").replace("'", "'\\''")
    return f"file '{escaped}'\n"


def _validate_media_files(paths: Sequence[Path]) -> None:
    for path in paths:
        if not path.is_file() or path.stat().st_size == 0:
            raise ValueError(f"Required media file is missing or empty: {path}")


def _run_ffmpeg_to_output(command: list[str], output: Path, failure_message: str) -> None:
    """Run ffmpeg into a sibling temporary file and replace output only on success."""
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        "wb", suffix=output.suffix or ".mp4", dir=output.parent, delete=False
    ) as temp_file:
        temporary_output = Path(temp_file.name)

    try:
        try:
            proc = subprocess.run(
                [*command, str(temporary_output)],
                capture_output=True,
                text=True,
            )
        except OSError as error:
            raise RuntimeError(f"{failure_message}: could not start ffmpeg: {error}") from error

        if proc.returncode != 0:
            detail = proc.stderr.strip()
            suffix = f": {detail[-3000:]}" if detail else ""
            raise RuntimeError(f"{failure_message}{suffix}")
        if not temporary_output.is_file() or temporary_output.stat().st_size == 0:
            raise RuntimeError(f"{failure_message}: ffmpeg produced no output.")
        temporary_output.replace(output)
    finally:
        temporary_output.unlink(missing_ok=True)


def _concat_with_ffmpeg(videos: list[Path], output: Path) -> None:
    """Concatenate a list of MP4 files into one output file via ffmpeg."""
    if not videos:
        raise ValueError("No videos to concatenate.")
    _validate_media_files(videos)

    with tempfile.NamedTemporaryFile(
        "w", suffix=".txt", delete=False, encoding="utf-8"
    ) as tf:
        for video in videos:
            tf.write(_ffmpeg_concat_entry(video))
        concat_list = Path(tf.name)

    try:
        command = [
            FFMPEG,
            "-y",
            "-f",
            "concat",
            "-safe",
            "0",
            "-i",
            str(concat_list),
            "-c",
            "copy",
        ]
        _run_ffmpeg_to_output(command, output, "ffmpeg concat failed")
    finally:
        concat_list.unlink(missing_ok=True)


def add_audio_track(video: Path, audio: Path, output: Path) -> None:
    """Mux narration into a silent MP4, padding audio to the video duration."""
    _validate_media_files([video, audio])
    command = [
        FFMPEG,
        "-y",
        "-i",
        str(video),
        "-i",
        str(audio),
        "-map",
        "0:v:0",
        "-map",
        "1:a:0",
        "-c:v",
        "copy",
        "-c:a",
        "aac",
        "-b:a",
        "160k",
        "-af",
        "apad",
        "-shortest",
        "-movflags",
        "+faststart",
    ]
    _run_ffmpeg_to_output(command, output, "ffmpeg audio mux failed")


def main(argv: list[str] | None = None) -> int:
    argv = argv if argv is not None else sys.argv[1:]
    if not argv:
        print("Usage: python -m manimation_agent.pipeline '<topic>' [out_dir] [seconds] [quality] [workers] [voice]")
        print("Example: python -m manimation_agent.pipeline 'How a synchronous motor works' . 8 low 4 af_heart")
        return 1

    topic = argv[0]
    out = argv[1] if len(argv) > 1 else "."
    try:
        seconds = float(argv[2]) if len(argv) > 2 else 8.0
        workers = int(argv[4]) if len(argv) > 4 else 4
    except ValueError as error:
        print(f"ERROR: Invalid numeric argument: {error}", file=sys.stderr)
        return 2
    quality = argv[3] if len(argv) > 3 else "low"
    voice = argv[5] if len(argv) > 5 else None

    try:
        run_pipeline(topic, out=out, seconds=seconds, quality=quality, workers=workers, voice=voice)
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
