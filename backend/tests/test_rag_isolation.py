"""Unit tests for engine-scoped RAG retrieval isolation."""
from __future__ import annotations

from rag.vector_db import get_stats, search


def test_rag_3d_search_only_returns_3d_chunks():
    results = search("projectile motion launch angle gravity", top_k=5, engine="3d")
    assert len(results) > 0
    assert all(item["engine"] == "3d" for item in results)


def test_rag_2d_search_only_returns_2d_chunks():
    results = search("binary search sorted array target", top_k=5, engine="2d")
    assert len(results) > 0
    assert all(item["engine"] == "2d" for item in results)


def test_rag_empty_query_returns_empty():
    assert search("", top_k=5, engine="2d") == []
    assert search("   ", top_k=5, engine="3d") == []


def test_rag_stats_reports_both_engines():
    stats = get_stats()
    assert stats["total_chunks"] > 0
    assert stats["by_engine"]["3d"] > 0
    assert stats["by_engine"]["2d"] > 0
