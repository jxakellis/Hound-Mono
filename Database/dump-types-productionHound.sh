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

DB_PROD_HOST="${DB_PROD_HOST:?DB_PROD_HOST is required}"
DB_PROD_USER="${DB_PROD_USER:?DB_PROD_USER is required}"
DB_PROD_DATABASE="${DB_PROD_DATABASE:?DB_PROD_DATABASE is required}"
DB_PROD_PASSWORD="${DB_PROD_PASSWORD:?DB_PROD_PASSWORD is required}"

OUTPUT_FILE="$SCRIPT_DIR/types-$DB_PROD_DATABASE.sql"

TYPE_TABLES=(
  logActionType
  logUnitType
  reminderActionType
  mappingLogActionTypeLogUnitType
  mappingLogActionTypeLogAttributeType
  mappingLogActionTypeReminderActionType
  logAttributeOption
  logAttributeType
)

mysqldump \
  --host="$DB_PROD_HOST" \
  --user="$DB_PROD_USER" \
  --password="$DB_PROD_PASSWORD" \
  "$DB_PROD_DATABASE" \
  "${TYPE_TABLES[@]}" \
  > "$OUTPUT_FILE"

echo "Type tables dumped to $OUTPUT_FILE"