#!/bin/bash
set -euo pipefail

# --------------------------- Config ---------------------------
REPO_URL="${REPO_URL:-git@github.com:jxakellis/Hound-Mono.git}"
BRANCH="${BRANCH:-main}"

# ------------------------- Directories ------------------------
# Directory containing this script (Bash/)
SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
# Root of the repository (one level up from Bash/)
HOUND_SERVER_DIR="$( cd -- "${SCRIPT_DIR}/.." &> /dev/null && pwd )"
# Directory outside the repo used for cloning/backups
PARENT_DIR="$( cd -- "${HOUND_SERVER_DIR}/.." &> /dev/null && pwd )"
# Path to the Node project within the repo
NODE_DIR="${HOUND_SERVER_DIR}/Node"
PM2_CONFIG="${NODE_DIR}/pm2.config.cjs"

echo
echo "BEGIN SCRIPT"
echo
echo "PARENT DIRECTORY: ${PARENT_DIR}"
echo "HOUND SERVER DIRECTORY: ${HOUND_SERVER_DIR}"
echo "BRANCH: ${BRANCH}"
echo "REPO: ${REPO_URL}"
echo

# --------------------- Pre-flight checks ----------------------
command -v git >/dev/null 2>&1 || { echo "git not found" >&2; exit 1; }
command -v npm >/dev/null 2>&1 || { echo "npm not found" >&2; exit 1; }
command -v pm2 >/dev/null 2>&1 || { echo "pm2 not found (npm i -g pm2)" >&2; exit 1; }

trap 'echo; echo "SCRIPT FAILED (exit $?)" >&2; echo' ERR

# --------------------- Preserve .env --------------------------
echo "PRESERVING .env"
if [[ -f "${NODE_DIR}/.env" ]]; then
  echo "Backing up '${NODE_DIR}/.env' -> '${ENV_BACKUP}'"
  # Use copy to preserve the original in case of mid-script failure
  cp -f "${NODE_DIR}/.env" "${ENV_BACKUP}"
else
  echo "No existing .env found at '${NODE_DIR}/.env' (skipping backup)"
fi
echo

# --------------------- Delete old repo ------------------------
echo "DELETING OLD REPO"
if [[ -d "${HOUND_SERVER_DIR}" ]]; then
  rm -rf "${HOUND_SERVER_DIR}"
  echo "Deleted '${HOUND_SERVER_DIR}'"
else
  echo "Repo directory not found (nothing to delete)"
fi
echo

# --------------------- Clone fresh repo -----------------------
echo "CLONING"
if [[ "${SHALLOW_CLONE}" == "1" ]]; then
  git -C "${PARENT_DIR}" clone --branch "${BRANCH}" --depth=1 "${REPO_URL}"
else
  git -C "${PARENT_DIR}" clone --branch "${BRANCH}" "${REPO_URL}"
fi
echo "Cloned to '${HOUND_SERVER_DIR}'"
echo

# --------------------- Permissions (optional) -----------------
# Consider tightening permissions later; this mirrors your current behavior.
echo "SETTING BROAD PERMISSIONS ON REPO (a+rwx)"
chmod -R a+rwx "${HOUND_SERVER_DIR}/"
echo

# --------------------- Restore .env ---------------------------
echo "RESTORING .env"
if [[ -f "${ENV_BACKUP}" ]]; then
  mkdir -p "${NODE_DIR}"
  mv -f "${ENV_BACKUP}" "${NODE_DIR}/.env"
  # Restrict .env to owner only (security)
  chmod 600 "${NODE_DIR}/.env" || true
  echo "Restored .env to '${NODE_DIR}/.env' (chmod 600)"
else
  echo "No .env backup found (skipping restore)"
fi
echo

# --------------------- Install dependencies -------------------
echo "INSTALLING node_modules"
if [[ -f "${NODE_DIR}/package-lock.json" ]]; then
  npm --prefix "${NODE_DIR}" ci
else
  echo "package-lock.json missing; using 'npm install'"
  npm --prefix "${NODE_DIR}" install
fi
# Re-apply broad perms if you need group/other access to node_modules
chmod -R a+rwx "${HOUND_SERVER_DIR}/"
echo

# --------------------- PM2 ------------------------------------
echo "PM2"
if [[ ! -f "${PM2_CONFIG}" ]]; then
  echo "ERROR: PM2 config not found at '${PM2_CONFIG}'" >&2
  exit 1
fi

echo "Stopping all processes (ignore errors)"
pm2 stop all || true

echo "Deleting all processes (ignore errors)"
pm2 delete all || true

echo "Starting '${PM2_CONFIG}'"
pm2 start "${PM2_CONFIG}"

echo "Saving processes"
pm2 save --force

echo "Tailing logs"
pm2 logs
