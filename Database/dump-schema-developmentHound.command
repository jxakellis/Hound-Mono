#!/bin/bash
set -euo pipefail

# Load .env file from the same directory as this script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/.env" ]; then
  set -a
  # shellcheck disable=SC1091
  source "$SCRIPT_DIR/.env"
  set +a
else
  echo "No .env file found in $SCRIPT_DIR"
  exit 1
fi

DB_DEV_HOST="${DB_DEV_HOST:?DB_DEV_HOST is required}"
DB_DEV_USER="${DB_DEV_USER:?DB_DEV_USER is required}"
DB_DEV_DATABASE="${DB_DEV_DATABASE:?DB_DEV_DATABASE is required}"
DB_DEV_PASSWORD="${DB_DEV_PASSWORD:?DB_DEV_PASSWORD is required}"

# Output file next to the script (schema only)
OUTPUT_FILE="$SCRIPT_DIR/schema-$DB_DEV_DATABASE.sql"

# Optional: fail early if mysqldump is missing
command -v mysqldump >/dev/null 2>&1 || { echo "mysqldump not found. Install with: brew install mariadb"; exit 1; }

# Build args without fragile trailing backslashes
DUMP_ARGS=(
  --host="$DB_DEV_HOST"
  --user="$DB_DEV_USER"
  --password="$DB_DEV_PASSWORD"
  --no-data        # structure only
  --routines       # include stored procedures & functions
  --events         # include events
  --triggers       # include triggers
)

echo "Dumping schema for database '$DB_DEV_DATABASE' to: $OUTPUT_FILE"
mysqldump "${DUMP_ARGS[@]}" "$DB_DEV_DATABASE" > "$OUTPUT_FILE"
echo "Schema dumped to $OUTPUT_FILE"
