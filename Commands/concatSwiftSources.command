#!/bin/bash
set -euo pipefail

readonly COMMANDS_DIR="$(cd "$(dirname "$0")" && pwd)"
readonly REPO_ROOT="$(cd "$COMMANDS_DIR/.." && pwd)"
readonly IOS_DIR="$REPO_ROOT/iOS"
readonly SWIFT_SOURCE_DIR="$IOS_DIR/Hound"
readonly OUTPUT_FILE="$COMMANDS_DIR/all_swift_sources.txt"
readonly SWIFT_PATTERN="*.swift"

if [[ ! -d "$SWIFT_SOURCE_DIR" ]]; then
  echo "❌ Swift source directory not found at: $SWIFT_SOURCE_DIR" >&2
  exit 1
fi

find "$SWIFT_SOURCE_DIR" -type f -name "$SWIFT_PATTERN" -print0 | xargs -0 cat > "$OUTPUT_FILE"

echo "✅ Concatenated Swift sources into $OUTPUT_FILE"
