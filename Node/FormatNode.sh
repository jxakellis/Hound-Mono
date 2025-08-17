#!/usr/bin/env bash
# format_node.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$ROOT/src"

if [ ! -d "$SRC_DIR" ]; then
  echo "src directory not found at: $SRC_DIR" >&2
  exit 1
fi

echo "▶ Prettier: writing changes in src/"
npx prettier --write "$SRC_DIR"

echo "▶ ESLint: fixing JS/TS in src/"
npx eslint "$SRC_DIR" --ext .js,.mjs,.cjs,.ts,.tsx --fix

echo "✅ Node formatting complete."
