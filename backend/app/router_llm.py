import base64
import json
import logging
import math
import os
import re

try:
    import httpx
except ImportError:  # pragma: no cover - optional in isolated 2D render venv
    httpx = None  # type: ignore[assignment]

try:
    from PIL import Image, ImageOps
except ImportError:  # pragma: no cover
    Image = None  # type: ignore[assignment]
    ImageOps = None  # type: ignore[assignment]

from app.config import settings
from app.schemas import ExplanationSpec, RouterOutput
from rag.vector_db import search as rag_search

logger = logging.getLogger("vektor.router")

# ---------------------------------------------------------------------------
# Compact system prompt (~450-600 tokens) for Ollama router.
# ---------------------------------------------------------------------------

ROUTER_SYSTEM_PROMPT = """You are the AI router and physics/math/CS tutor for Catalyst, a deterministic simulation video backend.
Read the user's text prompt, optional uploaded textbook image, and the Retrieved Component Documentation below, then return ONE valid JSON object only. No markdown, no prose, no code fences.

Choose engine & scene:
- "3d_contyer" -> scene: "projectile_motion"
  Use for 3D projectile motion / kinematics.
  params: { "v0": float, "angle_deg": float, "height": float, "gravity": float }
  - height is INITIAL launch elevation y0 (MUST be 0.0 for ground launches or when no cliff/tower/ledge is stated; NEVER put maximum apex height H here).
  - Extract explicit gravity (e.g. g = 9.8, 9.8 m/s^2, Moon = 1.62, Mars = 3.71); default 9.81 only when omitted.
  - Solve unknown v0 or angle_deg analytically before returning params.

- "2d_math" -> primary scenes:
  1. "function_2d": derivatives, tangent lines, slopes, polynomials f(x) = ax^3 + bx^2 + cx + d.
     params: { "scene": "function_2d", "a": float, "b": float, "c": float, "d": float, "x0": float }
  2. "bst_insert": Binary Search Tree insertion & traversal.
     params: { "scene": "bst_insert", "values": int[] (3-10 unique integers) }
  3. "nn_forward": Neural Network forward pass.
     params: { "scene": "nn_forward", "arch": int[] (2-4 layers, 1-4 nodes each), "inputs": float[], "activation": "relu" | "sigmoid" }
  Also supports legacy storyboard scenes ("bar_chart", "circuit", "synchronous_motor", "pid_response", "cpu_pipeline").

Output schema:
{
  "engine": "3d_contyer" | "2d_math",
  "scene": "projectile_motion" | "function_2d" | "bst_insert" | "nn_forward" | string,
  "params": object,
  "storyboard": object | null (MUST be null for 3d_contyer; required {"title": string, "scene": string, "scenes": [{"component": string, "params": object}]} for 2d_math),
  "steps": string[]
}

Rules for Meaningful Simulations & Explanations:
1. Ground every parameter strictly in the Retrieved Component Documentation and the user's prompt/image. Never invent values that contradict the prompt; use documented defaults only for omitted fields.
2. Make "steps" genuinely educational and self-contained (3-6 steps):
   - Show the symbolic formula or rule first, substitute the actual numbers with units, and state the computed result and its physical/mathematical meaning (e.g. "Time of flight: t = (vy + sqrt(vy^2 + 2gh)) / g = 3.61 s — total time until ground impact").
   - For BST, trace the left/right comparisons for key insertions and conclude with the sorted in-order traversal.
   - For Neural Networks, explain the input vector, weighted sum z = Wx + b, non-linear activation, and final output meaning.
   - Do NOT prepend "1. ", "2. ", etc. to step strings (the UI numbers steps automatically).
3. If the prompt is ambiguous or conversational, pick the closest matching simulation component and explain the assumptions clearly in the first step.
4. Return valid JSON only.
"""


def resize_image_for_vision(image_path: str, max_width: int = 1024) -> str:
    """Fix EXIF orientation and resize an uploaded image to max_width px wide JPEG."""
    with Image.open(image_path) as raw_img:
        img = ImageOps.exif_transpose(raw_img)
        if img.width > max_width:
            ratio = max_width / img.width
            new_height = int(img.height * ratio)
            img = img.resize((max_width, new_height), Image.LANCZOS)
        out_path = image_path.rsplit(".", 1)[0] + "_vision.jpg"
        img.convert("RGB").save(out_path, "JPEG", quality=85)
    return out_path


def image_to_data_url(image_path: str) -> str:
    ext = os.path.splitext(image_path)[1].lower().lstrip(".")
    mime = f"image/{ext}" if ext in ("png", "jpg", "jpeg", "webp") else "image/jpeg"
    with open(image_path, "rb") as f:
        b64 = base64.b64encode(f.read()).decode("ascii")
    return f"data:{mime};base64,{b64}"


def image_to_raw_b64(image_path: str) -> str:
    """Return raw base64-encoded image (no data URL prefix) for Ollama."""
    with open(image_path, "rb") as f:
        return base64.b64encode(f.read()).decode("ascii")


