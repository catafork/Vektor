"""End-to-end QA verification suite for Catalyst backend (3D + 2D pipelines)."""
from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import tempfile
import time
from dataclasses import dataclass, field
from typing import Callable

import httpx

BASE_URL = os.environ.get("CATALYST_BASE_URL", "http://127.0.0.1:8000").rstrip("/")
POLL_INTERVAL = 0.5
JOB_TIMEOUT = 90.0


@dataclass
class CheckResult:
    test_id: str
    engine_mode: str
    actual_engine: str = ""
    status: str = "FAIL"
    expected_summary: str = ""
    actual_summary: str = ""
    video_duration: float | None = None
    failures: list[str] = field(default_factory=list)


def _all_text(job: dict) -> str:
    parts: list[str] = []
    for s in job.get("steps") or []:
        parts.append(str(s))
    exp = job.get("explanation") or {}
    if isinstance(exp, dict):
        parts.append(str(exp.get("overview") or ""))
        parts.append(" ".join(str(x) for x in (exp.get("key_formulas") or [])))
        parts.append(" ".join(str(x) for x in (exp.get("steps") or [])))
        parts.append(" ".join(str(x) for x in (exp.get("scene_notes") or [])))
        parts.append(str(exp.get("takeaway") or ""))
    return "\n".join(parts)


def _check_explanation_clean(job: dict, failures: list[str]) -> None:
    exp = job.get("explanation")
    if not isinstance(exp, dict):
        failures.append("explanation missing or not a dict")
        return
    if not str(exp.get("overview") or "").strip():
        failures.append("explanation.overview is empty")
    if not str(exp.get("takeaway") or "").strip():
        failures.append("explanation.takeaway is empty")
    steps = exp.get("steps") or job.get("steps") or []
    if not steps:
        failures.append("steps is empty")
    for idx, s in enumerate(steps):
        if re.match(r"^\s*\d+\.\s+", str(s)):
            failures.append(f"duplicate step numbering in step[{idx}]: {s!r}")


def _check_float_param(params: dict, key: str, expected: float, tol: float, failures: list[str]) -> None:
    if key not in params:
        failures.append(f"missing param {key}")
        return
    try:
        actual = float(params[key])
    except (TypeError, ValueError):
        failures.append(f"param {key}={params[key]!r} is not numeric")
        return
    if abs(actual - expected) > tol:
        failures.append(f"param {key}={actual} != expected {expected} (±{tol})")


def _has_number_near(text: str, target: float, tol: float = 0.05) -> bool:
    for m in re.finditer(r"-?\d+(?:\.\d+)?", text):
        try:
            if abs(float(m.group(0)) - target) <= tol:
                return True
        except ValueError:
            pass
    return False


def _verify_video(client: httpx.Client, video_url: str | None, failures: list[str]) -> float | None:
    if not video_url:
        failures.append("video_url is None")
        return None
    full_url = video_url if video_url.startswith("http") else f"{BASE_URL}{video_url}"
    resp = client.get(full_url, timeout=30.0)
    if resp.status_code != 200:
        failures.append(f"GET {video_url} returned HTTP {resp.status_code}")
        return None
    ctype = resp.headers.get("content-type", "")
    if "video/mp4" not in ctype:
        failures.append(f"unexpected Content-Type {ctype!r}")
    if len(resp.content) <= 5 * 1024:
        failures.append(f"video size {len(resp.content)} bytes <= 5 KB")
        return None

    with tempfile.NamedTemporaryFile(suffix=".mp4", delete=False) as tf:
        tf.write(resp.content)
        tmp_path = tf.name
    try:
        proc = subprocess.run(
            [
                "ffprobe",
                "-v",
                "error",
                "-select_streams",
                "v:0",
                "-show_entries",
                "stream=codec_name,width,height:format=duration",
                "-of",
                "json",
                tmp_path,
            ],
            capture_output=True,
            text=True,
            timeout=15,
        )
        if proc.returncode != 0:
            failures.append(f"ffprobe failed: {proc.stderr.strip()}")
            return None
        info = json.loads(proc.stdout or "{}")
        streams = info.get("streams") or []
        if not streams:
            failures.append("ffprobe found no video streams")
            return None
        dur_raw = (info.get("format") or {}).get("duration")
        dur = float(dur_raw) if dur_raw is not None else 0.0
        if dur <= 0.5:
            failures.append(f"video duration {dur}s <= 0.5s")
        return round(dur, 2)
    finally:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass


