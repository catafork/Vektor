import ast
import math
import operator
from pathlib import Path
from typing import Any

import numpy as np
from manim import Axes, BLUE, Create, FadeIn, FadeOut, Scene, Text, VGroup, config


_FUNCTIONS = {
    name: getattr(np, name)
    for name in ("sin", "cos", "tan", "arcsin", "arccos", "arctan", "sqrt", "exp", "log")
}
_FUNCTIONS["abs"] = np.abs
_CONSTANTS = {"pi": math.pi, "e": math.e}
_BINARY_OPERATORS = {
    ast.Add: operator.add,
    ast.Sub: operator.sub,
    ast.Mult: operator.mul,
    ast.Div: operator.truediv,
    ast.Pow: operator.pow,
    ast.Mod: operator.mod,
}
_UNARY_OPERATORS = {ast.UAdd: operator.pos, ast.USub: operator.neg}


def _validate_expression(node: ast.AST) -> None:
    if isinstance(node, ast.Expression):
        _validate_expression(node.body)
    elif isinstance(node, ast.Constant):
        if not isinstance(node.value, (int, float)):
            raise ValueError("Function expression constants must be numbers")
    elif isinstance(node, ast.Name):
        if node.id not in {"x", *_FUNCTIONS, *_CONSTANTS}:
            raise ValueError(f"Unsupported name in function expression: {node.id}")
    elif isinstance(node, ast.BinOp):
        if type(node.op) not in _BINARY_OPERATORS:
            raise ValueError("Unsupported operator in function expression")
        _validate_expression(node.left)
        _validate_expression(node.right)
        if isinstance(node.op, ast.Pow) and isinstance(node.right, ast.Constant):
            if abs(float(node.right.value)) > 8:
                raise ValueError("Constant exponents must be between -8 and 8")
    elif isinstance(node, ast.UnaryOp):
        if type(node.op) not in _UNARY_OPERATORS:
            raise ValueError("Unsupported unary operator in function expression")
        _validate_expression(node.operand)
    elif isinstance(node, ast.Call):
        if not isinstance(node.func, ast.Name) or node.func.id not in _FUNCTIONS:
            raise ValueError("Unsupported function in function expression")
        if node.keywords:
            raise ValueError("Keyword arguments are not supported in function expressions")
        for arg in node.args:
            _validate_expression(arg)
    else:
        raise ValueError("Unsupported syntax in function expression")


def _compile_expression(expression: str):
    normalized = expression.replace("^", "**")
    tree = ast.parse(normalized, mode="eval")
    _validate_expression(tree)
    code = compile(tree, "<function-plot>", "eval")
    scope = {"__builtins__": {}, **_FUNCTIONS, **_CONSTANTS}

    def evaluate(x):
        with np.errstate(all="ignore"):
            result = eval(code, scope, {"x": x})
        return np.nan_to_num(result, nan=0.0, posinf=1e6, neginf=-1e6)

    return evaluate


def render_function_plot(
    params: dict[str, Any], seconds: float, quality: str, out: Path
) -> Path:
    expression = str(params.get("expression", "sin(x)"))
    function = _compile_expression(expression)
    title = str(params.get("title", "Function Plot"))
    x_min = float(params.get("x_min", -2 * math.pi))
    x_max = float(params.get("x_max", 2 * math.pi))
    if not math.isfinite(x_min) or not math.isfinite(x_max) or x_min >= x_max:
        raise ValueError("Function plot x range must have finite increasing limits")

    sample_x = np.linspace(x_min, x_max, 300)
    sample_y = np.asarray(function(sample_x), dtype=float)
    visible_y = sample_y[np.isfinite(sample_y) & (np.abs(sample_y) < 1e6)]
    if visible_y.size:
        y_min = float(params.get("y_min", min(-1.0, float(visible_y.min()) * 1.15)))
        y_max = float(params.get("y_max", max(1.0, float(visible_y.max()) * 1.15)))
    else:
        y_min, y_max = -1.0, 1.0
    if not math.isfinite(y_min) or not math.isfinite(y_max) or y_min >= y_max:
        raise ValueError("Function plot y range must have finite increasing limits")

    config.pixel_width = 854 if quality == "low" else 1280
    config.pixel_height = 480 if quality == "low" else 720
    config.frame_rate = 24
    config.output_file = "function_plot.mp4"
    config.media_dir = str(out)
    config.disable_caching = True
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)

    class FunctionPlotScene(Scene):
        def construct(self):
            heading = Text(title, font_size=32).to_edge([0, 1, 0])
            axes = Axes(
                x_range=[x_min, x_max, (x_max - x_min) / 8],
                y_range=[y_min, y_max, (y_max - y_min) / 4],
                x_length=10,
                y_length=4.5,
                tips=False,
            )
            x_positions = np.linspace(x_min, x_max, 5)
            if (
                math.isclose(x_min, -2 * math.pi, abs_tol=0.01)
                and math.isclose(x_max, 2 * math.pi, abs_tol=0.01)
            ):
                x_text = [r"$-2\pi$", r"$-\pi$", "0", r"$\pi$", r"$2\pi$"]
            else:
                x_text = [f"{value:.1f}".rstrip("0").rstrip(".") for value in x_positions]
            x_numbers = dict(zip(x_positions, x_text, strict=True))
            y_positions = np.linspace(y_min, y_max, 5)
            y_numbers = {
                value: f"{value:.1f}".rstrip("0").rstrip(".")
                for value in y_positions
            }
            axes.add_coordinates(x_numbers, y_numbers, font_size=16)
            axes.center().shift([0, -0.2, 0])
            curve = axes.plot(function, x_range=[x_min, x_max], color=BLUE, use_smoothing=True)
            x_label = Text(str(params.get("x_label", "x")), font_size=18).next_to(
                axes.x_axis, [1, 0, 0], buff=0.12
            )
            y_label = Text(str(params.get("y_label", "y")), font_size=18).next_to(
                axes.y_axis, [0, 1, 0], buff=0.12
            )
            equation = Text(
                f"y = {expression}",
                font_size=24,
                color=BLUE,
            ).to_corner([1, 1, 0])
            self.play(FadeIn(heading), Create(axes), FadeIn(VGroup(x_label, y_label)), run_time=0.8)
            self.play(Create(curve), FadeIn(equation), run_time=max(1.0, seconds * 0.6))
            self.wait(max(0.5, seconds - 1.5))
            self.play(FadeOut(VGroup(heading, axes, curve, equation, x_label, y_label)))

    scene = FunctionPlotScene()
    scene.render()
    candidates = list(out.rglob("function_plot.mp4"))
    if not candidates:
        raise RuntimeError("Function plot renderer did not produce an MP4")
    return candidates[-1]
