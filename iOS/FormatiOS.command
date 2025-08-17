#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SWIFTFORMAT_BIN="${SWIFTFORMAT_BIN:-swiftformat}"
SWIFTLINT_BIN="${SWIFTLINT_BIN:-swiftlint}"
SWIFT_VERSION_FLAG=""

# If you want to silence SwiftFormat's Swift version warning, set SWIFT_VERSION
# Example: export SWIFT_VERSION=5.10
if [[ -n "${SWIFT_VERSION:-}" ]]; then
  SWIFT_VERSION_FLAG="--swiftversion ${SWIFT_VERSION}"
fi

echo "▶ SwiftFormat: Hound/ and HoundTests/"
"$SWIFTFORMAT_BIN" "$ROOT/Hound" "$ROOT/HoundTests" $SWIFT_VERSION_FLAG

echo "▶ SwiftLint: fixing (from repo root: $ROOT)"
cd "$ROOT"
"$SWIFTLINT_BIN" --fix

echo "✅ iOS formatting complete."