def _run_job(client: httpx.Client, prompt: str, engine_mode: str) -> dict:
    resp = client.post(
        f"{BASE_URL}/generate",
        data={"prompt": prompt, "engine_mode": engine_mode},
        timeout=90.0,
    )
    resp.raise_for_status()
    job_id = resp.json()["job_id"]
    deadline = time.time() + JOB_TIMEOUT
    last_job: dict = {}
    while time.time() < deadline:
        r = client.get(f"{BASE_URL}/jobs/{job_id}", timeout=10.0)
        r.raise_for_status()
        last_job = r.json()
        if last_job.get("status") in ("done", "failed"):
            return last_job
        time.sleep(POLL_INTERVAL)
    raise TimeoutError(f"Job {job_id} timed out after {JOB_TIMEOUT}s in stage={last_job.get('stage')}")


def check_test1(job: dict, failures: list[str]) -> tuple[str, str]:
    params = job.get("params") or {}
    _check_float_param(params, "v0", 20.0, 0.05, failures)
    _check_float_param(params, "angle_deg", 30.0, 0.05, failures)
    _check_float_param(params, "height", 0.0, 0.05, failures)
    _check_float_param(params, "gravity", 10.0, 0.05, failures)
    txt = _all_text(job)
    for label, val in [("vx", 17.32), ("vy", 10.0), ("flight_time", 2.0), ("range", 34.64), ("max_height", 5.0)]:
        if not _has_number_near(txt, val, 0.05):
            failures.append(f"missing/wrong {label}={val} in steps/explanation")
    _check_explanation_clean(job, failures)
    expected = "v0=20, θ=30°, h=0, g=10; T=2.00s, R=34.64m, H=5.00m"
    actual = f"params={params}; steps={len(job.get('steps') or [])}"
    return expected, actual


def check_test2(job: dict, failures: list[str]) -> tuple[str, str]:
    params = job.get("params") or {}
    _check_float_param(params, "v0", 30.0, 0.05, failures)
    _check_float_param(params, "angle_deg", 30.0, 0.05, failures)
    _check_float_param(params, "height", 15.0, 0.05, failures)
    _check_float_param(params, "gravity", 9.8, 0.05, failures)
    txt = _all_text(job)
    for label, val in [("flight_time", 3.86), ("range", 100.16), ("max_height", 26.48)]:
        if not _has_number_near(txt, val, 0.05):
            failures.append(f"missing/wrong {label}={val} in steps/explanation")
    _check_explanation_clean(job, failures)
    expected = "v0=30, θ=30°, h=15, g=9.8; T=3.86s, R=100.16m, H=26.48m"
    actual = f"params={params}; steps={len(job.get('steps') or [])}"
    return expected, actual


def check_test3(job: dict, failures: list[str]) -> tuple[str, str]:
    txt = _all_text(job).replace(" ", "").lower()
    if "2x-6" not in txt and "2*x-6" not in txt:
        failures.append("derivative '2x - 6' not found in steps/explanation")
    if not _has_number_near(_all_text(job), -3.0, 0.05):
        failures.append("f(4) = -3 not found in steps/explanation")
    if not _has_number_near(_all_text(job), 2.0, 0.05):
        failures.append("slope = 2 not found in steps/explanation")
    if "2x-11" not in txt and "2*x-11" not in txt:
        failures.append("tangent line 'y = 2x - 11' not found in steps/explanation")
    _check_explanation_clean(job, failures)
    return "f'(x)=2x-6, f(4)=-3, m=2, y=2x-11", f"steps={len(job.get('steps') or [])}"


def check_test4(job: dict, failures: list[str]) -> tuple[str, str]:
    txt = _all_text(job)
    if "40" not in txt:
        failures.append("root 40 not mentioned")
    if not re.search(r"10\D+20\D+30\D+40\D+50\D+60\D+70", txt):
        failures.append("in-order traversal '10, 20, 30, 40, 50, 60, 70' not found")
    _check_explanation_clean(job, failures)
    return "root=40, inorder=10..70", f"steps={len(job.get('steps') or [])}"


