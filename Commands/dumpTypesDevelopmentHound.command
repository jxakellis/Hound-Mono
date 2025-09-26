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

DB_DEV_HOST="${DB_DEV_HOST:?DB_DEV_HOST is required}"
DB_DEV_USER="${DB_DEV_USER:?DB_DEV_USER is required}"
DB_DEV_DATABASE="${DB_DEV_DATABASE:?DB_DEV_DATABASE is required}"
DB_DEV_PASSWORD="${DB_DEV_PASSWORD:?DB_DEV_PASSWORD is required}"

OUTPUT_FILE="$DATABASE_DIR/types-$DB_DEV_DATABASE.sql"

TYPE_TABLES=(
  logActionType
  logUnitType
  reminderActionType
  mappingLogActionTypeLogUnitType
  mappingLogActionTypeLogAttributeType
  mappingLogActionTypeReminderActionType
  logAttributeOptionType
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