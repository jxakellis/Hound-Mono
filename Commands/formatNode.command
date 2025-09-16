#!/usr/bin/env bash
set -euo pipefail

readonly COMMANDS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly REPO_ROOT="$(cd "$COMMANDS_DIR/.." && pwd)"
readonly PROJECT_ROOT="$REPO_ROOT/Node"
readonly SRC_DIR="$PROJECT_ROOT/src"

if [[ ! -d "$PROJECT_ROOT" ]]; then
  echo "❌ Node project directory not found at: $PROJECT_ROOT" >&2
  exit 1
fi

if [[ ! -f "$PROJECT_ROOT/tsconfig.json" || ! -f "$PROJECT_ROOT/package.json" ]]; then
  echo "❌ Could not find project root (tsconfig.json + package.json) under: $PROJECT_ROOT" >&2
  exit 1
fi

if [[ ! -d "$SRC_DIR" ]]; then
  echo "❌ src directory not found at: $SRC_DIR" >&2
  exit 1
fi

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
