#!/usr/bin/env bash
set -euo pipefail

readonly COMMANDS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly REPO_ROOT="$(cd "$COMMANDS_DIR/.." && pwd)"
readonly IOS_ROOT="$REPO_ROOT/iOS"
readonly SWIFTFORMAT_BIN="${SWIFTFORMAT_BIN:-swiftformat}"
readonly SWIFTLINT_BIN="${SWIFTLINT_BIN:-swiftlint}"
SWIFT_VERSION_FLAG=""

if [[ ! -d "$IOS_ROOT" ]]; then
  echo "❌ iOS directory not found at: $IOS_ROOT" >&2
  exit 1
fi

if [[ -n "${SWIFT_VERSION:-}" ]]; then
  SWIFT_VERSION_FLAG="--swiftversion ${SWIFT_VERSION}"
fi

echo "▶ SwiftFormat: Hound/ and HoundTests/"
"$SWIFTFORMAT_BIN" "$IOS_ROOT/Hound" "$IOS_ROOT/HoundTests" $SWIFT_VERSION_FLAG

echo "▶ SwiftLint: fixing (from repo root: $IOS_ROOT)"
cd "$IOS_ROOT"
"$SWIFTLINT_BIN" --fix

echo "✅ iOS formatting complete."
