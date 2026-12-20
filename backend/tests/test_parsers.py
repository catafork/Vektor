"""Unit tests for 2D deterministic math, BST, and neural network parsers."""
from __future__ import annotations

from app.router_llm import offline_mock_2d


def test_polynomial_derivative_and_tangent_parser():
    ro = offline_mock_2d("Plot f(x) = x^2 - 6x + 5 and find its derivative and tangent line at x = 4.")
    assert ro.engine == "2d_math"
    assert ro.scene == "function_2d"
    joined = "\n".join(ro.steps)
    assert "2x - 6" in joined
    assert "f(4) = -3" in joined
    assert "2x - 11" in joined


def test_bst_insert_parser_extracts_ordered_values():
    ro = offline_mock_2d("Insert 40, 20, 60, 10, 30, 50, 70 into a Binary Search Tree.")
    assert ro.scene == "bst_insert"
    assert ro.params["values"] == [40, 20, 60, 10, 30, 50, 70]
    joined = "\n".join(ro.steps)
    assert "10, 20, 30, 40, 50, 60, 70" in joined


def test_nn_forward_parser_extracts_inputs_and_architecture():
    ro = offline_mock_2d("Show a forward pass through a 2-3-1 neural network with inputs [0.5, 0.9] using ReLU.")
    assert ro.scene == "nn_forward"
    assert ro.params["inputs"] == [0.5, 0.9]
    assert ro.params["arch"] == [2, 3, 1]
    assert ro.params["activation"] == "relu"
