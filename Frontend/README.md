# Catalyst Frontend

AI-powered 3D physics and 2D math/CS simulation frontend. Users type a physics/math question or upload a photo of a textbook problem; the backend routes it to a 3D physics engine (`3d_contyer`) or a 2D Manim explainer engine (`2d_math`), returning a silent MP4 visualization alongside step-by-step analytical solutions.

## Tech stack
- React 19 + TypeScript + Vite (dev server on port 5173)
- Tailwind CSS, lucide-react, native fetch API

## Getting started
```bash
cp .env.example .env
npm install
npm run dev
# open http://localhost:5173
```

## Scripts
- `npm run dev` — start Vite dev server (port 5173)
- `npm run build` — TypeScript check + Vite production build
- `npm run lint` — ESLint

## Backend contract
Reads `VITE_API_BASE_URL` (default `http://127.0.0.1:8000`) and consumes:
- `GET /health`
- `POST /generate` (multipart/form-data: `prompt`, `image`)
- `POST /render` (application/json)
- `GET /jobs/{job_id}` (polled every 400 ms)

## Notes
- All videos are silent MP4s (`autoPlay loop muted playsInline`).
- `/render` returns `steps: []`; analytical steps are preserved from the last `/generate` job.
- Slider updates are debounced at 350 ms with a monotonic request ID + `AbortController` to ignore stale responses.
