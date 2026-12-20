"""Dedicated 3D and 2D LLM router objects (llm_3d and llm_2d).

Each instance has its own system prompt, engine-filtered RAG lookup, Ollama
client settings (gemma4:e4b, num_ctx=16384, temperature=0.2), and deterministic
same-engine fallback so 2D requests never leak to 3D or vice versa.
"""
from __future__ import annotations

import json
import logging
from typing import Literal

import httpx

from app.config import settings
from app.router_llm import (
    _classify_2d,
    _format_rag_context,
    _strip_code_fences,
    _validate_router_output,
    compute_projectile_solution,
    image_to_raw_b64,
    offline_mock_2d,
    offline_mock_3d,
)
from app.schemas import RouterOutput
from rag.vector_db import search as rag_search

logger = logging.getLogger("catalyst.llm_engines")

SYSTEM_PROMPT_3D = """You are the 3D Physics AI router and tutor for Catalyst.
Read the user's text prompt, optional uploaded textbook image, and Retrieved 3D Documentation, then return ONE valid JSON object only. No markdown, no prose, no code fences.

Target engine & scene:
- "engine": "3d_contyer"
- "scene": "projectile_motion"
- "storyboard": null

Required params:
{
  "v0": float (initial launch speed in m/s; solve from kinematics if unknown, default 40.0),
  "angle_deg": float (launch angle above horizontal in degrees, 5..85, default 45.0),
  "height": float (INITIAL launch elevation y0 above ground in meters; MUST be 0.0 for ground launches or when no cliff/tower/ledge is stated; NEVER put maximum apex height H here),
  "gravity": float (positive m/s^2; extract explicit g like 9.8, 10, Moon=1.62, Mars=3.71; default 9.81 only when omitted)
}

Required explanation object:
{
  "overview": "2-3 clear sentences explaining the physics concept and trajectory.",
  "key_formulas": ["vx = v0 cos(theta), vy = v0 sin(theta)", "..."],
  "steps": ["Resolve initial velocity: ...", "..."],
  "scene_notes": [],
  "takeaway": "One concise concluding insight."
}

Rules:
- Populate both "steps" and "explanation.steps" with the same unnumbered steps (do NOT prepend "1. ", "2. ").
- Never invent values that contradict the prompt or image.
- Return valid JSON only.
"""

SYSTEM_PROMPT_2D = """You are the 2D Math, Algorithms & CS/ML AI router and tutor for Catalyst (Manimator 2D engine).
Read the user's text prompt, optional uploaded textbook image, and Retrieved 2D Manimator Component Documentation, then return ONE valid JSON object only. No markdown, no prose, no code fences.

Target engine:
- "engine": "2d_math" (NEVER return "3d_contyer")

Output schema:
{
  "engine": "2d_math",
  "scene": string (primary component name, e.g. "function_plot", "binary_search_tree", "neural_network"),
  "params": object,
  "storyboard": {
    "title": string,
    "explanation": {
      "overview": "2-3 clear sentences explaining the concept and animation.",
      "key_formulas": ["..."],
      "steps": ["..."],
      "scene_notes": ["Scene 1: ...", "Scene 2: ..."],
      "takeaway": "One concise concluding insight."
    },
    "scenes": [
      {
        "scene_id": "scene_01",
        "component": string (MUST be a real component from the Retrieved 2D Manimator Documentation),
        "narration_note": string,
        "params": object
      }
    ]
  },
  "explanation": { "overview": string, "key_formulas": string[], "steps": string[], "scene_notes": string[], "takeaway": string },
  "steps": string[]
}

Rules:
- Cap storyboard.scenes to 2-5 scenes using ONLY components documented in Retrieved 2D Manimator Documentation.
- Do NOT prepend "1. ", "2. " to step strings.
- Return valid JSON only.
"""


OLLAMA_3D_FORMAT_SCHEMA: dict = {
    "type": "object",
    "required": ["engine", "scene", "params", "steps", "explanation"],
    "properties": {
        "engine": {"type": "string", "enum": ["3d_contyer"]},
        "scene": {"type": "string", "enum": ["projectile_motion"]},
        "params": {
            "type": "object",
            "required": ["v0", "angle_deg", "height", "gravity"],
            "properties": {
                "v0": {"type": "number"},
                "angle_deg": {"type": "number"},
                "height": {"type": "number"},
                "gravity": {"type": "number"},
            },
        },
        "steps": {"type": "array", "items": {"type": "string"}},
        "explanation": {
            "type": "object",
            "required": ["overview", "key_formulas", "steps", "scene_notes", "takeaway"],
            "properties": {
                "overview": {"type": "string"},
                "key_formulas": {"type": "array", "items": {"type": "string"}},
                "steps": {"type": "array", "items": {"type": "string"}},
                "scene_notes": {"type": "array", "items": {"type": "string"}},
                "takeaway": {"type": "string"},
            },
        },
        "storyboard": {"type": ["object", "null"]},
    },
}


