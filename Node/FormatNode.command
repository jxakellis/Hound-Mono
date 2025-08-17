#!/usr/bin/env bash
set -euo pipefail

# Start in the directory of this script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Walk up to find the project root (must contain tsconfig.json and package.json)
SEARCH_DIR="$SCRIPT_DIR"
while :; do
  if [[ -f "$SEARCH_DIR/tsconfig.json" && -f "$SEARCH_DIR/package.json" ]]; then
    PROJECT_ROOT="$SEARCH_DIR"
    break
  fi
  PARENT="$(dirname "$SEARCH_DIR")"
  if [[ "$PARENT" == "$SEARCH_DIR" ]]; then
    echo "❌ Could not find project root (tsconfig.json + package.json)" >&2
    exit 1
  fi
  SEARCH_DIR="$PARENT"
done

SRC_DIR="$PROJECT_ROOT/src"
if [[ ! -d "$SRC_DIR" ]]; then
  echo "❌ src directory not found at: $SRC_DIR" >&2
  exit 1
fi

# Prefer a config in the `eslintrc/` folder if present
CONFIG_ARG=()
if [[ -d "$PROJECT_ROOT/eslintrc" ]]; then
  if   [[ -f "$PROJECT_ROOT/eslintrc/index.cjs" ]]; then CONFIG_ARG=(--config "$PROJECT_ROOT/eslintrc/index.cjs")
  elif [[ -f "$PROJECT_ROOT/eslintrc/index.js"  ]]; then CONFIG_ARG=(--config "$PROJECT_ROOT/eslintrc/index.js")
  elif [[ -f "$PROJECT_ROOT/eslintrc/.eslintrc.cjs" ]]; then CONFIG_ARG=(--config "$PROJECT_ROOT/eslintrc/.eslintrc.cjs")
  elif [[ -f "$PROJECT_ROOT/eslintrc/.eslintrc.js"  ]]; then CONFIG_ARG=(--config "$PROJECT_ROOT/eslintrc/.eslintrc.js")
  fi
fi

cd "$PROJECT_ROOT"

echo "▶ ESLint (format with --fix) on src/"
npx eslint "$SRC_DIR" --ext .ts,.tsx,.js,.mjs,.cjs --fix "${CONFIG_ARG[@]}"

echo "▶ ESLint (lint check) on src/"
npx eslint "$SRC_DIR" --ext .ts,.tsx,.js,.mjs,.cjs "${CONFIG_ARG[@]}"

echo "✅ Formatting + linting complete."