def check_test5(job: dict, failures: list[str]) -> tuple[str, str]:
    txt = _all_text(job)
    if re.search(r"\b(nan|null|none)\b", txt, re.IGNORECASE):
        failures.append("NaN/null found in explanation/steps")
    _check_explanation_clean(job, failures)
    return "valid 2-3-1 ReLU forward pass, clean explanation", f"steps={len(job.get('steps') or [])}"


def check_test6(job: dict, failures: list[str]) -> tuple[str, str]:
    txt = _all_text(job)
    if "23" not in txt or "4" not in txt:
        failures.append("target 23 or index 4 not found in steps/explanation")
    _check_explanation_clean(job, failures)
    return "target=23 at index=4 (2D RAG)", f"steps={len(job.get('steps') or [])}"


TESTS: list[tuple[str, str, str, Callable[[dict, list[str]], tuple[str, str]]]] = [
    (
        "Test 1",
        "3d",
        "A ball is launched from the ground at 20 m/s at an angle of 30 degrees. Take g = 10 m/s². Find its flight time, horizontal range, and maximum height.",
        check_test1,
    ),
    (
        "Test 2",
        "3d",
        "A projectile is launched from a 15 m cliff at 30 m/s at an angle of 30 degrees. Take g = 9.8 m/s². Find the flight time, horizontal range, and maximum height.",
        check_test2,
    ),
    (
        "Test 3",
        "2d",
        "Plot f(x) = x^2 - 6x + 5 and find its derivative and tangent line at x = 4.",
        check_test3,
    ),
    (
        "Test 4",
        "2d",
        "Insert 40, 20, 60, 10, 30, 50, 70 into a Binary Search Tree and explain each step.",
        check_test4,
    ),
    (
        "Test 5",
        "2d",
        "Show a forward pass through a 2-3-1 neural network with inputs [0.5, 0.9] using ReLU activation and explain what each layer computes.",
        check_test5,
    ),
    (
        "Test 6",
        "2d",
        "Trace binary search to find the target 23 in the sorted array [4, 8, 15, 16, 23, 42, 50].",
        check_test6,
    ),
]


def main() -> int:
    with httpx.Client() as client:
        health = client.get(f"{BASE_URL}/health", timeout=10.0)
        health.raise_for_status()
        print("Health:", health.json())

        results: list[CheckResult] = []
        for test_id, mode, prompt, checker in TESTS:
            print(f"\n=== Running {test_id} ({mode}) ===")
            res = CheckResult(test_id=test_id, engine_mode=mode)
            try:
                job = _run_job(client, prompt, mode)
            except Exception as exc:
                res.failures.append(f"execution error: {exc}")
                results.append(res)
                print(f"FAIL: {res.failures}")
                continue

            res.actual_engine = str(job.get("engine") or "")
            if job.get("status") != "done":
                res.failures.append(f"status={job.get('status')!r}, error={job.get('error')!r}")
            if job.get("error") is not None:
                res.failures.append(f"error is not None: {job.get('error')!r}")

            if mode == "3d" and res.actual_engine != "3d_contyer":
                res.failures.append(f"cross-routed: expected 3d_contyer, got {res.actual_engine!r}")
            if mode == "2d" and res.actual_engine not in ("2d_math", "2d_manimator", "run_pipeline"):
                res.failures.append(f"cross-routed: expected 2D engine, got {res.actual_engine!r}")

            exp_sum, act_sum = checker(job, res.failures)
            res.expected_summary = exp_sum
            res.actual_summary = act_sum
            res.video_duration = _verify_video(client, job.get("video_url"), res.failures)
            res.status = "PASS" if not res.failures else "FAIL"
            results.append(res)
            print(f"Result: {res.status} | duration={res.video_duration}s | failures={res.failures}")

    print("\n=== SUMMARY ===")
    for r in results:
        print(f"{r.test_id} | {r.actual_engine or r.engine_mode} | {r.status} | dur={r.video_duration}s | {r.failures}")
    return 0 if all(r.status == "PASS" for r in results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