def _strip_code_fences(text: str) -> str:
    """Remove Gemma thinking blocks and accidental markdown code fences."""
    text = text.strip()
    # Strip <|channel>thought ... <channel|> or anything before the first '{'
    text = re.sub(r"<\|channel>thought[\s\S]*?(?:<channel\|>|(?=\{))", "", text)
    text = re.sub(r"^```(?:json)?\s*\n?", "", text)
    text = re.sub(r"\n?```\s*$", "", text)
    return text.strip()


def _format_rag_context(retrieved_docs: list[dict]) -> str:
    if not retrieved_docs:
        return ""
    parts = ["Retrieved Component Documentation:"]
    for i, doc in enumerate(retrieved_docs, start=1):
        parts.append(
            f"[{i}] {doc['source_file']} (score={doc['score']}):\n{doc['chunk_text']}"
        )
    return "\n\n".join(parts)


def _validate_router_output(data: dict) -> RouterOutput:
    """Validate parsed JSON against RouterOutput schema."""
    return RouterOutput(**data)


async def _ollama(
    prompt: str,
    image_path: str | None,
    retrieved_docs: list[dict],
) -> RouterOutput:
    """Route via Ollama /api/chat (gemma4:e4b) with RAG context, retry guard, and fallback."""

    user_text = prompt.strip() if prompt else ""
    if image_path and not user_text:
        user_text = (
            "Read the physics or math problem in this image, solve for any "
            "missing simulation parameters, and return the JSON."
        )

    rag_context = _format_rag_context(retrieved_docs)
    system_content = ROUTER_SYSTEM_PROMPT
    if rag_context:
        system_content = f"{ROUTER_SYSTEM_PROMPT}\n\n{rag_context}"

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
        "format": "json",
        "keep_alive": settings.OLLAMA_KEEP_ALIVE,
        "options": {
            "temperature": 0.2,
            "num_ctx": settings.OLLAMA_NUM_CTX,
        },
    }

    last_error = ""

    for attempt in range(2):
        try:
            async with httpx.AsyncClient(timeout=60.0) as client:
                resp = await client.post(
                    f"{settings.ollama_base_url}/api/chat", json=payload
                )
                resp.raise_for_status()
                data = resp.json()
        except Exception as exc:
            last_error = f"Ollama unreachable: {exc}"
            logger.warning(last_error)
            break

        content = data.get("message", {}).get("content", "")
        if not content:
            last_error = "Empty response from Ollama"
            logger.warning(last_error)
            continue

        content = _strip_code_fences(content)

        try:
            parsed = json.loads(content)
            return _validate_router_output(parsed)
        except Exception as exc:
            last_error = f"Parse/validate error (attempt {attempt + 1}): {exc}"
            logger.warning(last_error)
            if attempt == 0:
                messages.append({"role": "assistant", "content": content})
                messages.append(
                    {
                        "role": "user",
                        "content": (
                            "Your previous output failed validation: "
                            f"{last_error}. Return ONLY valid JSON matching the schema. No markdown."
                        ),
                    }
                )
                payload["messages"] = messages
                continue
            break

    # Fallback
    if settings.LLM_FALLBACK_TO_MOCK:
        logger.error(f"Ollama routing failed ({last_error}); falling back to offline_mock")
        return offline_mock(prompt)
    raise RuntimeError(last_error)


# ---------------------------------------------------------------------------
# Offline mock (deterministic fallback)
# ---------------------------------------------------------------------------

DEFAULT_PARAMS = {"v0": 40.0, "angle_deg": 45.0, "height": 0.0, "gravity": 9.81}

_PHYSICS_KEYWORDS = [
    "projectile", "ball", "thrown", "throw", "gravity", "velocity", "cliff",
    "launch", "trajectory", "m/s", "angle", "degrees", "falling", "kinematic",
    "parabolic", "range", "height", "v0", "initial velocity",
]

_TWO_D_KEYWORDS = [
    "binary search tree", "bst", "insert", "tree", "node",
    "neural", "nn", "forward", "relu", "sigmoid", "perceptron", "layer", "network", "ml",
    "derivative", "tangent", "slope", "function", "plot", "f(x)", "x^2", "x^3", "x²", "x³",
    "bar chart", "graph", "quadratic", "circuit", "motor", "synchronous", "pid", "cpu",
    "pipeline", "transformer", "attention", "kv cache", "sort", "stack", "queue",
    "graph traversal", "phasor", "power triangle", "waveform",
]


def _storyboard(title: str, scenes: list[dict]) -> dict:
    return {"title": title, "scenes": scenes}


def _scene(component: str, params: dict) -> dict:
    return {"component": component, "params": params}


