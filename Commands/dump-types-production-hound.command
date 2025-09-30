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

OUTPUT_FILE="$DATABASE_DIR/types-$DB_PROD_DATABASE.sql"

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
  --host="$DB_PROD_HOST" \
  --user="$DB_PROD_USER" \
  --password="$DB_PROD_PASSWORD" \
  "$DB_PROD_DATABASE" \
  "${TYPE_TABLES[@]}" \
  > "$OUTPUT_FILE"

echo "Type tables dumped to $OUTPUT_FILE"