#!/bin/bash
set -euo pipefail

# Load .env file from the same directory as this script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/.env" ]; then
  set -a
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

OUTPUT_FILE="$SCRIPT_DIR/types-$DB_DEV_DATABASE.sql"

TYPE_TABLES=(
  logActionType
  logUnitType
  reminderActionType
  mappingLogActionTypeLogUnitType
  mappingLogActionTypeLogAttributeType
  mappingLogActionTypeReminderActionType
  logAttributeOption
  logAttributeType
  dogContactType
)

mysqldump \
  --host="$DB_DEV_HOST" \
  --user="$DB_DEV_USER" \
  --password="$DB_DEV_PASSWORD" \
  "$DB_DEV_DATABASE" \
  "${TYPE_TABLES[@]}" \
  > "$OUTPUT_FILE"

echo "Type tables dumped to $OUTPUT_FILE"