def _2d_menu(scene_slug: str, params: dict) -> tuple[str, dict, list[str]]:
    """Return (title, storyboard, steps) for a known 2D scene slug."""
    steps: list[str] = []

    if scene_slug == "binary_search_tree":
        values = params.get("values", [8, 3, 10, 1, 6, 14])
        traversal = params.get("traversal", "inorder")
        title = f"Binary Search Tree: {traversal}"
        storyboard = _storyboard(title, [
            _scene("title_card", {"title": "Binary Search Tree", "subtitle": f"Insert: {values}"}),
            _scene("binary_search_tree", {"values": values, "traversal": traversal}),
            _scene("callout", {"text": "BST search takes O(log n) on a balanced tree.", "kind": "takeaway"}),
        ])
        steps = [
            f"1. Insert values {values} into a binary search tree.",
            f"2. Perform {traversal} traversal to visit nodes in sorted order.",
            "3. Search time is O(log n) on a balanced tree, O(n) worst case.",
        ]
        return title, storyboard, steps

    if scene_slug == "neural_network":
        layers = params.get("layers", [3, 5, 4, 2])
        title = f"Neural Network: {layers}"
        storyboard = _storyboard(title, [
            _scene("title_card", {"title": "Neural Network", "subtitle": f"Layers: {layers}"}),
            _scene("neural_network", {"layers": layers, "forward_pass": True}),
            _scene("callout", {"text": "Each layer transforms the input toward the output.", "kind": "takeaway"}),
        ])
        steps = [
            f"1. Define layer sizes: {layers}.",
            "2. Propagate input forward through weighted layers.",
            "3. Apply activation at each neuron to produce output.",
        ]
        return title, storyboard, steps

    if scene_slug == "bar_chart":
        labels = params.get("labels", ["A", "B", "C"])
        values = params.get("values", [3, 5, 4])
        title = params.get("title", "Bar Chart")
        storyboard = _storyboard(title, [
            _scene("title_card", {"title": title, "subtitle": "Comparing values"}),
            _scene("bar_chart", {"labels": labels, "values": values, "title": title}),
            _scene("callout", {"text": "The tallest bar represents the maximum value.", "kind": "takeaway"}),
        ])
        steps = [
            f"1. Categories: {labels}.",
            f"2. Values: {values}.",
            "3. Bar height is proportional to value.",
        ]
        return title, storyboard, steps

    if scene_slug == "function_plot":
        expression = params.get("expression", "sin(x)")
        title = params.get("title", "Function Plot")
        storyboard = _storyboard(title, [
            _scene("title_card", {"title": title, "subtitle": f"y = {expression}"}),
            _scene("function_plot", {"expression": expression, "title": title,
                                     "x_label": "x", "y_label": "y"}),
            _scene("callout", {"text": f"y = {expression} visualized on Cartesian axes.", "kind": "takeaway"}),
        ])
        steps = [
            f"1. Function: y = {expression}.",
            "2. Sample x across the domain.",
            "3. Plot y values as a continuous curve.",
        ]
        return title, storyboard, steps

    if scene_slug == "circuit":
        elements = params.get("elements", ["battery:12 V", "resistor:R", "lamp:L"])
        title = params.get("title", "Series Circuit")
        storyboard = _storyboard(title, [
            _scene("title_card", {"title": title, "subtitle": "Current flow"}),
            _scene("circuit", {"elements": elements, "title": title}),
            _scene("callout", {"text": "Current is the same everywhere in a series circuit.", "kind": "takeaway"}),
        ])
        steps = [
            f"1. Elements: {', '.join(elements)}.",
            "2. Current flows around the closed loop.",
            "3. Series current is identical through each element.",
        ]
        return title, storyboard, steps

    if scene_slug == "synchronous_motor":
        poles = params.get("poles", 2)
        frequency_hz = params.get("frequency_hz", 50)
        ns = 120 * frequency_hz / poles
        title = f"Synchronous Motor: Ns = {ns:g} rpm"
        storyboard = _storyboard(title, [
            _scene("title_card", {"title": "Synchronous Motor", "subtitle": f"Ns = {ns:g} rpm"}),
            _scene("synchronous_motor", {"poles": poles, "frequency_hz": frequency_hz}),
            _scene("callout", {"text": "The motor runs at exactly synchronous speed, no slip.", "kind": "takeaway"}),
        ])
        steps = [
            f"1. Poles: {poles}, supply: {frequency_hz} Hz.",
            f"2. Synchronous speed Ns = 120 × {frequency_hz} / {poles} = {ns:g} rpm.",
            "3. Rotor locks to the rotating field (zero slip).",
        ]
        return title, storyboard, steps

    if scene_slug == "pid_response":
        plant = params.get("plant", "second_order")
        kp = params.get("kp", 1.0)
        ki = params.get("ki", 0.1)
        kd = params.get("kd", 0.01)
        title = f"PID Control: {plant}"
        storyboard = _storyboard(title, [
            _scene("title_card", {"title": "PID Control", "subtitle": f"Plant: {plant}"}),
            _scene("pid_response", {"plant": plant, "kp": kp, "ki": ki, "kd": kd}),
            _scene("callout", {"text": "Derivative action damps overshoot; integral closes steady-state error.", "kind": "takeaway"}),
        ])
        steps = [
            f"1. Plant: {plant}.",
            f"2. Gains: Kp={kp}, Ki={ki}, Kd={kd}.",
            "3. Integral removes offset; derivative reduces overshoot.",
        ]
        return title, storyboard, steps

    if scene_slug == "cpu_pipeline":
        program = params.get("program", ["ADD", "LOAD", "STORE", "JUMP"])
        forwarding = params.get("forwarding", True)
        branch_policy = params.get("branch_policy", "predict not taken")
        title = "CPU Pipeline"
        storyboard = _storyboard(title, [
            _scene("title_card", {"title": "CPU Pipeline", "subtitle": "5 stages: IF ID EX MEM WB"}),
            _scene("cpu_pipeline", {"program": program, "forwarding": forwarding,
                                    "branch_policy": branch_policy}),
            _scene("callout", {"text": "Forwarding reduces data hazards; stalls handle structural conflicts.", "kind": "takeaway"}),
        ])
        steps = [
            f"1. Program: {', '.join(program)}.",
            "2. Five stages: Fetch, Decode, Execute, Memory, Writeback.",
            "3. Forwarding bypasses results to avoid stalls.",
        ]
        return title, storyboard, steps

    # Fallback: generic bullet_points explainer
    topic = params.get("topic", scene_slug)
    title = topic.replace("_", " ").title()
    storyboard = _storyboard(title, [
        _scene("title_card", {"title": title, "subtitle": "Overview"}),
        _scene("bullet_points", {"heading": f"Key ideas: {topic}",
                                 "points": ["Concept definition", "How it works", "Why it matters"]}),
        _scene("callout", {"text": f"{topic} explained.", "kind": "takeaway"}),
    ])
    steps = [
        f"1. Define {topic}.",
        "2. Explain the mechanism.",
        "3. Summarize the takeaway.",
    ]
    return title, storyboard, steps


