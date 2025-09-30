#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# --- load .env ---
if [[ ! -f .env ]]; then
  echo "❌ .env not found in $SCRIPT_DIR"
  exit 1
fi
set -a
. "$SCRIPT_DIR/.env"
set +a

REGION="${REGION:-us-east-2}"

# --- deps check ---
if ! command -v aws >/dev/null 2>&1; then
  echo "❌ AWS CLI not found. On macOS:"
  echo "  curl -o AWSCLIV2.pkg https://awscli.amazonaws.com/AWSCLIV2.pkg && sudo installer -pkg AWSCLIV2.pkg -target /"
  exit 1
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "❌ jq not found. Install with: brew install jq"
  exit 1
fi

TS="$(date +%Y%m%d-%H%M%S)"
OUT_DIR="$SCRIPT_DIR/dumps/$TS"
mkdir -p "$OUT_DIR"

# ------- ALLOWLIST SANITIZERS (jq) -------

# EC2 sanitizer: keep only non-sensitive, infra-shape fields
EC2_SANITIZE='
def pick(i):
{
  InstanceId: i.InstanceId,
  ImageId: i.ImageId,
  InstanceType: i.InstanceType,
  Architecture: i.Architecture,
  PlatformDetails: i.PlatformDetails,
  LaunchTime: i.LaunchTime,
  State: (i.State|{Name}),
  Monitoring: (i.Monitoring|{State}),
  Placement: (i.Placement|{AvailabilityZone}),
  RootDeviceName: i.RootDeviceName,
  BlockDeviceMappings: (
    (i.BlockDeviceMappings // []) | map(
      {DeviceName} + {Ebs: {Encrypted: (.Ebs.Encrypted // null), VolumeSize: (.Ebs.VolumeSize // null)}}
    )
  ),
  Tags: (i.Tags // [])
};

{
  Instances: (
    (.Reservations // []) 
    | map(.Instances) 
    | add // [] 
    | map(pick(.))
  )
}'

# RDS sanitizer: keep safe settings, drop networking/endpoints/KMS
RDS_SANITIZE='
def pick(db):
{
  DBInstanceIdentifier: db.DBInstanceIdentifier,
  DBInstanceClass: db.DBInstanceClass,
  Engine: db.Engine,
  EngineVersion: db.EngineVersion,
  DBInstanceStatus: db.DBInstanceStatus,
  AllocatedStorage: db.AllocatedStorage,
  MaxAllocatedStorage: (db.MaxAllocatedStorage // null),
  StorageType: db.StorageType,
  StorageEncrypted: db.StorageEncrypted,
  MultiAZ: db.MultiAZ,
  PubliclyAccessible: db.PubliclyAccessible,
  AutoMinorVersionUpgrade: db.AutoMinorVersionUpgrade,
  DeletionProtection: db.DeletionProtection,
  PerformanceInsightsEnabled: (db.PerformanceInsightsEnabled // null),
  BackupRetentionPeriod: db.BackupRetentionPeriod,
  PreferredBackupWindow: (db.PreferredBackupWindow // null),
  PreferredMaintenanceWindow: (db.PreferredMaintenanceWindow // null),
  CopyTagsToSnapshot: (db.CopyTagsToSnapshot // null),
  Tags: (db.TagList // [])
};

{
  DBInstances: ( (.DBInstances // []) | map(pick(.)) )
}'

# ------- HELPERS -------

dump_ec2 () {
  local id="$1" envname="$2"
  [[ -z "$id" ]] && return 0
  local raw="$OUT_DIR/ec2-${envname}-${id}.full.json"
  local pub="$OUT_DIR/ec2-${envname}-${id}.public.json"

  echo "→ EC2 $envname ($id): dumping…"
  aws ec2 describe-instances \
    --instance-ids "$id" \
    --region "$REGION" \
    --output json > "$raw"

  jq "$EC2_SANITIZE" "$raw" > "$pub"
  echo "   ✓ wrote:"
  echo "     - $raw"
  echo "     - $pub"
}

dump_rds () {
  local id="$1" envname="$2"
  [[ -z "$id" ]] && return 0
  local raw="$OUT_DIR/rds-${envname}-${id}.full.json"
  local pub="$OUT_DIR/rds-${envname}-${id}.public.json"

  echo "→ RDS $envname ($id): dumping…"
  aws rds describe-db-instances \
    --db-instance-identifier "$id" \
    --region "$REGION" \
    --output json > "$raw"

  # get tag list (describe-db-instances may omit TagList)
  # If access denied, tags just remain absent in public file.
  if aws rds list-tags-for-resource --resource-name "arn:aws:rds:${REGION}:$(aws sts get-caller-identity --query Account --output text):db:${id}" --region "$REGION" >/dev/null 2>&1; then
    TAGS_JSON="$(aws rds list-tags-for-resource --resource-name "arn:aws:rds:${REGION}:$(aws sts get-caller-identity --query Account --output text):db:${id}" --region "$REGION" --output json)"
    # merge TagList into .DBInstances[0]
    jq --argjson tags "$TAGS_JSON" '
      .DBInstances |= ( . as $root
        | if (length>0) then
            (.[0] += {TagList: ($tags.TagList // [])}) as $first
            | [$first] + (.[1:])
          else . end )' "$raw" > "$raw.tmp" && mv "$raw.tmp" "$raw"
  fi

  jq "$RDS_SANITIZE" "$raw" > "$pub"
  echo "   ✓ wrote:"
  echo "     - $raw"
  echo "     - $pub"
}

# ------- RUN -------

echo "Output folder: $OUT_DIR"
echo

# EC2 (dev/prod if present)
dump_ec2 "${DEV_INSTANCE_ID:-}" "dev"
dump_ec2 "${PROD_INSTANCE_ID:-}" "prod"

# RDS (dev/prod if present)
dump_rds "${DEV_DB_ID:-}" "dev"
dump_rds "${PROD_DB_ID:-}" "prod"

echo
echo "✅ Done."
echo "Private (full) + public (sanitized) JSONs are in: $OUT_DIR"

