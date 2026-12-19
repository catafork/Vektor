import base64
import json
import logging
import math
import os
import re

import httpx
from PIL import Image, ImageOps

from app.config import settings
from app.schemas import RouterOutput

logger = logging.getLogger("catalyst.router")

# ---------------------------------------------------------------------------
# Compact system prompt (~450-600 tokens) for Ollama router.
# ---------------------------------------------------------------------------

ROUTER_SYSTEM_PROMPT = """You are an AI router for a physics/math video backend. Read the user's text prompt and/or uploaded textbook image, then return ONE JSON object only. No markdown, no prose, no code fences.

Choose engine:
- "3d_contyer": 3D spatial physics / projectile motion. scene="projectile_motion".
  params:
  - v0: initial launch speed in m/s (solve using kinematics if unknown)
  - angle_deg: launch angle above horizontal in degrees (solve using kinematics if unknown)
  - height: INITIAL launch elevation y0 above ground in meters (MUST be 0 if launched from ground or if no cliff/ledge/tower is mentioned; NEVER put maximum/apex height H here)
  - gravity: positive float in m/s^2 (default 9.81 unless problem specifies e.g. 9.8 or 10)
- "2d_math": math plots, CS, ML, circuits, control systems, conceptual explainers. Return a "storyboard" with 2-3 compact scenes.

2D component menu (exact param keys):
- title_card: {title: string, subtitle: string}
- function_plot: {expression: string, title: string, x_label: string, y_label: string}
- bar_chart: {labels: string[], values: number[], title: string, unit: string}
- circuit: {elements: string[], title: string}
- synchronous_motor: {poles: int, frequency_hz: number}
- binary_search_tree: {values: number[], traversal: string}
- neural_network: {layers: number[], forward_pass: bool}
- pid_response: {plant: string, kp: number, ki: number, kd: number}
- callout: {text: string, kind: string}

Output schema:
{
  "engine": "3d_contyer" | "2d_math",
  "scene": string (e.g. "projectile_motion", "function_plot"),
  "params": object (engine-native numeric/string params),
  "storyboard": object|null (required for 2d_math; {title: string, scenes: [{component, params}]}),
  "steps": string[] (analytical formula/concept steps)
}

Rules:
- Always include concise steps.
- For 3d_contyer, params must contain v0, angle_deg, height, gravity. Distinguish initial launch height y0 from maximum trajectory height H (ground launch => height: 0).
- For 2d_math, storyboard scenes: 2-3, each with component and params.
- Use defaults from the menu if user values are missing.
- Return valid JSON only.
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
    """Remove accidental markdown code fences from model output."""
    text = text.strip()
    text = re.sub(r"^```(?:json)?\s*\n?", "", text)
    text = re.sub(r"\n?```\s*$", "", text)
    return text.strip()


def _validate_router_output(data: dict) -> RouterOutput:
    """Validate parsed JSON against RouterOutput schema."""
    return RouterOutput(**data)


async def _ollama(prompt: str, image_path: str | None) -> RouterOutput:
    """Route via Ollama /api/chat with retry guard and fallback."""

    user_text = prompt.strip() if prompt else ""
    if image_path and not user_text:
        user_text = (
            "Read the physics or math problem in this image, solve for any "
            "missing simulation parameters, and return the JSON."
        )

    messages: list[dict] = [{"role": "system", "content": ROUTER_SYSTEM_PROMPT}]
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
            "temperature": 0.1,
            "num_ctx": settings.OLLAMA_NUM_CTX,
        },
    }

    last_error = ""

    for attempt in range(2):
        try:
            async with httpx.AsyncClient(timeout=60.0) as client:
                resp = await client.post(
                    f"{settings.OLLAMA_URL}/api/chat", json=payload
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
        r"(?:f\(x\)|y)\s*=\s*([+-]?\s*[\dxX\^\*\s\+\-\.]+?)(?=\s+(?:at|where|for|when)\b|[.,;=]|$)",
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

    params = {"scene": "function_2d", "a": a, "b": b, "c": c, "d": d, "x0": x0}
    storyboard = {
        "title": f"Derivative of f(x) = {poly_str}",
        "scene": "function_2d",
        "scenes": [_scene("function_plot", {"expression": poly_str, "title": f"f(x) = {poly_str}", "x_label": "x", "y_label": "y"})],
    }
    steps = [
        f"Function: f(x) = {poly_str}",
        f"Derivative: f'(x) = {deriv_str}",
        f"Evaluate at x₀ = {x0:g}: f({x0:g}) = {y0:g}, slope m = f'({x0:g}) = {slope:g}",
        f"Tangent line: {tan_str}",
    ]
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

    params = {"scene": "bst_insert", "values": values}
    storyboard = {
        "title": "Binary Search Tree Insertion",
        "scene": "bst_insert",
        "scenes": [_scene("binary_search_tree", {"values": values, "traversal": "inorder"})],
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

    params = {
        "scene": "nn_forward",
        "arch": arch,
        "inputs": inputs,
        "activation": activation,
    }
    storyboard = {
        "title": f"Neural Network Forward Pass ({arch_str})",
        "scene": "nn_forward",
        "scenes": [_scene("neural_network", {"layers": arch, "forward_pass": True})],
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


def offline_mock(prompt: str) -> RouterOutput:
    """Deterministic regex/keyword extractor (fallback)."""
    clean_prompt = re.sub(r"^Category:\s*[^.]+\.\s*", "", prompt.strip(), flags=re.I)
    p = clean_prompt.lower()

    is_physics = any(kw in p for kw in _PHYSICS_KEYWORDS)
    scene_slug = _classify_2d(p)

    if scene_slug == "function_2d" and not is_physics:
        params, storyboard, steps = _parse_function_2d(clean_prompt)
        return RouterOutput(
            engine="2d_math",
            scene="function_2d",
            params=params,
            steps=steps,
            storyboard=storyboard,
        )

    if scene_slug == "bst_insert":
        params, storyboard, steps = _parse_bst_insert(clean_prompt)
        return RouterOutput(
            engine="2d_math",
            scene="bst_insert",
            params=params,
            steps=steps,
            storyboard=storyboard,
        )

    if scene_slug == "nn_forward":
        params, storyboard, steps = _parse_nn_forward(clean_prompt)
        return RouterOutput(
            engine="2d_math",
            scene="nn_forward",
            params=params,
            steps=steps,
            storyboard=storyboard,
        )

    if scene_slug and not is_physics:
        params: dict = {}
        m = re.search(r"(\d+(?:\.\d+)?)\s*pole", p)
        if m:
            params["poles"] = int(float(m.group(1)))
        m = re.search(r"(\d+(?:\.\d+)?)\s*hz", p)
        if m:
            params["frequency_hz"] = float(m.group(1))

        title, storyboard, steps = _2d_menu(scene_slug, params)

        return RouterOutput(
            engine="2d_math",
            scene=scene_slug,
            params={"storyboard": storyboard, "seconds": 5.0, "quality": "low", "workers": 2, **params},
            steps=steps,
            storyboard=storyboard,
        )

    # --- 3D physics (default) ---
    params = dict(DEFAULT_PARAMS)
    m = re.search(r"(\d+(?:\.\d+)?)\s*m/?s\b(?!\s*(?:\^2|²|2))", p)
    if m:
        params["v0"] = float(m.group(1))
    m = re.search(r"(\d+(?:\.\d+)?)\s*(?:deg|degrees?|°)", p)
    if m:
        params["angle_deg"] = float(m.group(1))

    # Height: default 0.0 (ground launch). Only set non-zero if an initial
    # elevation is explicitly stated and not overridden by "from the ground".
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

    # Gravity: explicit g=..., acceleration m/s^2, or planet name.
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

    v0 = params["v0"]
    angle = params["angle_deg"]
    h = params["height"]
    g = params["gravity"]

    rad = math.radians(angle)
    vx = v0 * math.cos(rad)
    vy = v0 * math.sin(rad)
    t_flight = (vy + math.sqrt(vy * vy + 2 * g * h)) / g
    range_x = vx * t_flight
    max_h = h + (vy * vy) / (2 * g)

    steps = [
        f"1. Resolve initial velocity: vx = {v0:.2f} cos({angle}°) = {vx:.2f} m/s, vy = {v0:.2f} sin({angle}°) = {vy:.2f} m/s",
        f"2. Time of flight: t = (vy + sqrt(vy^2 + 2gh)) / g = {t_flight:.2f} s",
        f"3. Horizontal range: x = vx * t = {range_x:.2f} m",
        f"4. Max height: h_max = h + vy^2 / (2g) = {max_h:.2f} m",
    ]

    return RouterOutput(
        engine="3d_contyer",
        scene="projectile_motion",
        params=params,
        steps=steps,
    )


async def route(prompt: str, image_path: str | None = None) -> RouterOutput:
    mode = settings.LLM_MODE
    if mode == "ollama":
        return await _ollama(prompt, image_path)
    return offline_mock(prompt)