def _format_poly(a: float, b: float, c: float, d: float) -> str:
    terms: list[str] = []
    for coef, sym in ((a, "x³"), (b, "x²"), (c, "x"), (d, "")):
        if abs(coef) < 1e-6:
            continue
        sign = "-" if coef < 0 else "+"
        mag = abs(coef)
        coef_str = "" if (sym and abs(mag - 1.0) < 1e-6) else f"{mag:g}"
        term = f"{coef_str}{sym}"
        if not terms:
            terms.append(f"-{term}" if sign == "-" else term)
        else:
            terms.append(f" {sign} {term}")
    return "".join(terms) if terms else "0"


def _parse_function_2d(prompt: str) -> tuple[dict, dict, list[str]]:
    norm = prompt.replace("²", "^2").replace("³", "^3").replace("−", "-")
    x0 = 3.0
    m_x0 = re.search(r"(?:at\s+x|x0?)\s*=\s*(-?\d+(?:\.\d+)?)", norm, re.I)
    if m_x0:
        x0 = float(m_x0.group(1))

    a, b, c, d = 0.0, 1.0, -4.0, 3.0
    m_expr = re.search(
        r"(?:f\(x\)|y)\s*=\s*([+-]?\s*[\dxX\^\*\s\+\-\.]+?)(?=\s+(?:and|at|where|for|when|find|plot|calculate)\b|[.,;=]|$)",
        norm,
        re.I,
    )
    if m_expr:
        expr = m_expr.group(1)
        expr = re.sub(r"\s+", "", expr)
        # Split into signed terms
        raw_terms = re.findall(r"[+-]?[^+-]+", expr)
        if raw_terms:
            pa = pb = pc = pd = 0.0
            matched_any = False
            for t in raw_terms:
                if "x^3" in t:
                    coef = t.replace("x^3", "").replace("*", "")
                    pa += float(f"{coef}1" if coef in ("", "+", "-") else coef)
                    matched_any = True
                elif "x^2" in t:
                    coef = t.replace("x^2", "").replace("*", "")
                    pb += float(f"{coef}1" if coef in ("", "+", "-") else coef)
                    matched_any = True
                elif "x" in t:
                    coef = t.replace("x", "").replace("*", "")
                    pc += float(f"{coef}1" if coef in ("", "+", "-") else coef)
                    matched_any = True
                else:
                    try:
                        pd += float(t)
                        matched_any = True
                    except ValueError:
                        pass
            if matched_any:
                a, b, c, d = pa, pb, pc, pd

    y0 = ((a * x0 + b) * x0 + c) * x0 + d
    slope = (3.0 * a * x0 + 2.0 * b) * x0 + c
    intercept = y0 - slope * x0
    poly_str = _format_poly(a, b, c, d)
    deriv_str = _format_poly(0.0, 3.0 * a, 2.0 * b, c)
    tan_sign = "+" if intercept >= 0 else "-"
    tan_str = f"y = {slope:g}x {tan_sign} {abs(intercept):g}" if abs(intercept) > 1e-6 else f"y = {slope:g}x"

    steps = [
        f"Function: f(x) = {poly_str}",
        f"Derivative: f'(x) = {deriv_str}",
        f"Evaluate at x₀ = {x0:g}: f({x0:g}) = {y0:g}, slope m = f'({x0:g}) = {slope:g}",
        f"Tangent line: {tan_str}",
    ]
    explanation = ExplanationSpec(
        overview=(
            f"The derivative f'(x) = {deriv_str} gives the instantaneous rate of change of "
            f"f(x) = {poly_str}. At x₀ = {x0:g}, the curve passes through ({x0:g}, {y0:g}) with "
            f"tangent slope {slope:g}."
        ),
        key_formulas=[
            f"f(x) = {poly_str}",
            f"f'(x) = {deriv_str}",
            f"y - f(x₀) = f'(x₀)(x - x₀)  →  {tan_str}",
        ],
        steps=steps,
        scene_notes=[
            f"Scene 1 (Title): Introduces f(x) = {poly_str} and evaluation point x₀ = {x0:g}.",
            f"Scene 2 (Function Plot): Plots y = {poly_str} on Cartesian axes.",
            f"Scene 3 (Takeaway): Summarizes slope m = {slope:g} and tangent {tan_str}.",
        ],
        takeaway=f"At x = {x0:g}, the tangent line {tan_str} touches f(x) with instantaneous slope {slope:g}.",
    )

    expr_py = _format_poly(a, b, c, d).replace("x³", "x^3").replace("x²", "x^2")
    # Ensure explicit multiplication like 4*x for manimate function_plot parser
    expr_py = re.sub(r"(\d)(x)", r"\1*\2", expr_py)
    xs_span = max(6.0, abs(x0) + 3.0)
    ys_sample = [((a * xx + b) * xx + c) * xx + d for xx in (-xs_span, 0.0, x0, xs_span)]
    y_lo = max(-30.0, min(ys_sample) - 2.0)
    y_hi = min(30.0, max(ys_sample) + 2.0)

    params = {"scene": "function_plot", "a": a, "b": b, "c": c, "d": d, "x0": x0}
    storyboard = {
        "title": f"Derivative of f(x) = {poly_str}",
        "explanation": explanation.model_dump(),
        "scenes": [
            {
                "scene_id": "scene_01",
                "component": "title_card",
                "narration_note": f"Introduces f(x) = {poly_str} at x = {x0:g}.",
                "params": {"title": f"f(x) = {poly_str}", "subtitle": f"Derivative & tangent at x = {x0:g}"},
            },
            {
                "scene_id": "scene_02",
                "component": "function_plot",
                "narration_note": f"Plots f(x) = {poly_str} across [-{xs_span:g}, {xs_span:g}].",
                "params": {
                    "expression": expr_py,
                    "title": f"f(x) = {poly_str}",
                    "x_min": -xs_span,
                    "x_max": xs_span,
                    "y_min": y_lo,
                    "y_max": y_hi,
                    "x_label": "x",
                    "y_label": "y",
                },
            },
            {
                "scene_id": "scene_03",
                "component": "callout",
                "narration_note": f"Tangent line {tan_str} with slope {slope:g}.",
                "params": {"text": f"At x = {x0:g}: slope = {slope:g}, tangent {tan_str}", "kind": "takeaway"},
            },
        ],
    }
    return params, storyboard, steps


