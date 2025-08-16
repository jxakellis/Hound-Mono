#!/bin/bash
set -euo pipefail

echo
echo "BEGIN SCRIPT"
echo

# --- Helpers ---------------------------------------------------------------

# Resolve directories relative to this script (no 'cd' to $HOME)
PARENT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
NODE_DIR="${PARENT_DIR}/Node"
LOG_DIR="${NODE_DIR}/logs"

# Cross-platform file size (macOS + Linux)
file_size_bytes() {
  # Usage: file_size_bytes <path>
  if stat --version >/dev/null 2>&1; then
    # GNU stat (Linux)
    stat -c%s "$1"
  else
    # BSD stat (macOS)
    stat -f%z "$1"
  fi
}

# Always show a short summary of what failed (if anything)
trap 'echo; echo "SCRIPT FAILED (exit $?)" >&2; echo' ERR

# --- Print Directories -----------------------------------------------------

echo
echo "DIRECTORIES"
echo
echo "PARENT DIRECTORY: ${PARENT_DIR}"

# --- Update Repository -----------------------------------------------------

echo
echo "UPDATING REPOSITORY"
echo

if [[ ! -d "${PARENT_DIR}/.git" ]]; then
  echo "ERROR: '${PARENT_DIR}' is not a git repo. Aborting." >&2
  exit 1
fi

echo "Ensuring clean working tree"
git -C "${PARENT_DIR}" reset --hard

echo "Fetching latest (with prune)"
git -C "${PARENT_DIR}" fetch --all --prune

echo "Switching to 'main' (if not already)"
git -C "${PARENT_DIR}" checkout main

echo "Pulling latest 'main' with rebase"
git -C "${PARENT_DIR}" pull --rebase --autostash origin main

# --- Install Dependencies --------------------------------------------------

echo
echo "INSTALLING node_modules IN ${NODE_DIR}"
echo

if [[ -f "${NODE_DIR}/package-lock.json" ]]; then
  npm --prefix "${NODE_DIR}" ci
else
  echo "No package-lock.json found; falling back to 'npm install'"
  npm --prefix "${NODE_DIR}" install
fi
echo

# --- Permissions (optional/broad) -----------------------------------------

# Keep this if you really need full rwx for all users; otherwise tighten it.
echo "GRANTING PERMISSIONS FOR THIS SCRIPT"
chmod a+rwx "${BASH_SOURCE[0]}"

echo "GRANTING PRIVILEGES FOR '${PARENT_DIR}' (broad)"
chmod -R a+rwx "${PARENT_DIR}/"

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
        echo "File exceeds ${LOG_SIZE_LIMIT} bytes — truncating: ${log_file}"
        # Truncate instead of delete to avoid breaking file handles
        : > "${log_file}"
      fi
    fi
  done
  shopt -u nullglob
else
  echo "No log directory at '${LOG_DIR}'."
fi

echo
echo "LARGE LOG FILE MANAGEMENT COMPLETED"
echo

# --- PM2 -------------------------------------------------------------------

echo
echo "PM2"
echo

echo "Stopping all processes (ignore if none)"
pm2 stop all || true

echo "Deleting all processes (ignore if none)"
pm2 delete all || true

echo "Starting '${NODE_DIR}/pm2.config.cjs'"
pm2 start "${NODE_DIR}/pm2.config.cjs"

echo "Saving processes"
pm2 save --force

echo "Tailing logs"
pm2 logs
