"""CLI entrypoint to (re)build rag/vektor_rag.db from rag/docs/* and catalog.txt."""
from __future__ import annotations

import argparse
import json
import time

from rag.vector_db import build_index, get_stats


def main() -> int:
    parser = argparse.ArgumentParser(description="Build Catalyst local RAG vector index")
    parser.add_argument("--force", action="store_true", help="Rebuild all embeddings from scratch")
    args = parser.parse_args()
    started = time.perf_counter()
    stats = build_index(force=args.force)
    summary = get_stats()
    elapsed = round(time.perf_counter() - started, 3)
    print(json.dumps({**stats, **summary, "elapsed_sec": elapsed}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
