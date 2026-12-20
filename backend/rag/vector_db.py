"""Lightweight local SQLite + cosine similarity vector store for Catalyst RAG."""
from __future__ import annotations

import hashlib
import json
import math
import re
import sqlite3
import time
import urllib.request
from pathlib import Path
from typing import Any

try:
    import httpx
except ImportError:
    httpx = None  # type: ignore[assignment]

try:
    from app.config import settings
    _OLLAMA_BASE = settings.ollama_base_url
    _OLLAMA_EMBED = settings.OLLAMA_EMBED_MODEL
except ImportError:
    import os
    _OLLAMA_BASE = os.environ.get("OLLAMA_BASE_URL", "http://localhost:11434").rstrip("/")
    _OLLAMA_EMBED = os.environ.get("OLLAMA_EMBED_MODEL", "nomic-embed-text")

RAG_DIR = Path(__file__).resolve().parent
DOCS_DIR = RAG_DIR / "docs"
CATALOG_PATH = RAG_DIR.parent / "catalog.txt"
DB_PATH = RAG_DIR / "vektor_rag.db"

_LOCAL_DIM = 512
_MAX_CHUNK_CHARS = 1800
_STOPWORDS = {
    "a", "an", "and", "are", "as", "at", "be", "by", "for", "from", "in",
    "into", "is", "it", "of", "on", "or", "the", "to", "use", "using", "with",
}


def _connect() -> sqlite3.Connection:
    RAG_DIR.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(DB_PATH), timeout=30.0)
    conn.execute("PRAGMA journal_mode=WAL")
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS doc_embeddings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            source_file TEXT NOT NULL,
            component TEXT NOT NULL,
            engine TEXT NOT NULL DEFAULT '2d',
            chunk_text TEXT NOT NULL,
            content_hash TEXT NOT NULL,
            embedding_json TEXT NOT NULL,
            updated_at REAL NOT NULL
        )
        """
    )
    cols = {row[1] for row in conn.execute("PRAGMA table_info(doc_embeddings)").fetchall()}
    if "engine" not in cols:
        conn.execute("ALTER TABLE doc_embeddings ADD COLUMN engine TEXT NOT NULL DEFAULT '2d'")
    conn.commit()
    return conn


def _local_embed(text: str) -> list[float]:
    """Deterministic hashed token + bigram unit vector fallback (zero network)."""
    vec = [0.0] * _LOCAL_DIM
    tokens = [t for t in re.findall(r"[a-z0-9_]+", text.lower()) if t not in _STOPWORDS]
    if not tokens:
        return vec
    for tok in tokens:
        idx = int(hashlib.md5(tok.encode("utf-8")).hexdigest(), 16) % _LOCAL_DIM
        vec[idx] += 1.0
    for i in range(len(tokens) - 1):
        bg = f"{tokens[i]}_{tokens[i + 1]}"
        idx = int(hashlib.md5(bg.encode("utf-8")).hexdigest(), 16) % _LOCAL_DIM
        vec[idx] += 0.7
    norm = math.sqrt(sum(v * v for v in vec))
    if norm > 0:
        vec = [v / norm for v in vec]
    return vec


def _ollama_embed(text: str) -> list[float] | None:
    """Request embedding from local Ollama /api/embed; return None if unreachable."""
    url = f"{_OLLAMA_BASE}/api/embed"
    payload = {"model": _OLLAMA_EMBED, "input": text}
    try:
        if httpx is not None:
            resp = httpx.post(url, json=payload, timeout=1.0)
            resp.raise_for_status()
            data = resp.json()
        else:
            req = urllib.request.Request(
                url,
                data=json.dumps(payload).encode("utf-8"),
                headers={"Content-Type": "application/json"},
                method="POST",
            )
            with urllib.request.urlopen(req, timeout=1.0) as resp:
                data = json.loads(resp.read().decode("utf-8"))
        embeddings = data.get("embeddings") or []
        if embeddings and isinstance(embeddings[0], list):
            return [float(x) for x in embeddings[0]]
    except Exception:
        return None
    return None


def _embed_text(text: str, allow_ollama: bool = True) -> tuple[list[float], str]:
    if allow_ollama:
        vec = _ollama_embed(text)
        if vec is not None:
            return vec, "ollama"
    return _local_embed(text), "local"


def _cosine(a: list[float], b: list[float]) -> float:
    if len(a) != len(b) or not a:
        return 0.0
    dot = sum(x * y for x, y in zip(a, b))
    na = math.sqrt(sum(x * x for x in a))
    nb = math.sqrt(sum(y * y for y in b))
    if na == 0.0 or nb == 0.0:
        return 0.0
    return dot / (na * nb)


def _section_component(heading: str, fallback_stem: str) -> str:
    h = heading.lstrip("# ").strip()
    lower = h.lower()
    if lower.startswith("schema:"):
        return h.split(":", 1)[1].strip().split()[0].lower()
    if "engine 1" in lower or "3d engine" in lower:
        return "engine_3d"
    if "engine 2" in lower or "2d engine" in lower:
        return "engine_2d"
    if "routing" in lower:
        return "routing"
    if "what-if" in lower or "caching" in lower:
        return "caching"
    if lower:
        return re.sub(r"[^a-z0-9_]+", "_", lower).strip("_") or fallback_stem
    return fallback_stem


def _split_oversized(section: str, max_chars: int = _MAX_CHUNK_CHARS) -> list[str]:
    if len(section) <= max_chars:
        return [section]
    paragraphs = section.split("\n\n")
    chunks: list[str] = []
    cur = ""
    for para in paragraphs:
        candidate = f"{cur}\n\n{para}".strip() if cur else para
        if len(candidate) <= max_chars:
            cur = candidate
        else:
            if cur:
                chunks.append(cur)
            cur = para
    if cur:
        chunks.append(cur)
    return chunks


def _chunk_markdown(text: str, source_file: str) -> list[tuple[str, str]]:
    """Split a Markdown or structured .txt file into (component, chunk_text) pairs by ## headings."""
    stem = Path(source_file).stem
    lines = text.splitlines()
    title = lines[0].lstrip("# ").strip() if lines else stem
    sections: list[tuple[str, str]] = []
    current_heading = ""
    current: list[str] = []
    for line in lines:
        if line.startswith("## ") and current:
            comp = _section_component(current_heading, stem)
            sections.append((comp, "\n".join(current).strip()))
            current_heading = line
            current = [f"# {title}", line]
        else:
            if line.startswith("## "):
                current_heading = line
            current.append(line)
    if current:
        comp = _section_component(current_heading, stem)
        sections.append((comp, "\n".join(current).strip()))

    result: list[tuple[str, str]] = []
    for comp, sec in sections:
        if not sec:
            continue
        for sub in _split_oversized(sec):
            result.append((comp, sub))
    return result


