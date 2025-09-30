#!/bin/bash
set -euo pipefail

echo
echo "BEGIN SCRIPT"
echo

# --- Helpers ---------------------------------------------------------------
SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
HOUND_SERVER_DIR="$( cd -- "${SCRIPT_DIR}/.." &> /dev/null && pwd )"
NODE_DIR="${HOUND_SERVER_DIR}/Node"
LOG_DIR="${NODE_DIR}/logs"

file_size_bytes() {
  if stat --version >/dev/null 2>&1; then
    stat -c%s "$1"
  else
    stat -f%z "$1"
  fi
}

trap 'echo; echo "SCRIPT FAILED (exit $?)" >&2; echo' ERR

# --- Print Directories -----------------------------------------------------
echo
echo "DIRECTORIES"
echo
echo "SCRIPT DIRECTORY:     ${SCRIPT_DIR}"
echo "REPOSITORY DIRECTORY: ${HOUND_SERVER_DIR}"
echo "NODE DIRECTORY:       ${NODE_DIR}"
echo "LOG DIRECTORY:        ${LOG_DIR}"

# --- Update Repository -----------------------------------------------------
echo
echo "UPDATING REPOSITORY"
echo

if [[ ! -d "${HOUND_SERVER_DIR}/.git" ]]; then
  echo "ERROR: '${HOUND_SERVER_DIR}' is not a git repo. Aborting." >&2
  exit 1
fi

DEFAULT_BRANCH="main"
# Fetch remote refs
git -C "${HOUND_SERVER_DIR}" fetch --all --prune
# Hard reset to remote branch (discards local commits/changes)
git -C "${HOUND_SERVER_DIR}" reset --hard "origin/${DEFAULT_BRANCH}"
# Remove untracked files/dirs (keeps ignored files like .env)
git -C "${HOUND_SERVER_DIR}" clean -fd
git -C "${HOUND_SERVER_DIR}" checkout "${DEFAULT_BRANCH}"
git -C "${HOUND_SERVER_DIR}" pull --rebase --autostash origin "${DEFAULT_BRANCH}"

# --- Install Dependencies --------------------------------------------------
echo
echo "INSTALLING node_modules IN ${NODE_DIR}"
echo

if [[ -f "${NODE_DIR}/package-lock.json" ]]; then
  npm --prefix "${NODE_DIR}" ci
else
  npm --prefix "${NODE_DIR}" install
fi
echo

# --- Broad Permissions -----------------------------------------------------
echo
echo "APPLYING BROAD PERMISSIONS"
echo

# Make script itself executable
chmod a+rwx "${BASH_SOURCE[0]}"

# Recursively give full permissions to everything in repo
chmod -R a+rwx "${HOUND_SERVER_DIR}"

# --- Log Management --------------------------------------------------------
echo
echo "REMOVING/TRUNCATING LARGE LOG FILES"
echo

LOG_SIZE_LIMIT=$((10 * 1024 * 1024)) # 10 MB

if [[ -d "${LOG_DIR}" ]]; then
  shopt -s nullglob
  for log_file in "${LOG_DIR}"/*; do
    if [[ -f "$log_file" ]]; then
      size=$(file_size_bytes "$log_file")
      echo "Analyzing: ${log_file} (${size} bytes)"
      if (( size > LOG_SIZE_LIMIT )); then
        echo "Truncating: ${log_file}"
        : > "${log_file}"
      fi
    fi
  done
  shopt -u nullglob
else
  echo "No log directory at '${LOG_DIR}'."
fi

# --- PM2 -------------------------------------------------------------------
echo
echo "PM2"
echo

pm2 stop all || true
pm2 delete all || true
pm2 start "${NODE_DIR}/pm2.config.cjs"
pm2 save --force
pm2 logs
