#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

if [[ ! -f .env ]]; then
  echo "❌ .env not found in $SCRIPT_DIR. Create it first."
  exit 1
fi
set -a
. "$SCRIPT_DIR/.env"
set +a

REGION="${REGION:-us-east-2}"
# tolerate misspelled DB topic keys
SNS_TOPIC_DEV_DATABASE="${SNS_TOPIC_DEV_DATABASE:-${SNS_TOPIC_DEV_DATABSE:-}}"
SNS_TOPIC_PROD_DATABASE="${SNS_TOPIC_PROD_DATABASE:-${SNS_TOPIC_PROD_DATABSE:-}}"

if ! command -v aws >/dev/null 2>&1; then
  echo "❌ AWS CLI not found. On macOS:"
  echo "  curl -o AWSCLIV2.pkg https://awscli.amazonaws.com/AWSCLIV2.pkg && sudo installer -pkg AWSCLIV2.pkg -target /"
  exit 1
fi

echo "Select service:"
select SVC_CHOICE in "EC2 (instance alarms)" "RDS (database alarms)"; do
  case "$REPLY" in
    1) SERVICE="EC2"; break ;;
    2) SERVICE="RDS"; break ;;
    *) echo "Invalid choice";;
  esac
done

echo "Select environment:"
select ENV_CHOICE in "prod" "dev" "custom"; do
  case "$REPLY" in
    1) ENV_NAME="prod"; break ;;
    2) ENV_NAME="dev";  break ;;
    3) ENV_NAME="custom"; break ;;
    *) echo "Invalid choice";;
  esac
done

INSTANCE_ID=""; DB_INSTANCE_ID=""; SNS_TOPIC_ARN=""
if [[ "$SERVICE" == "EC2" ]]; then
  if [[ "$ENV_NAME" == "prod" ]]; then
    INSTANCE_ID="${PROD_INSTANCE_ID:-}"
    SNS_TOPIC_ARN="${SNS_TOPIC_PROD_INSTANCE:-}"
  elif [[ "$ENV_NAME" == "dev" ]]; then
    INSTANCE_ID="${DEV_INSTANCE_ID:-}"
    SNS_TOPIC_ARN="${SNS_TOPIC_DEV_INSTANCE:-}"
  else
    read -rp "Enter EC2 InstanceId (i-...): " INSTANCE_ID
    read -rp "Enter SNS Topic ARN for INSTANCE alarms: " SNS_TOPIC_ARN
  fi
  [[ -n "$INSTANCE_ID" ]] || { echo "❌ Missing InstanceId."; exit 1; }
  [[ -n "$SNS_TOPIC_ARN" ]] || { echo "❌ Missing SNS topic for INSTANCE alarms."; exit 1; }
else
  if [[ "$ENV_NAME" == "prod" ]]; then
    DB_INSTANCE_ID="${PROD_DB_ID:-}"
    SNS_TOPIC_ARN="${SNS_TOPIC_PROD_DATABASE:-}"
  elif [[ "$ENV_NAME" == "dev" ]]; then
    DB_INSTANCE_ID="${DEV_DB_ID:-}"
    SNS_TOPIC_ARN="${SNS_TOPIC_DEV_DATABASE:-}"
  fi
  if [[ -z "$DB_INSTANCE_ID" ]]; then
    read -rp "Enter RDS DBInstanceIdentifier (e.g., hound-prod-db): " DB_INSTANCE_ID
  fi
  [[ -n "$DB_INSTANCE_ID" ]] || { echo "❌ DBInstanceIdentifier required."; exit 1; }
  if [[ -z "$SNS_TOPIC_ARN" ]]; then
    read -rp "Enter SNS Topic ARN for DATABASE alarms: " SNS_TOPIC_ARN
  fi
  [[ -n "$SNS_TOPIC_ARN" ]] || { echo "❌ Missing SNS topic for DATABASE alarms."; exit 1; }
fi

# list *.json alongside the script (works with spaces)
files=()
while IFS= read -r -d '' f; do files+=("$(basename "$f")"); done < <(find "$SCRIPT_DIR" -maxdepth 1 -type f -name "*.json" -print0)
if [[ ${#files[@]} -eq 0 ]]; then
  echo "❌ No .json files found in $SCRIPT_DIR."; exit 1
fi

echo "Select a JSON template to apply:"
select TEMPLATE in "${files[@]}"; do
  [[ -n "${TEMPLATE:-}" ]] && break
  echo "Invalid choice"
done

# write rendered JSON into a guaranteed-writable subfolder
TMP_DIR="$SCRIPT_DIR/.tmp"
mkdir -p "$TMP_DIR"
TMP_JSON="$TMP_DIR/alarm.$(date +%s).$$.json"

# Replace placeholders safely (paths quoted; works with spaces)
sed -e "s|__ENV__|${ENV_NAME}|g" \
    -e "s|__REGION__|${REGION}|g" \
    -e "s|__SNS_TOPIC_ARN__|${SNS_TOPIC_ARN}|g" \
    -e "s|__INSTANCE_ID__|${INSTANCE_ID}|g" \
    -e "s|__DB_INSTANCE_ID__|${DB_INSTANCE_ID}|g" \
    "$SCRIPT_DIR/$TEMPLATE" > "$TMP_JSON"

# Extract the alarm name without relying on stdin gymnastics
ALARM_NAME="$(
  /usr/bin/python3 - "$TMP_JSON" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as alarm_file:
    alarm = json.load(alarm_file)

print(alarm.get("AlarmName", "(unnamed)"))
PY
)"

echo "▶ Applying alarm:"
echo "   Service:    $SERVICE"
echo "   Env:        $ENV_NAME"
if [[ "$SERVICE" == "EC2" ]]; then
  echo "   InstanceId: $INSTANCE_ID"
else
  echo "   DB Id:      $DB_INSTANCE_ID"
fi
echo "   Template:   $TEMPLATE"
echo "   AlarmName:  $ALARM_NAME"
echo "   Region:     $REGION"
echo "   SNS:        $SNS_TOPIC_ARN"

aws cloudwatch put-metric-alarm \
  --region "$REGION" \
  --cli-input-json "file://$TMP_JSON"

echo "✅ Alarm applied."
echo "Verify with:"
echo "  aws cloudwatch describe-alarms --region \"$REGION\" --alarm-names \"$ALARM_NAME\""

# keep the rendered JSON for troubleshooting; comment to auto-clean:
# rm -f "$TMP_JSON"