class BaseRouterLLM:
    engine_mode: Literal["3d", "2d"]
    expected_engine: str
    system_prompt: str
    temperature: float = 0.2
    format_schema: str | dict = "json"

    def retrieve_docs(self, query: str, top_k: int = 5) -> list[dict]:
        return rag_search(query, top_k=top_k, engine=self.engine_mode)

    def normalize_parsed(self, parsed: dict) -> dict:
        return parsed

    def postprocess_output(self, out: RouterOutput) -> RouterOutput:
        p = out.params or {}
        steps, exp = compute_projectile_solution(
            float(p.get("v0", 40.0)),
            float(p.get("angle_deg", 45.0)),
            float(p.get("height", 0.0)),
            float(p.get("gravity", 9.81)),
        )
        out.steps = steps
        out.explanation = exp
        return out

    def fallback(self, prompt: str) -> RouterOutput:
        raise NotImplementedError

    def postprocess_output(self, out: RouterOutput, prompt: str = "") -> RouterOutput:
        return out

    async def route(self, prompt: str, image_path: str | None = None) -> RouterOutput:
        query = (prompt or "").strip() or f"{self.engine_mode} simulation"
        retrieved_docs = self.retrieve_docs(query, top_k=5)
        sources = [f"{d['source_file']}:{d['component']}({d['score']})" for d in retrieved_docs]
        logger.info(f"[llm_{self.engine_mode}] model={settings.OLLAMA_MODEL} rag={sources}")
        print(f"[llm_{self.engine_mode}] model={settings.OLLAMA_MODEL} rag={sources}")

        if settings.LLM_MODE != "ollama":
            return self.fallback(prompt)

        user_text = (prompt or "").strip()
        if image_path and not user_text:
            user_text = (
                "Read the problem in this image, extract exact simulation parameters, "
                "and return valid JSON matching the schema."
            )

        rag_context = _format_rag_context(retrieved_docs)
        system_content = f"{self.system_prompt}\n\n{rag_context}" if rag_context else self.system_prompt
        messages: list[dict] = [{"role": "system", "content": system_content}]
        user_content: dict = {"role": "user", "content": user_text}
        if image_path:
            user_content["images"] = [image_to_raw_b64(image_path)]
        messages.append(user_content)

        payload = {
            "model": settings.OLLAMA_MODEL,
            "messages": messages,
            "stream": False,
            "think": False,
            "format": self.format_schema,
            "keep_alive": settings.OLLAMA_KEEP_ALIVE,
            "options": {
                "temperature": self.temperature,
                "num_ctx": settings.OLLAMA_NUM_CTX,
            },
        }

        last_error = ""
        for attempt in range(2):
            try:
                async with httpx.AsyncClient(timeout=60.0) as client:
                    resp = await client.post(f"{settings.ollama_base_url}/api/chat", json=payload)
                    resp.raise_for_status()
                    data = resp.json()
            except Exception as exc:
                last_error = f"Ollama unreachable: {exc}"
                logger.warning(f"[llm_{self.engine_mode}] {last_error}")
                break

            content = data.get("message", {}).get("content", "")
            if not content:
                last_error = "Empty response from Ollama"
                continue

            content = _strip_code_fences(content)
            try:
                parsed = json.loads(content)
                if isinstance(parsed, dict):
                    parsed = self.normalize_parsed(parsed)
                out = _validate_router_output(parsed)
                if out.engine != self.expected_engine:
                    raise ValueError(f"Expected engine '{self.expected_engine}', got '{out.engine}'")
                return self.postprocess_output(out, user_text)
            except Exception as exc:
                last_error = f"Parse/validate error (attempt {attempt + 1}): {exc}"
                logger.warning(f"[llm_{self.engine_mode}] {last_error}")
                if attempt == 0:
                    messages.append({"role": "assistant", "content": content})
                    messages.append({
                        "role": "user",
                        "content": (
                            f"Your output failed validation: {last_error}. "
                            f"You MUST use engine '{self.expected_engine}'. Return ONLY valid JSON."
                        ),
                    })
                    payload["messages"] = messages
                    continue
                break

        if settings.LLM_FALLBACK_TO_MOCK:
            logger.warning(f"[llm_{self.engine_mode}] falling back to deterministic {self.engine_mode} solver ({last_error})")
            return self.fallback(prompt)
        raise RuntimeError(last_error)


class LLM3D(BaseRouterLLM):
    engine_mode = "3d"
    expected_engine = "3d_contyer"
    system_prompt = SYSTEM_PROMPT_3D
    format_schema = OLLAMA_3D_FORMAT_SCHEMA

    _PHYSICS_KEYS = ("v0", "angle_deg", "height", "gravity")

    def normalize_parsed(self, parsed: dict) -> dict:
        data = dict(parsed)
        params = data.get("params")
        if not isinstance(params, dict):
            params = {}
        for k in self._PHYSICS_KEYS:
            if k in data and k not in params:
                params[k] = data.pop(k)
        if params:
            data["params"] = params
        return data

    def postprocess_output(self, out: RouterOutput, prompt: str = "") -> RouterOutput:
        p = out.params or {}
        steps, exp = compute_projectile_solution(
            float(p.get("v0", 40.0)),
            float(p.get("angle_deg", 45.0)),
            float(p.get("height", 0.0)),
            float(p.get("gravity", 9.81)),
        )
        out.steps = steps
        out.explanation = exp
        return out

    def fallback(self, prompt: str) -> RouterOutput:
        return offline_mock_3d(prompt)


class LLM2D(BaseRouterLLM):
    engine_mode = "2d"
    expected_engine = "2d_math"
    system_prompt = SYSTEM_PROMPT_2D

    def postprocess_output(self, out: RouterOutput, prompt: str = "") -> RouterOutput:
        slug = _classify_2d((prompt or "").lower())
        if slug in ("function_2d", "bst_insert", "nn_forward"):
            det = offline_mock_2d(prompt)
            out.steps = det.steps
            if det.explanation is not None:
                out.explanation = det.explanation
        return out

    def fallback(self, prompt: str) -> RouterOutput:
        return offline_mock_2d(prompt)


llm_3d = LLM3D()
llm_2d = LLM2D()