def _component_engine(source_file: str, component: str) -> str:
    sf = source_file.lower()
    c = component.lower()
    if "projectile" in sf or c in ("projectile_motion", "engine_3d"):
        return "3d"
    return "2d"


def build_index(force: bool = False) -> dict[str, Any]:
    """Index all rag/docs/*.md files into rag/vektor_rag.db."""
    conn = _connect()
    try:
        existing_hashes = (
            {}
            if force
            else {
                row[0]: row[1]
                for row in conn.execute(
                    "SELECT DISTINCT source_file, content_hash FROM doc_embeddings"
                ).fetchall()
            }
        )
    finally:
        conn.close()

    doc_files = sorted(
        [*DOCS_DIR.glob("*.md"), *DOCS_DIR.glob("*.txt")],
        key=lambda p: p.name,
    )
    if CATALOG_PATH.exists():
        doc_files.append(CATALOG_PATH)
    to_write: list[tuple[str, str, list[tuple[str, str, list[float]]]]] = []
    skipped_files = 0
    embed_backend = "local"
    ollama_available = True

    for doc_path in doc_files:
        raw = doc_path.read_text(encoding="utf-8")
        content_hash = hashlib.sha256(raw.encode("utf-8")).hexdigest()
        source_file = doc_path.name

        if not force and existing_hashes.get(source_file) == content_hash:
            skipped_files += 1
            continue

        chunks = _chunk_markdown(raw, source_file)
        embedded_chunks: list[tuple[str, str, list[float]]] = []
        for component, chunk_text in chunks:
            vec, backend = _embed_text(chunk_text, allow_ollama=ollama_available)
            if backend == "local":
                ollama_available = False
            embed_backend = backend
            embedded_chunks.append((component, chunk_text, vec))
        to_write.append((source_file, content_hash, embedded_chunks))

    total_chunks = 0
    conn = _connect()
    try:
        if force:
            conn.execute("DELETE FROM doc_embeddings")
        now = time.time()
        for source_file, content_hash, embedded_chunks in to_write:
            conn.execute("DELETE FROM doc_embeddings WHERE source_file = ?", (source_file,))
            for component, chunk_text, vec in embedded_chunks:
                eng = _component_engine(source_file, component)
                conn.execute(
                    """
                    INSERT INTO doc_embeddings
                    (source_file, component, engine, chunk_text, content_hash, embedding_json, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                    """,
                    (source_file, component, eng, chunk_text, content_hash, json.dumps(vec), now),
                )
                total_chunks += 1
        conn.commit()
        row_count = conn.execute("SELECT COUNT(*) FROM doc_embeddings").fetchone()[0]
        return {
            "db_path": str(DB_PATH),
            "indexed_files": len(to_write),
            "skipped_files": skipped_files,
            "chunks_written": total_chunks,
            "total_chunks": row_count,
            "embed_backend": embed_backend,
        }
    finally:
        conn.close()