def _parse_bst_insert(prompt: str) -> tuple[dict, dict, list[str]]:
    raw_nums = [int(n) for n in re.findall(r"-?\d+", prompt)]
    seen: set[int] = set()
    values: list[int] = []
    for n in raw_nums:
        if n not in seen:
            seen.add(n)
            values.append(n)
        if len(values) == 10:
            break
    if len(values) < 3:
        values = [50, 30, 70, 20, 40, 60, 80]

    # Simulate exact BST insertion
    tree: dict = {}
    steps: list[str] = []
    total_cmp = 0

    def insert_val(val: int) -> tuple[str, int]:
        nonlocal total_cmp
        if not tree:
            tree["val"] = val
            tree["left"] = None
            tree["right"] = None
            return f"Insert {val} as root", 1
        cur = tree
        path_desc: list[str] = []
        depth = 1
        while True:
            total_cmp += 1
            depth += 1
            if val < cur["val"]:
                path_desc.append(f"{val} < {cur['val']} (left)")
                if cur["left"] is None:
                    cur["left"] = {"val": val, "left": None, "right": None}
                    break
                cur = cur["left"]
            else:
                path_desc.append(f"{val} > {cur['val']} (right)")
                if cur["right"] is None:
                    cur["right"] = {"val": val, "left": None, "right": None}
                    break
                cur = cur["right"]
        return f"Insert {val}: " + " → ".join(path_desc), depth

    max_height = 0
    for v in values:
        desc, depth = insert_val(v)
        max_height = max(max_height, depth)
        steps.append(desc)

    inorder: list[int] = []
    def traverse(node: dict | None) -> None:
        if not node:
            return
        traverse(node["left"])
        inorder.append(node["val"])
        traverse(node["right"])
    traverse(tree)
    steps.append(f"In-order traversal (sorted, {total_cmp} comparisons, height {max_height}): {', '.join(map(str, inorder))}")

    explanation = ExplanationSpec(
        overview=(
            f"Inserting {len(values)} values into a Binary Search Tree places smaller keys to the left "
            f"and larger keys to the right. An in-order traversal visits all nodes in ascending order."
        ),
        key_formulas=[
            "if val < node.val → go left; else → go right",
            f"Comparisons = {total_cmp}, Tree height = {max_height}",
            f"In-order: [{', '.join(map(str, inorder))}]",
        ],
        steps=steps,
        scene_notes=[
            f"Scene 1 (Title): Introduces BST insertion for {values}.",
            f"Scene 2 (BST): Animates inserting {values} and walking in-order.",
            f"Scene 3 (Takeaway): Highlights sorted output and O(log n) average lookup.",
        ],
        takeaway=f"In-order traversal of the constructed BST yields the sorted sequence {', '.join(map(str, inorder))}.",
    )

    params = {"scene": "binary_search_tree", "values": values}
    storyboard = {
        "title": "Binary Search Tree Insertion",
        "explanation": explanation.model_dump(),
        "scenes": [
            {
                "scene_id": "scene_01",
                "component": "title_card",
                "narration_note": f"Introduces BST insertion for {values}.",
                "params": {"title": "Binary Search Tree", "subtitle": f"Insert: {values}"},
            },
            {
                "scene_id": "scene_02",
                "component": "binary_search_tree",
                "narration_note": f"Animates BST node insertion and in-order traversal.",
                "params": {"values": values[:8], "traversal": "inorder"},
            },
            {
                "scene_id": "scene_03",
                "component": "callout",
                "narration_note": f"Sorted in-order traversal: {inorder}.",
                "params": {"text": f"In-order sorted: {', '.join(map(str, inorder))}", "kind": "takeaway"},
            },
        ],
    }
    return params, storyboard, steps


