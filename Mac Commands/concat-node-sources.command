#!/bin/bash
set -euo pipefail

readonly COMMANDS_DIR="$(cd "$(dirname "$0")" && pwd)"
readonly REPO_ROOT="$(cd "$COMMANDS_DIR/.." && pwd)"
readonly NODE_DIR="$REPO_ROOT/Node"
readonly NODE_SOURCE_DIR="$NODE_DIR/src"
readonly OUTPUT_FILE="$COMMANDS_DIR/all_ts_sources.txt"
readonly NODE_PATTERN="*.ts"

if [[ ! -d "$NODE_SOURCE_DIR" ]]; then
  echo "❌ Node source directory not found at: $NODE_SOURCE_DIR" >&2
  exit 1
fi

find "$NODE_SOURCE_DIR" -type f -name "$NODE_PATTERN" -print0 | xargs -0 cat > "$OUTPUT_FILE"

echo "✅ Concatenated Node TypeScript sources into $OUTPUT_FILE"
