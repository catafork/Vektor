"""CLI entrypoint to (re)build rag/vektor_rag.db from rag/docs/* and catalog.txt."""
from __future__ import annotations

import argparse
import json

from rag.vector_db import build_index


def main() -> int:
    parser = argparse.ArgumentParser(description="Build Catalyst local RAG vector index")
    parser.add_argument("--force", action="store_true", help="Rebuild all embeddings from scratch")
    args = parser.parse_args()
    stats = build_index(force=args.force)
    print(json.dumps(stats, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
