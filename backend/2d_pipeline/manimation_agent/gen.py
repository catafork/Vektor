"""Local Ollama (gemma4:e4b) client for 2d_pipeline (zero cloud SDKs)."""
from __future__ import annotations

import base64
import json
import os
import re
import urllib.error
import urllib.request
from typing import Any, Optional

from manimation_agent.system_prompt import (
    PLAN_PROMPT,
    STORYBOARD_REPAIR_PROMPT,
    SYSTEM_PROMPT,
)

OLLAMA_BASE_URL = os.environ.get("OLLAMA_BASE_URL", "http://localhost:11434").rstrip("/")
OLLAMA_MODEL = os.environ.get("OLLAMA_MODEL", "gemma4:e4b")
OLLAMA_NUM_CTX = int(os.environ.get("OLLAMA_NUM_CTX", "16384"))
LLM_TIMEOUT_SECONDS = 90.0
MAX_EMPTY_PLAN_ATTEMPTS = 2


def _strip_thinking_and_fences(text: str) -> str:
    cleaned = text.strip()
    cleaned = re.sub(r"<\|channel>thought[\s\S]*?(?:<channel\|>|(?=\{))", "", cleaned)
    cleaned = re.sub(r"^```(?:json)?\s*\n?", "", cleaned, flags=re.IGNORECASE)
    cleaned = re.sub(r"\n?```\s*$", "", cleaned)
    return cleaned.strip()


def _image_to_b64(image_path: str) -> str:
    with open(image_path, "rb") as f:
        return base64.b64encode(f.read()).decode("ascii")


def _generate(
    system_prompt: str,
    user: str,
    *,
    json_mode: bool = False,
    image_path: str | None = None,
) -> Optional[str]:
    user_msg: dict[str, Any] = {"role": "user", "content": user}
    if image_path and os.path.isfile(image_path):
        user_msg["images"] = [_image_to_b64(image_path)]

    payload: dict[str, Any] = {
        "model": OLLAMA_MODEL,
        "messages": [
            {"role": "system", "content": system_prompt},
            user_msg,
        ],
        "stream": False,
        "think": False,
        "options": {
            "num_ctx": OLLAMA_NUM_CTX,
            "temperature": 0.2,
        },
    }
    if json_mode:
        payload["format"] = "json"

    req = urllib.request.Request(
        f"{OLLAMA_BASE_URL}/api/chat",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=LLM_TIMEOUT_SECONDS) as resp:
            data = json.loads(resp.read().decode("utf-8"))
    except Exception:
        return None

    content = data.get("message", {}).get("content", "")
    if not isinstance(content, str) or not content.strip():
        return None
    return _strip_thinking_and_fences(content) if json_mode else content.strip()


def generate_plan(topic: str, image_path: str | None = None) -> Optional[str]:
    """Make the first local Ollama call and return a plain-text lesson plan."""
    for _ in range(MAX_EMPTY_PLAN_ATTEMPTS):
        content = _generate(PLAN_PROMPT, topic, json_mode=False, image_path=image_path)
        if content:
            return content
    return None


def generate_storyboard_response(
    plan: str,
    repair: bool = False,
    rag_context: str = "",
    image_path: str | None = None,
) -> Optional[str]:
    """Return raw storyboard JSON string from local gemma4:e4b with RAG context."""
    base_sys = STORYBOARD_REPAIR_PROMPT if repair else SYSTEM_PROMPT
    sys_prompt = f"{base_sys}\n\n{rag_context}" if rag_context else base_sys
    return _generate(sys_prompt, plan, json_mode=True, image_path=image_path)


def scrape_json_from_response(response: str | None) -> Optional[Any]:
    """Extract and parse JSON from a model response."""
    if not response or not isinstance(response, str):
        return None
    cleaned = _strip_thinking_and_fences(response)

    fence_match = re.search(
        r"```(?:json)?\s*\n?(.*?)\n?\s*```", cleaned, re.DOTALL | re.IGNORECASE
    )
    if fence_match:
        candidate = fence_match.group(1).strip()
        try:
            return json.loads(candidate)
        except json.JSONDecodeError:
            pass

    decoder = json.JSONDecoder()
    for start, char in enumerate(cleaned):
        if char not in "{[":
            continue
        try:
            value, _ = decoder.raw_decode(cleaned[start:])
        except json.JSONDecodeError:
            continue
        if isinstance(value, (dict, list)):
            return value
    return None