def get_stats() -> dict[str, Any]:
    """Return chunk counts grouped by engine ('3d' vs '2d') from vektor_rag.db."""
    if not DB_PATH.exists():
        return {"total_chunks": 0, "by_engine": {"3d": 0, "2d": 0}}
    conn = _connect()
    try:
        rows = conn.execute(
            "SELECT engine, COUNT(*) FROM doc_embeddings GROUP BY engine"
        ).fetchall()
        by_engine = {str(eng): int(cnt) for eng, cnt in rows}
        return {
            "total_chunks": sum(by_engine.values()),
            "by_engine": {"3d": by_engine.get("3d", 0), "2d": by_engine.get("2d", 0), **by_engine},
        }
    finally:
        conn.close()


def ensure_index_ready() -> dict[str, Any]:
    """Ensure vektor_rag.db exists and reflects current rag/docs/*.md."""
    return build_index(force=False)


def search(query: str, top_k: int = 5, engine: str | None = None) -> list[dict[str, Any]]:
    """Return top_k most relevant component documentation chunks for query, strictly filtered by engine ('3d' | '2d')."""
    if not (query or "").strip() or top_k <= 0:
        return []
    if not DB_PATH.exists():
        ensure_index_ready()

    def _fetch_rows() -> list[tuple[str, str, str, str, str]]:
        conn = _connect()
        try:
            if engine in ("3d", "2d"):
                return conn.execute(
                    "SELECT source_file, component, engine, chunk_text, embedding_json "
                    "FROM doc_embeddings WHERE engine = ?",
                    (engine,),
                ).fetchall()
            return conn.execute(
                "SELECT source_file, component, engine, chunk_text, embedding_json FROM doc_embeddings"
            ).fetchall()
        finally:
            conn.close()

    rows = _fetch_rows()
    if not rows:
        ensure_index_ready()
        rows = _fetch_rows()

    q_local = _local_embed(query)
    first_dim = len(json.loads(rows[0][4])) if rows else _LOCAL_DIM
    q_ollama = _ollama_embed(query) if first_dim != _LOCAL_DIM else None

    scored: list[dict[str, Any]] = []
    for source_file, component, eng, chunk_text, emb_json in rows:
        doc_vec = json.loads(emb_json)
        if q_ollama is not None and len(q_ollama) == len(doc_vec):
            score = _cosine(q_ollama, doc_vec)
        else:
            q_vec = q_local
            c_vec = _local_embed(chunk_text) if len(doc_vec) != len(q_local) else doc_vec
            score = _cosine(q_vec, c_vec)

        scored.append(
            {
                "source_file": source_file,
                "component": component,
                "engine": eng,
                "chunk_text": chunk_text,
                "score": round(score, 4),
            }
        )

    scored.sort(key=lambda item: item["score"], reverse=True)
    return scored[:top_k]