def _parse_nn_forward(prompt: str) -> tuple[dict, dict, list[str]]:
    p = prompt.lower()
    arch = [2, 3, 1]
    m_arch = re.search(r"\b(\d+(?:-\d+){1,3})\b", p)
    if m_arch:
        parsed_arch = [max(1, min(4, int(x))) for x in m_arch.group(1).split("-")]
        if len(parsed_arch) >= 2:
            arch = parsed_arch

    inputs = [0.8, 0.4]
    m_in = re.search(r"\[([^\]]+)\]", p)
    if m_in:
        nums = [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?", m_in.group(1))]
        if nums:
            inputs = nums
    while len(inputs) < arch[0]:
        inputs.append(0.5)
    inputs = inputs[:arch[0]]

    activation = "sigmoid" if "sigmoid" in p else "relu"

    # Deterministic forward pass matching render_2d.py
    def weight(layer_idx: int, i: int, j: int) -> float:
        raw = ((layer_idx + 1) * 7 + (i + 1) * 5 - (j + 1) * 3) % 11
        val = (raw - 4) * 0.18
        return 0.45 if abs(val) < 0.1 else round(val, 2)

    def bias(layer_idx: int, j: int) -> float:
        return round(0.15 * ((j % 2) * 2 - 1) + 0.1, 2)

    def act_fn(z: float) -> float:
        if activation == "sigmoid":
            return 1.0 / (1.0 + math.exp(-max(-20.0, min(20.0, z))))
        return max(0.0, z)

    layers: list[list[float]] = [list(inputs)]
    z_layers: list[list[float]] = []
    for l_idx in range(len(arch) - 1):
        prev = layers[-1]
        zs: list[float] = []
        acts: list[float] = []
        for j in range(arch[l_idx + 1]):
            z = sum(prev[i] * weight(l_idx, i, j) for i in range(arch[l_idx])) + bias(l_idx, j)
            zs.append(round(z, 4))
            acts.append(round(act_fn(z), 4))
        z_layers.append(zs)
        layers.append(acts)

    arch_str = "-".join(str(x) for x in arch)
    act_label = "Sigmoid" if activation == "sigmoid" else "ReLU"
    steps = [
        f"Input vector x = [{', '.join(f'{v:.2f}' for v in inputs)}] (architecture {arch_str}, {act_label})",
        f"Hidden pre-activations z¹ = W¹x + b¹ = [{', '.join(f'{v:.3f}' for v in z_layers[0])}]",
        f"Hidden activations a¹ = {act_label}(z¹) = [{', '.join(f'{v:.3f}' for v in layers[1])}]",
        f"Output prediction y = [{', '.join(f'{v:.4f}' for v in layers[-1])}]",
    ]

    explanation = ExplanationSpec(
        overview=(
            f"A {arch_str} neural network transforms input vector x = [{', '.join(f'{v:.2f}' for v in inputs)}] "
            f"layer-by-layer using weighted sums and {act_label} activations to produce prediction "
            f"[{', '.join(f'{v:.4f}' for v in layers[-1])}]."
        ),
        key_formulas=[
            "z⁽ˡ⁾ = W⁽ˡ⁾ a⁽ˡ⁻¹⁾ + b⁽ˡ⁾",
            "ReLU(z) = max(0, z)" if activation == "relu" else "σ(z) = 1 / (1 + e⁻ᶻ)",
            f"y = [{', '.join(f'{v:.4f}' for v in layers[-1])}]",
        ],
        steps=steps,
        scene_notes=[
            f"Scene 1 (Title): Introduces the {arch_str} network with {act_label}.",
            f"Scene 2 (Neural Network): Animates the forward pass across {arch_str} layers.",
            f"Scene 3 (Takeaway): Summarizes output prediction [{', '.join(f'{v:.4f}' for v in layers[-1])}].",
        ],
        takeaway=f"Forward propagation through {arch_str} with {act_label} outputs [{', '.join(f'{v:.4f}' for v in layers[-1])}].",
    )

    params = {
        "scene": "neural_network",
        "arch": arch,
        "inputs": inputs,
        "activation": activation,
    }
    storyboard = {
        "title": f"Neural Network Forward Pass ({arch_str})",
        "explanation": explanation.model_dump(),
        "scenes": [
            {
                "scene_id": "scene_01",
                "component": "title_card",
                "narration_note": f"Introduces {arch_str} architecture and {act_label} activation.",
                "params": {"title": "Neural Network Forward Pass", "subtitle": f"Layers {arch_str} · {act_label}"},
            },
            {
                "scene_id": "scene_02",
                "component": "neural_network",
                "narration_note": f"Animates forward signal propagation across {arch_str}.",
                "params": {"layers": arch, "forward_pass": True},
            },
            {
                "scene_id": "scene_03",
                "component": "callout",
                "narration_note": f"Final output prediction y = [{', '.join(f'{v:.4f}' for v in layers[-1])}].",
                "params": {"text": f"Output y = [{', '.join(f'{v:.4f}' for v in layers[-1])}]", "kind": "takeaway"},
            },
        ],
    }
    return params, storyboard, steps


def _classify_2d(prompt_lower: str) -> str | None:
    """Return a 2D scene slug if the prompt matches a known 2D topic, else None."""
    kw_map = {
        "binary search tree": "bst_insert",
        "bst": "bst_insert",
        "insert": "bst_insert",
        "tree": "bst_insert",
        "node": "bst_insert",
        "neural": "nn_forward",
        "nn": "nn_forward",
        "forward": "nn_forward",
        "relu": "nn_forward",
        "sigmoid": "nn_forward",
        "perceptron": "nn_forward",
        "layer": "nn_forward",
        "network": "nn_forward",
        "ml": "nn_forward",
        "derivative": "function_2d",
        "tangent": "function_2d",
        "slope": "function_2d",
        "function": "function_2d",
        "f(x)": "function_2d",
        "x^2": "function_2d",
        "x^3": "function_2d",
        "x²": "function_2d",
        "x³": "function_2d",
        "quadratic": "function_2d",
        "plot": "function_2d",
        "bar chart": "bar_chart",
        "circuit": "circuit",
        "motor": "synchronous_motor",
        "synchronous": "synchronous_motor",
        "pid": "pid_response",
        "cpu": "cpu_pipeline",
        "pipeline": "cpu_pipeline",
        "transformer": "nn_forward",
        "attention": "nn_forward",
        "kv cache": "nn_forward",
        "sort": "bst_insert",
        "stack": "bst_insert",
        "queue": "bst_insert",
        "graph traversal": "bst_insert",
        "phasor": "circuit",
        "power triangle": "circuit",
        "waveform": "circuit",
        "graph": "bar_chart",
    }
    for kw in _TWO_D_KEYWORDS:
        if kw in prompt_lower:
            return kw_map.get(kw)
    return None


def compute_projectile_solution(
    v0: float,
    angle: float,
    h: float,
    g: float,
) -> tuple[list[str], ExplanationSpec]:
    """Compute exact deterministic projectile steps and explanation from numeric params."""
    rad = math.radians(angle)
    vx = v0 * math.cos(rad)
    vy = v0 * math.sin(rad)
    t_flight = (vy + math.sqrt(vy * vy + 2 * g * h)) / g
    range_x = vx * t_flight
    max_h = h + (vy * vy) / (2 * g)

    steps = [
        f"Resolve initial velocity: vx = {v0:.2f} cos({angle}°) = {vx:.2f} m/s, vy = {v0:.2f} sin({angle}°) = {vy:.2f} m/s",
        f"Time of flight: t = (vy + sqrt(vy^2 + 2gh)) / g = {t_flight:.2f} s",
        f"Horizontal range: x = vx * t = {range_x:.2f} m",
        f"Max height: h_max = h + vy^2 / (2g) = {max_h:.2f} m",
    ]

    explanation = ExplanationSpec(
        overview=(
            f"A projectile launched at {v0:g} m/s and {angle:g}° from height {h:g} m under "
            f"g = {g:g} m/s² follows a parabolic trajectory, reaching {max_h:.2f} m peak height "
            f"and landing {range_x:.2f} m away after {t_flight:.2f} s."
        ),
        key_formulas=[
            "vx = v₀ cos(θ),  vy = v₀ sin(θ)",
            "t = (vy + √(vy² + 2gh)) / g",
            "R = vx · t,  H_max = h + vy² / (2g)",
        ],
        steps=steps,
        scene_notes=[],
        takeaway=f"Flight time is {t_flight:.2f} s, horizontal range is {range_x:.2f} m, and max height is {max_h:.2f} m.",
    )
    return steps, explanation


def offline_mock_3d(prompt: str) -> RouterOutput:
    """Deterministic 3D physics regex/keyword extractor (never routes to 2D)."""
    clean_prompt = re.sub(r"^Category:\s*[^.]+\.\s*", "", (prompt or "").strip(), flags=re.I)
    p = clean_prompt.lower()

    params = dict(DEFAULT_PARAMS)
    m = re.search(r"(\d+(?:\.\d+)?)\s*m/?s\b(?!\s*(?:\^2|²|2))", p)
    if m:
        params["v0"] = float(m.group(1))
    m = re.search(r"(\d+(?:\.\d+)?)\s*(?:deg|degrees?|°)", p)
    if m:
        params["angle_deg"] = float(m.group(1))

    if "from the ground" in p or "ground level" in p:
        params["height"] = 0.0
    else:
        m = re.search(
            r"(?:from\s+(?:a|an|the)\s+)?(\d+(?:\.\d+)?)\s*m\b(?:\s*(?:high|tall))?\s*(?:cliff|tower|ledge|building|platform|roof|bridge|balcony)",
            p,
        ) or re.search(
            r"(?:initial\s+height|launch\s+height|starting\s+height|elevation|h0|y0)\s*(?:of|=|:)?\s*(\d+(?:\.\d+)?)\s*m?\b",
            p,
        ) or re.search(
            r"(?<!max\s)(?<!maximum\s)(?<!apex\s)(\d+(?:\.\d+)?)\s*m\b(?!/?\s*s)",
            p,
        )
        if m:
            params["height"] = float(m.group(1))

    m = re.search(r"\b(?:gravity|g)\s*(?:of|=|:|is)?\s*(\d+(?:\.\d+)?)", p)
    if not m:
        m = re.search(r"(\d+(?:\.\d+)?)\s*m\s*/\s*s\s*(?:\^2|²|2)", p)
    if m:
        params["gravity"] = float(m.group(1))
    elif re.search(r"\bmoon\b", p):
        params["gravity"] = 1.62
    elif re.search(r"\bmars\b", p):
        params["gravity"] = 3.71
    elif re.search(r"\bjupiter\b", p):
        params["gravity"] = 24.79

    steps, explanation = compute_projectile_solution(
        params["v0"],
        params["angle_deg"],
        params["height"],
        params["gravity"],
    )

    return RouterOutput(
        engine="3d_contyer",
        scene="projectile_motion",
        params=params,
        steps=steps,
        explanation=explanation,
    )


def offline_mock_2d(prompt: str) -> RouterOutput:
    """Deterministic 2D math/CS/ML regex/keyword extractor (never routes to 3D)."""
    clean_prompt = re.sub(r"^Category:\s*[^.]+\.\s*", "", (prompt or "").strip(), flags=re.I)
    p = clean_prompt.lower()
    scene_slug = _classify_2d(p) or "function_2d"

    if scene_slug == "bst_insert":
        params, storyboard, steps = _parse_bst_insert(clean_prompt)
        exp = ExplanationSpec(**storyboard["explanation"])
        return RouterOutput(
            engine="2d_math",
            scene="bst_insert",
            params=params,
            steps=steps,
            explanation=exp,
            storyboard=storyboard,
        )

    if scene_slug == "nn_forward":
        params, storyboard, steps = _parse_nn_forward(clean_prompt)
        exp = ExplanationSpec(**storyboard["explanation"])
        return RouterOutput(
            engine="2d_math",
            scene="nn_forward",
            params=params,
            steps=steps,
            explanation=exp,
            storyboard=storyboard,
        )

    if scene_slug == "function_2d":
        params, storyboard, steps = _parse_function_2d(clean_prompt)
        exp = ExplanationSpec(**storyboard["explanation"])
        return RouterOutput(
            engine="2d_math",
            scene="function_2d",
            params=params,
            steps=steps,
            explanation=exp,
            storyboard=storyboard,
        )

    params: dict = {}
    m = re.search(r"(\d+(?:\.\d+)?)\s*pole", p)
    if m:
        params["poles"] = int(float(m.group(1)))
    m = re.search(r"(\d+(?:\.\d+)?)\s*hz", p)
    if m:
        params["frequency_hz"] = float(m.group(1))
    title, storyboard, steps = _2d_menu(scene_slug, params)
    clean_steps = [re.sub(r"^\s*\d+\.\s*", "", s) for s in steps]
    exp = ExplanationSpec(
        overview=f"Visualizes {title} using multi-scene 2D Manimator components.",
        key_formulas=[],
        steps=clean_steps,
        scene_notes=[f"Scene {i+1}: {sc.get('component')}" for i, sc in enumerate(storyboard.get("scenes", []))],
        takeaway=clean_steps[-1] if clean_steps else title,
    )
    return RouterOutput(
        engine="2d_math",
        scene=scene_slug,
        params={"storyboard": storyboard, "seconds": 4.5, "quality": "low", "workers": 2, **params},
        steps=clean_steps,
        explanation=exp,
        storyboard=storyboard,
    )


def offline_mock(prompt: str) -> RouterOutput:
    """Deterministic regex/keyword extractor (legacy combined fallback)."""
    clean_prompt = re.sub(r"^Category:\s*[^.]+\.\s*", "", (prompt or "").strip(), flags=re.I)
    p = clean_prompt.lower()
    is_physics = any(kw in p for kw in _PHYSICS_KEYWORDS)
    scene_slug = _classify_2d(p)
    if scene_slug and not is_physics:
        return offline_mock_2d(clean_prompt)
    return offline_mock_3d(clean_prompt)


async def route(
    prompt: str,
    image_path: str | None = None,
    engine_mode: str = "3d",
) -> RouterOutput:
    from app.llm_engines import llm_2d, llm_3d

    if engine_mode == "2d":
        return await llm_2d.route(prompt, image_path)
    return await llm_3d.route(prompt, image_path)