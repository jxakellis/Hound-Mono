#!/bin/bash
set -euo pipefail

readonly COMMANDS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly REPO_ROOT="$(cd "$COMMANDS_DIR/.." && pwd)"
readonly DATABASE_DIR="$REPO_ROOT/Database"
readonly ENV_FILE="$DATABASE_DIR/.env"

if [[ -f "$ENV_FILE" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  set +a
else
  echo "No .env file found in $DATABASE_DIR"
  exit 1
fi

DB_PROD_HOST="${DB_PROD_HOST:?DB_PROD_HOST is required}"
DB_PROD_USER="${DB_PROD_USER:?DB_PROD_USER is required}"
DB_PROD_DATABASE="${DB_PROD_DATABASE:?DB_PROD_DATABASE is required}"
DB_PROD_PASSWORD="${DB_PROD_PASSWORD:?DB_PROD_PASSWORD is required}"

OUTPUT_FILE="$DATABASE_DIR/schema-$DB_PROD_DATABASE.sql"

command -v mysqldump >/dev/null 2>&1 || { echo "mysqldump not found. Install with: brew install mariadb"; exit 1; }

DUMP_ARGS=(
  --host="$DB_PROD_HOST"
  --user="$DB_PROD_USER"
  --password="$DB_PROD_PASSWORD"
  --no-data
  --routines
  --events
  --triggers
)

readonly SANITIZE_AUTO_INCREMENT_PATTERN='s/ AUTO_INCREMENT=[[:digit:]]+//'

echo "Dumping schema for database '$DB_PROD_DATABASE' to: $OUTPUT_FILE"
# Strip AUTO_INCREMENT values so schema dumps are environment agnostic.
mysqldump "${DUMP_ARGS[@]}" "$DB_PROD_DATABASE" \
  | sed -E "$SANITIZE_AUTO_INCREMENT_PATTERN" \
  > "$OUTPUT_FILE"
echo "Schema dumped to $OUTPUT_FILE"
