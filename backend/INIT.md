# INIT — CatalystBackend opencode session handoff

This file is for a collaborator who picks up this repo in a **fresh opencode session**.
It tells you exactly what exists, what state it's in, and what to do next.

## Status (committed)

- Branch: `main`, working tree clean.
- Last commit: `55edf47` — "fix: require Contyer.CLI exit code 0, remove exit-3 quirk workaround"
- Everything builds and a TestClient smoke test passed:
  - 3D projectile → `engine: 3d_contyer`, valid h264 video-only MP4, ~0.48s render.
  - 2D function plot → `engine: 2d_math`, valid h264 video-only MP4, ~10s render.
  - Cache hit → `cached: true`, ~0.03s.

## Repo layout (what matters)

```
app/            FastAPI backend (main.py, config.py, schemas.py, router_llm.py,
                workers.py, cache.py, engines/{base,contyer_3d,manimater_2d})
engines/contyer_3d/   compiled C# CLI (Contyer.CLI.dll) — DO NOT modify
engines/math_2d/cli.py   2D CLI wrapper (storyboard-direct + topic-agent)
engines/math_2d/manimater/ cloned Manimater repo + isolated .venv (GITIGNORED)
outputs/        rendered MP4s (gitignored)
tmp/            uploaded images (gitignored)
.env            local overrides (gitignored) — copy from .env.example
```

## What you need to do before running

### 1. FastAPI venv (root)

```bash
python -m venv .venv
# Windows: .venv\Scripts\Activate.ps1
# Linux/macOS: source .venv/bin/activate
pip install -r requirements.txt
```

### 2. Manimater 2D venv (isolated — required for 2D engine)

```bash
cd engines/math_2d/manimater
python -m venv .venv
# Windows: .venv\Scripts\Activate.ps1
# Linux/macOS: source .venv/bin/activate
pip install -e ".[dev]"
python -m manimate.preview --list   # should list ~90 components
cd ../../..
```

> `engines/math_2d/manimater/` and its `.venv` are gitignored. Each machine creates its own.

### 3. Environment

```bash
cp .env.example .env
# edit LLM_MODE if you have Ollama running; default is offline_mock (zero network)
```

### 4. Run

```bash
uvicorn app.main:app --host 127.0.0.1 --port 8000
```

### 5. Verify

```bash
curl http://127.0.0.1:8000/health
# expect: {"dotnet":true,"ffmpeg":true,"ffprobe":true,"contyer_dll":true,"manimater_python":true,"llm_mode":"offline_mock","status":"ok"}

curl -X POST http://127.0.0.1:8000/generate -F "prompt=A ball is thrown at 28 m/s at 45 degrees from a 12m cliff"
# returns {"job_id":"..."} — poll /jobs/{job_id} until status=done
```

## Key files to touch

| Goal | File |
|------|------|
| Add a new engine | `app/engines/<name>.py` + register in `app/engines/__init__.py` + update Literals in `app/schemas.py` |
| Change LLM routing | `app/router_llm.py` (compact system prompt + `_ollama` + `offline_mock`) |
| Change job stages/concurrency | `app/workers.py` (`RENDER_SEMAPHORE`, `_STAGE_ORDER`) |
| Change cache key | `app/cache.py` (`cache_key`) |
| Change API routes | `app/main.py` |
| 2D CLI behaviour | `engines/math_2d/cli.py` |

## Pushing to GitHub

```bash
git add -A
git commit -m "feat: your change"
git remote add origin <your-repo-url>   # if not already set
git push -u origin main
```

Everything in `.gitignore` is excluded: `.venv/`, `engines/math_2d/manimater/`,
`outputs/`, `tmp/`, `.env`, `__pycache__/`.

## opencode notes

- This repo is analyzed by REA/opencode. Binary analysis (Ghidra/Hopper/Cutter) targets
  `engines/contyer_3d/Contyer.CLI.dll` if you need to reverse the 3D engine.
- The 3D CLI accepts: `--input <scene.json> --output <out.mp4>` (and `--audio` historically,
  but audio is now removed).
- `sample_scene.json` locks the exact JSON property names the Contyer CLI expects:
  `scene`, `width`, `height`, `fps`, `durationSec`, `params.{v0, angle_deg, height, gravity}`.

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `ModuleNotFoundError: manimate` | You forgot to create/activate `engines/math_2d/manimater/.venv` and `pip install -e ".[dev]"` |
| `dotnet: command not found` | Install .NET SDK |
| `ffmpeg/ffprobe not found` | Install ffmpeg |
| `llm_mode: offline_mock` when you wanted Ollama | Set `LLM_MODE=ollama` in `.env` and run Ollama at `localhost:11434` with `gemma4:12b-it-qat` pulled |
| 2D render fails on `callout kind` | `cli.py` normalizes invalid kinds to `"takeaway"` before Manimater validation |
