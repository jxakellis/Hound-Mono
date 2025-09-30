#!/bin/bash
# macOS/Bash 3.2 compatible
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# --- load .env ---
if [[ ! -f .env ]]; then
  echo "❌ .env not found in $SCRIPT_DIR"
  exit 1
fi
set -a
# shellcheck disable=SC1090
. "$SCRIPT_DIR/.env"
set +a

REGION="${REGION:-us-east-2}"
# tolerate misspelled DB topic keys
SNS_TOPIC_DEV_DATABASE="${SNS_TOPIC_DEV_DATABASE:-${SNS_TOPIC_DEV_DATABSE:-}}"
SNS_TOPIC_PROD_DATABASE="${SNS_TOPIC_PROD_DATABASE:-${SNS_TOPIC_PROD_DATABSE:-}}"

# --- deps ---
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
    SNS_TOPIC_ARN="${SNS_TOPIC_PROD_DATABASE:-}"
  elif [[ "$ENV_NAME" == "dev" ]]; then
    SNS_TOPIC_ARN="${SNS_TOPIC_DEV_DATABASE:-}"
  fi
  if [[ "$ENV_NAME" == "custom" || -z "${DB_INSTANCE_ID:-}" ]]; then
    read -rp "Enter RDS DBInstanceIdentifier (e.g., developmenthound): " DB_INSTANCE_ID
  else
    # If you’ve added PROD_DB_ID/DEV_DB_ID to .env you could use them here.
    :
  fi
  [[ -n "$DB_INSTANCE_ID" ]] || { echo "❌ DBInstanceIdentifier required."; exit 1; }
  if [[ -z "$SNS_TOPIC_ARN" ]]; then
    read -rp "Enter SNS Topic ARN for DATABASE alarms: " SNS_TOPIC_ARN
  fi
  [[ -n "$SNS_TOPIC_ARN" ]] || { echo "❌ Missing SNS topic for DATABASE alarms."; exit 1; }
fi

# list JSON templates (works with spaces)
files=()
while IFS= read -r -d '' f; do files+=("$(basename "$f")"); done < <(find "$SCRIPT_DIR" -maxdepth 1 -type f -name "*.json" -print0)
if [[ ${#files[@]} -eq 0 ]]; then
  echo "❌ No .json files found in $SCRIPT_DIR."
  exit 1
fi

echo "Select a JSON template to apply:"
select TEMPLATE in "${files[@]}"; do
  [[ -n "${TEMPLATE:-}" ]] && break
  echo "Invalid choice"
done

# render into a writable subfolder
TMP_DIR="$SCRIPT_DIR/.tmp"
mkdir -p "$TMP_DIR"
TMP_JSON="$TMP_DIR/alarm.$(date +%Y%m%d-%H%M%S).$$.json"

# --- optional: auto-fill ImageId / InstanceType if placeholders are present ---
IMAGE_ID=""; INSTANCE_TYPE=""
if [[ "$SERVICE" == "EC2" ]] && grep -qE '__IMAGE_ID__|__INSTANCE_TYPE__' "$SCRIPT_DIR/$TEMPLATE"; then
  IMAGE_ID="$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --region "$REGION" --query 'Reservations[0].Instances[0].ImageId' --output text)"
  INSTANCE_TYPE="$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --region "$REGION" --query 'Reservations[0].Instances[0].InstanceType' --output text)"
  if [[ -z "$IMAGE_ID" || -z "$INSTANCE_TYPE" ]]; then
    echo "❌ Could not fetch ImageId/InstanceType for $INSTANCE_ID"
    exit 1
  fi
fi

# Replace placeholders safely
sed -e "s|__ENV__|${ENV_NAME}|g" \
    -e "s|__SNS_TOPIC_ARN__|${SNS_TOPIC_ARN}|g" \
    -e "s|__INSTANCE_ID__|${INSTANCE_ID}|g" \
    -e "s|__DB_INSTANCE_ID__|${DB_INSTANCE_ID:-}|g" \
    -e "s|__REGION__|${REGION}|g" \
    -e "s|__IMAGE_ID__|${IMAGE_ID}|g" \
    -e "s|__INSTANCE_TYPE__|${INSTANCE_TYPE}|g" \
    "$SCRIPT_DIR/$TEMPLATE" > "$TMP_JSON"

# Show parsed AlarmName (read JSON from stdin — no argv)
ALARM_NAME="$(/usr/bin/python3 - <<'PY'
import json, sys
d=json.load(sys.stdin)
print(d.get("AlarmName","(unnamed)"))
PY
< "$TMP_JSON")"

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

# keep rendered JSON for troubleshooting (comment out to auto-clean)
# rm -f "$TMP_JSON"
