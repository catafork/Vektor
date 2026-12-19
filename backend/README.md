# CatalystBackend

Production-ready, hackathon-resilient FastAPI backend that orchestrates a compiled C# 3D engine
(`engines/contyer_3d/Contyer.CLI.dll`) and leaves a clean plug-in slot for a 2D Python math engine
(`engines/math_2d/manimater/`).

## What it does

Accepts a text prompt and/or an uploaded textbook image, routes it through an AI router (Ollama
`gemma4:12b-it-qat` or a deterministic offline mock) to pick either the **3D Contyer engine** or the
**2D Manimater engine**, renders a silent MP4 video, and serves it over HTTP. Designed so a friend can
pick it up in a fresh opencode session and push to GitHub.

## Architecture

```
app/
  main.py            FastAPI app: /health, /generate, /render, /jobs/{job_id}, /videos static mount
  config.py          Pydantic Settings (.env) — LLM_MODE, OLLAMA_*, MANIMATER_PYTHON, etc.
  schemas.py         Pydantic models: RouterOutput, RenderRequest, JobResponse
  router_llm.py      AI router — Ollama /api/chat (think=False, format=json, retry guard) + offline_mock
  workers.py         Job runner with asyncio.Semaphore(MAX_CONCURRENT_RENDERS) + atomic cache writes
  cache.py           SHA-256 cache key from (engine, scene, sorted params) + ffprobe validation
  engines/
    base.py          BaseEngineAdapter ABC (validate_request, canonical_cache_payload, render)
    contyer_3d.py    Contyer3DAdapter — runs `dotnet Contyer.CLI.dll --input scene.json --output out.mp4`
    manimater_2d.py  Manimater2DAdapter — runs isolated venv python engines/math_2d/cli.py
    __init__.py      EngineRegistry: auto-registers "3d_contyer" and "2d_math"
engines/
  contyer_3d/        Compiled C# CLI (Contyer.CLI.dll + .exe). --input scene.json --output out.mp4
  math_2d/
    cli.py           Unified 2D CLI wrapper: storyboard-direct + topic-agent modes, video-only MP4
    manimater/       Cloned Manimater repo (gitignored) + isolated .venv (gitignored)
outputs/             Rendered MP4s (gitignored)
tmp/                 Uploaded images (gitignored)
```

### Engine adapters (plug-in slot)

Adding a third engine means:
1. Subclass `BaseEngineAdapter` in `app/engines/<name>.py`.
2. Register it in `app/engines/__init__.py` via `register("<name>", Adapter())`.
3. Update `RouterOutput.engine` Literal and `RenderRequest.engine` Literal in `app/schemas.py`.

The 2D engine runs in an **isolated virtualenv** (`engines/math_2d/manimater/.venv`) so its heavy
Manim dependency chain never collides with the FastAPI `.venv`.

## API

| Endpoint | Method | Body | Response |
|----------|--------|------|----------|
| `/health` | GET | — | `{"dotnet": true, "ffmpeg": true, "ffprobe": true, "contyer_dll": true, "manimater_python": true, "llm_mode": "offline_mact", "status": "ok"}` |
| `/generate` | POST | `multipart/form-data`: `prompt` (optional str), `image` (optional UploadFile) | `{"job_id": "..."}` immediately; pipeline runs in background |
| `/render` | POST | `application/json`: `RenderRequest` (`engine`, `scene`, `params`, `storyboard?`, `mode`) | `{"job_id": "..."}` immediately; skips AI router |
| `/jobs/{job_id}` | GET | — | `JobResponse` with `stage` (`queued`/`routing`/`rendering_video`/`done`/`failed`), `video_url`, `cached`, `render_time_sec`, `error` |
| `/videos/{hash}.mp4` | GET | static file | rendered MP4 |

### Job lifecycle

`queued` → `routing` → `rendering_video` → `done` | `failed`

### Caching

Cache key = `sha256(normalized({"engine", "scene", sorted params}))`. If `outputs/{hash}.mp4` exists and
passes ffprobe validation, it is returned immediately (`cached: true`). Renders are written atomically
to a `.tmp.mp4` then `os.replace()`'d into place, so corrupt files are never cached.

## LLM modes (`LLM_MODE`)

| Mode | Behaviour |
|------|-----------|
| `offline_mock` | Deterministic regex/keyword extractor. Zero network. Classifies 3D physics vs 2D math/CS/ML/circuits and builds a direct storyboard JSON. |
| `ollama` | Calls `POST {OLLAMA_URL}/api/chat` with `think: False`, `format: "json"`, `temperature: 0.1`, compact system prompt. 1-retry guard with correction turn. Falls back to `offline_mock` if unreachable. |
| `gemini` | Calls Gemini API with structured JSON output (kept for completeness). |

Default: `offline_mock` — test end-to-end with zero external API keys.

## Quick start

