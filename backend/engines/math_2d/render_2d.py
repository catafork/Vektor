"""Deterministic 1280x720 @ 30fps 2D renderer using Pillow + FFmpeg.

Supports:
  - function_2d / function_plot: Curve draw + secant collapsing to tangent + HUD
  - bst_insert: Animated binary search tree insertion with comparison path + HUD
  - nn_forward: Animated neural network forward pass wave + HUD
"""
from __future__ import annotations

import math
import os
import subprocess
from pathlib import Path
from typing import Any

import imageio_ffmpeg
from PIL import Image, ImageDraw, ImageFont

WIDTH = 1280
HEIGHT = 720
FPS = 30

# High-contrast dark scientific palette matching Contyer 3D
BG = (11, 12, 15)
CARD_BG = (20, 22, 27)
BORDER = (34, 37, 46)
GRID = (24, 28, 36)
AXIS = (58, 65, 82)
ORANGE = (255, 107, 44)
CYAN = (56, 189, 248)
GREEN = (34, 197, 94)
TEXT = (244, 245, 247)
MUTED = (138, 143, 158)

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()


def _load_font(size: int, bold: bool = False) -> ImageFont.ImageFont | ImageFont.FreeTypeFont:
    candidates = [
        "C:/Windows/Fonts/consolab.ttf" if bold else "C:/Windows/Fonts/consola.ttf",
        "C:/Windows/Fonts/arialbd.ttf" if bold else "C:/Windows/Fonts/arial.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                pass
    return ImageFont.load_default()


FONT_TITLE = _load_font(16, bold=True)
FONT_HUD = _load_font(14, bold=False)
FONT_HUD_BOLD = _load_font(14, bold=True)
FONT_LABEL = _load_font(13, bold=False)
FONT_NODE = _load_font(18, bold=True)


def _creationflags() -> int:
    return subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0


class _VideoPipe:
    def __init__(self, output_path: Path) -> None:
        self.output_path = output_path
        self.output_path.parent.mkdir(parents=True, exist_ok=True)
        cmd = [
            FFMPEG, "-y",
            "-f", "rawvideo",
            "-vcodec", "rawvideo",
            "-s", f"{WIDTH}x{HEIGHT}",
            "-pix_fmt", "rgb24",
            "-r", str(FPS),
            "-i", "-",
            "-an",
            "-c:v", "libx264",
            "-pix_fmt", "yuv420p",
            "-preset", "fast",
            "-crf", "20",
            str(self.output_path),
        ]
        self.proc = subprocess.Popen(
            cmd,
            stdin=subprocess.PIPE,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            creationflags=_creationflags(),
        )

    def write(self, img: Image.Image) -> None:
        assert self.proc.stdin is not None
        self.proc.stdin.write(img.tobytes())

    def close(self) -> None:
        assert self.proc.stdin is not None
        self.proc.stdin.close()
        _, stderr = self.proc.communicate(timeout=60)
        if self.proc.returncode != 0:
            raise RuntimeError(f"FFmpeg failed: {stderr.decode(errors='replace')[-1000:]}")


def _draw_hud(draw: ImageDraw.ImageDraw, title: str, rows: list[tuple[str, str, tuple[int, int, int] | None]]) -> None:
    pad = 14
    line_h = 22
    box_w = 340
    box_h = pad * 2 + 26 + len(rows) * line_h
    x0, y0 = 20, 20
    draw.rounded_rectangle([x0, y0, x0 + box_w, y0 + box_h], radius=10, fill=CARD_BG, outline=BORDER, width=1)
    draw.text((x0 + pad, y0 + pad), title, font=FONT_TITLE, fill=ORANGE)
    cy = y0 + pad + 26
    for label, value, color in rows:
        draw.text((x0 + pad, cy), f"{label}:", font=FONT_HUD, fill=MUTED)
        draw.text((x0 + pad + 120, cy), value, font=FONT_HUD_BOLD, fill=color or TEXT)
        cy += line_h


# ---------------------------------------------------------------------------
# 1. Mathematics — 2D Function (Derivative & Tangent Line)
# ---------------------------------------------------------------------------

def _eval_poly(a: float, b: float, c: float, d: float, x: float) -> float:
    return ((a * x + b) * x + c) * x + d


def _eval_deriv(a: float, b: float, c: float, x: float) -> float:
    return (3.0 * a * x + 2.0 * b) * x + c


def _format_poly(a: float, b: float, c: float, d: float) -> str:
    terms: list[str] = []
    for coef, sym in ((a, "x^3"), (b, "x^2"), (c, "x"), (d, "")):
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


def render_function_2d(params: dict[str, Any], output_path: Path) -> None:
    a = float(params.get("a", 0.0))
    b = float(params.get("b", 1.0))
    c = float(params.get("c", -4.0))
    d = float(params.get("d", 3.0))
    x0 = float(params.get("x0", 3.0))

    x_min = min(-6.0, x0 - 4.0)
    x_max = max(6.0, x0 + 4.0)
    ys = [_eval_poly(a, b, c, d, x_min + (x_max - x_min) * i / 120) for i in range(121)]
    y_min = min(ys + [-2.0])
    y_max = max(ys + [4.0])
    y_pad = max(1.0, (y_max - y_min) * 0.12)
    y_min -= y_pad
    y_max += y_pad

    margin_l, margin_r, margin_t, margin_b = 70, 50, 40, 50
    plot_w = WIDTH - margin_l - margin_r
    plot_h = HEIGHT - margin_t - margin_b

    def to_px(x: float, y: float) -> tuple[float, float]:
        px = margin_l + (x - x_min) / (x_max - x_min) * plot_w
        py = margin_t + (y_max - y) / (y_max - y_min) * plot_h
        return px, py

    y0 = _eval_poly(a, b, c, d, x0)
    slope = _eval_deriv(a, b, c, x0)
    intercept = y0 - slope * x0
    poly_str = _format_poly(a, b, c, d)
    tan_sign = "+" if intercept >= 0 else "-"
    tan_str = f"y = {slope:.2f}x {tan_sign} {abs(intercept):.2f}"

    total_frames = 135  # 4.5s @ 30fps
    pipe = _VideoPipe(output_path)
    try:
        for frame in range(total_frames):
            img = Image.new("RGB", (WIDTH, HEIGHT), BG)
            draw = ImageDraw.Draw(img)

            # Grid
            x_step = 1.0 if (x_max - x_min) <= 16 else 2.0
            gx = math.ceil(x_min / x_step) * x_step
            while gx <= x_max:
                px, _ = to_px(gx, 0)
                draw.line([(px, margin_t), (px, HEIGHT - margin_b)], fill=GRID, width=1)
                if abs(gx) > 1e-6:
                    draw.text((px - 8, HEIGHT - margin_b + 8), f"{gx:g}", font=FONT_LABEL, fill=MUTED)
                gx += x_step

            y_span = y_max - y_min
            y_step = max(1.0, round(y_span / 8.0))
            gy = math.ceil(y_min / y_step) * y_step
            while gy <= y_max:
                _, py = to_px(0, gy)
                draw.line([(margin_l, py), (WIDTH - margin_r, py)], fill=GRID, width=1)
                if abs(gy) > 1e-6:
                    draw.text((16, py - 7), f"{gy:g}", font=FONT_LABEL, fill=MUTED)
                gy += y_step

            # Axes
            if y_min <= 0 <= y_max:
                _, ay = to_px(0, 0)
                draw.line([(margin_l, ay), (WIDTH - margin_r, ay)], fill=AXIS, width=2)
            if x_min <= 0 <= x_max:
                ax, _ = to_px(0, 0)
                draw.line([(ax, margin_t), (ax, HEIGHT - margin_b)], fill=AXIS, width=2)

            # Curve draw animation (frames 0..45)
            curve_progress = min(1.0, frame / 45.0)
            samples = 240
            max_i = max(2, int(samples * curve_progress))
            pts: list[tuple[float, float]] = []
            for i in range(max_i + 1):
                xx = x_min + (x_max - x_min) * i / samples
                yy = _eval_poly(a, b, c, d, xx)
                px, py = to_px(xx, yy)
                if margin_t - 40 <= py <= HEIGHT - margin_b + 40:
                    pts.append((px, py))
            if len(pts) >= 2:
                draw.line(pts, fill=ORANGE, width=3)

            # Secant -> Tangent animation (frames 45..105)
            if frame >= 45:
                sec_t = min(1.0, (frame - 45) / 60.0)
                # Ease-out collapse of h from 2.2 to 0
                h = 2.2 * ((1.0 - sec_t) ** 2)
                if h > 0.03:
                    x1 = x0 + h
                    y1 = _eval_poly(a, b, c, d, x1)
                    sec_m = (y1 - y0) / h
                    lx1 = x_min
                    ly1 = y0 + sec_m * (lx1 - x0)
                    lx2 = x_max
                    ly2 = y0 + sec_m * (lx2 - x0)
                    draw.line([to_px(lx1, ly1), to_px(lx2, ly2)], fill=CYAN, width=2)
                    qpx, qpy = to_px(x1, y1)
                    draw.ellipse([qpx - 5, qpy - 5, qpx + 5, qpy + 5], fill=MUTED, outline=TEXT)
                else:
                    lx1 = x_min
                    ly1 = y0 + slope * (lx1 - x0)
                    lx2 = x_max
                    ly2 = y0 + slope * (lx2 - x0)
                    draw.line([to_px(lx1, ly1), to_px(lx2, ly2)], fill=CYAN, width=3)

                    # Slope triangle
                    p0 = to_px(x0, y0)
                    p1 = to_px(x0 + 1.0, y0)
                    p2 = to_px(x0 + 1.0, y0 + slope)
                    draw.line([p0, p1, p2], fill=GREEN, width=2)

                ppx, ppy = to_px(x0, y0)
                draw.ellipse([ppx - 7, ppy - 7, ppx + 7, ppy + 7], fill=CYAN, outline=TEXT, width=2)

            _draw_hud(
                draw,
                "2D FUNCTION",
                [
                    ("F(X)", poly_str[:22], ORANGE),
                    ("X0", f"{x0:.2f}", TEXT),
                    ("F(X0)", f"{y0:.2f}", TEXT),
                    ("SLOPE M", f"{slope:.2f}", CYAN),
                    ("TANGENT", tan_str[:22], GREEN),
                ],
            )
            pipe.write(img)
    finally:
        pipe.close()


# ---------------------------------------------------------------------------
# 2. Algorithms — 2D BST Insert
# ---------------------------------------------------------------------------

class _BstNode:
    def __init__(self, val: int) -> None:
        self.val = val
        self.left: _BstNode | None = None
        self.right: _BstNode | None = None
        self.x: float = 0.0
        self.y: float = 0.0


def _build_bst_events(values: list[int]) -> tuple[_BstNode | None, list[dict[str, Any]]]:
    root: _BstNode | None = None
    events: list[dict[str, Any]] = []
    total_cmp = 0

    for idx, val in enumerate(values):
        path: list[_BstNode] = []
        if root is None:
            root = _BstNode(val)
            events.append({"val": val, "path": [], "node": root, "parent": None, "comparisons": total_cmp, "nodes": idx + 1})
            continue
        cur = root
        parent: _BstNode | None = None
        while cur is not None:
            path.append(cur)
            total_cmp += 1
            parent = cur
            if val < cur.val:
                cur = cur.left
            else:
                cur = cur.right
        new_node = _BstNode(val)
        assert parent is not None
        if val < parent.val:
            parent.left = new_node
        else:
            parent.right = new_node
        events.append({"val": val, "path": path, "node": new_node, "parent": parent, "comparisons": total_cmp, "nodes": idx + 1})

    # Assign non-overlapping coordinates by depth
    def layout(node: _BstNode | None, depth: int, x: float, span: float) -> int:
        if node is None:
            return depth
        node.x = x
        node.y = 140.0 + depth * 110.0
        lh = layout(node.left, depth + 1, x - span, span * 0.5)
        rh = layout(node.right, depth + 1, x + span, span * 0.5)
        return max(lh, rh)

    height = layout(root, 0, WIDTH * 0.56, 230.0)
    for ev in events:
        ev["height"] = height
    return root, events


def render_bst_insert(params: dict[str, Any], output_path: Path) -> None:
    raw_vals = params.get("values", [50, 30, 70, 20, 40, 60, 80])
    values = [int(v) for v in raw_vals][:10]
    if not values:
        values = [50, 30, 70, 20, 40, 60, 80]

    _, events = _build_bst_events(values)
    frames_per_event = 20
    hold_frames = 25
    total_frames = len(events) * frames_per_event + hold_frames

    pipe = _VideoPipe(output_path)
    try:
        for frame in range(total_frames):
            img = Image.new("RGB", (WIDTH, HEIGHT), BG)
            draw = ImageDraw.Draw(img)

            ev_idx = min(len(events) - 1, frame // frames_per_event)
            local_t = (frame - ev_idx * frames_per_event) / frames_per_event
            in_hold = frame >= len(events) * frames_per_event
            cur_ev = events[ev_idx]

            # Draw settled nodes & edges up to ev_idx (excluding new node until second half)
            settled_count = len(events) if in_hold else (ev_idx + (1 if local_t >= 0.55 else 0))
            for i in range(settled_count):
                ev = events[i]
                parent = ev["parent"]
                node = ev["node"]
                if parent is not None:
                    draw.line([(parent.x, parent.y), (node.x, node.y)], fill=AXIS, width=3)

            # Highlight active comparison path
            if not in_hold:
                path: list[_BstNode] = cur_ev["path"]
                for pi in range(len(path) - 1):
                    draw.line([(path[pi].x, path[pi].y), (path[pi + 1].x, path[pi + 1].y)], fill=CYAN, width=4)
                if path and local_t >= 0.55 and cur_ev["parent"] is not None:
                    p = cur_ev["parent"]
                    n = cur_ev["node"]
                    draw.line([(p.x, p.y), (n.x, n.y)], fill=ORANGE, width=4)

            for i in range(settled_count):
                ev = events[i]
                node = ev["node"]
                is_new = (not in_hold) and (i == ev_idx)
                is_on_path = (not in_hold) and (node in cur_ev["path"])
                fill_c = ORANGE if is_new else (CYAN if is_on_path else CARD_BG)
                outline_c = TEXT if is_new else (CYAN if is_on_path else BORDER)
                r = 25 if is_new else 22
                draw.ellipse([node.x - r, node.y - r, node.x + r, node.y + r], fill=fill_c, outline=outline_c, width=2)
                txt = str(node.val)
                tw = len(txt) * 10
                draw.text((node.x - tw / 2, node.y - 9), txt, font=FONT_NODE, fill=BG if is_new else TEXT)

            _draw_hud(
                draw,
                "2D BST INSERT",
                [
                    ("INSERTING", "DONE" if in_hold else str(cur_ev["val"]), ORANGE),
                    ("NODES", f"{settled_count} / {len(events)}", TEXT),
                    ("COMPARISONS", str(cur_ev["comparisons"]), CYAN),
                    ("HEIGHT", str(cur_ev["height"]), GREEN),
                ],
            )
            pipe.write(img)
    finally:
        pipe.close()


# ---------------------------------------------------------------------------
# 3. Machine Learning — 2D NN Forward Pass
# ---------------------------------------------------------------------------

def _weight(layer_idx: int, i: int, j: int) -> float:
    # Deterministic non-zero weights in [-0.75, 0.90]
    raw = ((layer_idx + 1) * 7 + (i + 1) * 5 - (j + 1) * 3) % 11
    val = (raw - 4) * 0.18
    return 0.45 if abs(val) < 0.1 else round(val, 2)


def _bias(layer_idx: int, j: int) -> float:
    return round(0.15 * ((j % 2) * 2 - 1) + 0.1, 2)


def _activate(z: float, act: str) -> float:
    if act == "sigmoid":
        return 1.0 / (1.0 + math.exp(-max(-20.0, min(20.0, z))))
    return max(0.0, z)


def compute_nn_forward(inputs: list[float], arch: list[int], activation: str) -> dict[str, Any]:
    act = "sigmoid" if str(activation).lower() == "sigmoid" else "relu"
    layers_val: list[list[float]] = [list(inputs[:arch[0]])]
    while len(layers_val[0]) < arch[0]:
        layers_val[0].append(0.0)

    z_layers: list[list[float]] = []
    for l_idx in range(len(arch) - 1):
        prev = layers_val[-1]
        n_in, n_out = arch[l_idx], arch[l_idx + 1]
        zs: list[float] = []
        acts: list[float] = []
        for j in range(n_out):
            z = sum(prev[i] * _weight(l_idx, i, j) for i in range(n_in)) + _bias(l_idx, j)
            zs.append(round(z, 4))
            acts.append(round(_activate(z, act), 4))
        z_layers.append(zs)
        layers_val.append(acts)

    return {
        "arch": arch,
        "activation": act,
        "layers": layers_val,
        "z_layers": z_layers,
        "output": layers_val[-1],
    }


def render_nn_forward(params: dict[str, Any], output_path: Path) -> None:
    arch = [max(1, min(4, int(n))) for n in params.get("arch", [2, 3, 1])][:4]
    if len(arch) < 2:
        arch = [2, 3, 1]
    inputs = [float(v) for v in params.get("inputs", [0.8, 0.4])]
    activation = str(params.get("activation", "relu")).lower()

    nn = compute_nn_forward(inputs, arch, activation)
    layers_val: list[list[float]] = nn["layers"]
    n_layers = len(arch)

    # Node positions (right-shifted slightly to leave room for top-left HUD)
    x_start = 420.0
    x_end = WIDTH - 140.0
    xs = [x_start + (x_end - x_start) * i / max(1, n_layers - 1) for i in range(n_layers)]
    pos: list[list[tuple[float, float]]] = []
    for l_idx, count in enumerate(arch):
        y_center = HEIGHT * 0.52
        spacing = 120.0
        y0 = y_center - (count - 1) * spacing / 2.0
        pos.append([(xs[l_idx], y0 + j * spacing) for j in range(count)])

    total_frames = 135  # 4.5s @ 30fps
    pipe = _VideoPipe(output_path)
    try:
        for frame in range(total_frames):
            img = Image.new("RGB", (WIDTH, HEIGHT), BG)
            draw = ImageDraw.Draw(img)

            # Wave travels left-to-right across layers over frames 0..105
            wave_l = min(float(n_layers - 1), (frame / 105.0) * (n_layers - 1))
            if frame < 35:
                phase = "INPUT"
            elif frame < 75:
                phase = "HIDDEN"
            elif frame < 105:
                phase = "OUTPUT"
            else:
                phase = "COMPLETE"

            # Edges + signal pulses
            for l_idx in range(n_layers - 1):
                for i in range(arch[l_idx]):
                    for j in range(arch[l_idx + 1]):
                        w = _weight(l_idx, i, j)
                        p1 = pos[l_idx][i]
                        p2 = pos[l_idx + 1][j]
                        edge_c = ORANGE if w >= 0 else CYAN
                        width = max(1, min(4, int(abs(w) * 4) + 1))
                        dim_c = tuple(int(c * 0.45) for c in edge_c)
                        active_edge = wave_l >= l_idx
                        draw.line([p1, p2], fill=edge_c if active_edge else dim_c, width=width)

                        if l_idx <= wave_l < l_idx + 1:
                            t = wave_l - l_idx
                            px = p1[0] + (p2[0] - p1[0]) * t
                            py = p1[1] + (p2[1] - p1[1]) * t
                            draw.ellipse([px - 5, py - 5, px + 5, py + 5], fill=TEXT)

            # Nodes
            layer_names = ["INPUT"] + [f"HIDDEN {i}" if n_layers > 3 else "HIDDEN" for i in range(1, n_layers - 1)] + ["OUTPUT"]
            for l_idx in range(n_layers):
                draw.text((xs[l_idx] - 28, 85), layer_names[l_idx], font=FONT_HUD_BOLD, fill=MUTED)
                illuminated = wave_l >= l_idx - 0.05
                for j, (nx, ny) in enumerate(pos[l_idx]):
                    r = 28
                    fill_c = ORANGE if (l_idx == n_layers - 1 and illuminated) else (CARD_BG if not illuminated else (28, 34, 46))
                    outline_c = CYAN if illuminated else BORDER
                    draw.ellipse([nx - r, ny - r, nx + r, ny + r], fill=fill_c, outline=outline_c, width=3 if illuminated else 2)
                    val_str = f"{layers_val[l_idx][j]:.2f}" if illuminated else "—"
                    draw.text((nx - len(val_str) * 4.5, ny - 8), val_str, font=FONT_HUD_BOLD, fill=BG if (l_idx == n_layers - 1 and illuminated) else TEXT)

            out_str = ", ".join(f"{v:.2f}" for v in nn["output"])
            _draw_hud(
                draw,
                "2D NN FORWARD",
                [
                    ("ARCH", "-".join(str(x) for x in arch), TEXT),
                    ("ACT", nn["activation"].upper(), CYAN),
                    ("PHASE", phase, ORANGE),
                    ("OUTPUT", out_str[:18], GREEN),
                ],
            )
            pipe.write(img)
    finally:
        pipe.close()