### Prerequisites (host)
- Python 3.11+ (3.14 tested)
- [dotnet SDK](https://dotnet.microsoft.com/download) (for Contyer.CLI)
- ffmpeg + ffprobe on PATH

### 1. Clone & configure

```bash
git clone <your-repo-url>
cd CatalystBackend
cp .env.example .env   # edit LLM_MODE if you have Ollama
```

### 2. FastAPI venv

```bash
python -m venv .venv
# Windows:
.venv\Scripts\Activate.ps1
# Linux/macOS:
source .venv/bin/activate
pip install -r requirements.txt
```

### 3. Manimater 2D venv (isolated)

The 2D engine needs Manim + friends in its own venv so it doesn't collide with FastAPI:

```bash
cd engines/math_2d/manimater
python -m venv .venv
# Windows:
.venv\Scripts\Activate.ps1
# Linux/macOqwen3.5:4bS:
source .venv/bin/activate
pip install -e ".[dev]"
# verify
python -m manimate.preview --list
cd ../../..
```

> `engines/math_2d/manimater/` and its `.venv` are gitignored (cloned repo). Each contributor
> creates their own isolated venv.

### 4. Run the server

```bash
# Windows:
.venv\Scripts\Activate.ps1
uvicorn app.main:app --host 127.0.0.1 --port 8000
# Linux/macOS:
source .venv/bin/activate
uvicorn app.main:app --host 127.0.0.1 --port 8000
```

### 5. Smoke test

```bash
# Health
curl http://127.0.0.1:8000/health

# 3D projectile (offline_mock)
curl -X POST http://127.0.0.1:8000/generate -F "prompt=A ball is thrown at 28 m/s at 45 degrees from a 12m cliff"

# Poll the job
curl http://127.0.0.1:8000/jobs/<job_id>

# Direct render (bypass AI router)
curl -X POST http://127.0.0.1:8000/render \
  -H "Content-Type: application/json" \
  -d '{"engine":"3d_contyer","scene":"projectile_motion","params":{"v0":28,"angle_deg":45,"height":12,"gravity":9.81}}'
```

Watch `server.out`/`server.err` if you launched with redirected output, or just run uvicorn in the
foreground to see logs.

## Pushing to GitHub

```bash
git add -A
git commit -m "feat: initial catalyst backend"
git remote add origin <your-github-repo-url>
git push -u origin main
```

Everything in `.gitignore` (`.venv/`, `engines/math_2d/manimater/`, `outputs/`, `tmp/`, `.env`,
`__pycache__/`) is excluded. Your friend clones the repo, creates their own venvs, and runs
`uvicorn app.main:app`.

## For a friend joining via opencode

1. Clone the repo.
2. Create `.venv` (FastAPI) and `engines/math_2d/manimater/.venv` (Manimater).
3. `pip install -r requirements.txt` and `pip install -e ".[dev]"` in the manimater venv.
4. `cp .env.example .env` and tune `LLM_MODE`.
5. Run `uvicorn app.main:app --reload` and hit `/health`.
6. When you're done, `git add -A`, `git commit`, `git push`.

## File layout

```
CatalystBackend/
├── .env.example
├── .gitignore
├── README.md
├── requirements.txt
├── sample_scene.json
├── app/
│   ├── __init__.py
│   ├── cache.py
│   ├── config.py
│   ├── main.py
│   ├── router_llm.py
│   ├── schemas.py
│   ├── workers.py
│   └── engines/
│       ├── __init__.py        # EngineRegistry
│       ├── base.py            # BaseEngineAdapter ABC
│       ├── contyer_3d.py      # Contyer3DAdapter
│       └── manimater_2d.py    # Manimater2DAdapter
├── engines/
│   ├── contyer_3d/            # Contyer.CLI.dll + runtime (compiled C# 3D engine)
│   └── math_2d/
│       ├── cli.py             # 2D CLI wrapper (storyboard-direct + topic-agent)
│       └── manimater/         # cloned Manimater repo + isolated .venv (gitignored)
├── outputs/                   # rendered MP4s (gitignored)
└── tmp/                       # uploaded images (gitignored)
```

## Design decisions

- **No in-process Manim imports in FastAPI.** The FastAPI `.venv` never imports `manimate`.
  Storyboard JSON structure is validated with Pydantic in `app/schemas.py`;
  `manimate.storyboard.validate` runs strictly inside `engines/math_2d/cli.py`.
- **Video-only MP4s.** All TTS/audio synthesis was removed. Both engines render silent MP4s.
- **Atomic cache writes.** Render → `.tmp.mp4` → ffprobe validate → `os.replace()`.
- **Windows-safe subprocesses.** `CREATE_NO_WINDOW` on Windows, `stdin=DEVNULL`,
  `asyncio.wait_for(proc.communicate(), timeout=180)` everywhere.
- **Lifespan cleanup.** Tracked `asyncio.Task` objects are cancelled on shutdown; `tmp/` is cleaned.
- **Job cap.** In-memory `JOBS` store evicts the oldest beyond `MAX_JOBS` (200).