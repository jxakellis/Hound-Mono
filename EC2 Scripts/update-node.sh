#!/usr/bin/env bash
# updateNode.sh - install Node v23.10.0 (per-user or system-wide)
set -euo pipefail

NODE_VERSION="23.10.0"
arch="$(uname -m)"
case "$arch" in
  x86_64)  ARCH="x64" ;;
  aarch64) ARCH="arm64" ;;
  *) echo "Unsupported architecture: $arch" >&2; exit 1 ;;
esac

TARBALL="node-v${NODE_VERSION}-linux-${ARCH}.tar.xz"
URL="https://nodejs.org/dist/v${NODE_VERSION}/${TARBALL}"

if [[ $EUID -eq 0 ]]; then
  INSTALL_DIR="/usr/local/node-v${NODE_VERSION}"
  BIN_DIR="/usr/local/bin"
else
  INSTALL_DIR="$HOME/.local/node-v${NODE_VERSION}"
  BIN_DIR="$HOME/.local/bin"
  mkdir -p "$BIN_DIR"
fi

echo "Installing Node ${NODE_VERSION} into ${INSTALL_DIR}"
echo "Symlinks will go into ${BIN_DIR}"

# --- package prerequisites ---
if [[ $EUID -eq 0 ]]; then
  dpkg --configure -a || true
  apt-get -f install -y || true
  apt-get update -y
  apt-get install -y curl xz-utils
else
  command -v curl >/dev/null 2>&1 || { echo "Please install curl"; exit 1; }
  command -v tar  >/dev/null 2>&1 || { echo "Please install tar/xz"; exit 1; }
fi

# --- download + extract ---
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
curl -fsSLO "$URL"

rm -rf "$INSTALL_DIR"
# extract next to target dir, then move into place to avoid partial states
parent="$(dirname "$INSTALL_DIR")"
mkdir -p "$parent"
tar -xJf "$TARBALL" -C "$parent"
mv "${parent}/node-v${NODE_VERSION}-linux-${ARCH}" "$INSTALL_DIR"

# --- symlinks ---
ln -sf "${INSTALL_DIR}/bin/node"     "${BIN_DIR}/node"
ln -sf "${INSTALL_DIR}/bin/npm"      "${BIN_DIR}/npm"
ln -sf "${INSTALL_DIR}/bin/npx"      "${BIN_DIR}/npx"
ln -sf "${INSTALL_DIR}/bin/corepack" "${BIN_DIR}/corepack"

# --- ensure PATH for user installs ---
if [[ $EUID -ne 0 ]]; then
  # Add ~/.local/bin to PATH persistently if missing
  if ! grep -qs 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.bashrc" 2>/dev/null; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
    ADDED_TO_BASHRC=1
  fi
  if [[ -n "${ZSH_VERSION:-}" ]] && ! grep -qs 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.zshrc" 2>/dev/null; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.zshrc"
  fi

  # Make it effective for the remainder of THIS script
  export PATH="$HOME/.local/bin:$PATH"
fi

# --- report ---
echo
echo "Node installation complete."
echo "node   -> $(command -v node || echo 'not found')"
echo "npm    -> $(command -v npm || echo 'not found')"
echo
echo "node -v:       $(node -v 2>/dev/null || echo 'not found')"
if command -v sudo >/dev/null 2>&1; then
  echo "sudo node -v:  $(sudo node -v 2>/dev/null || echo 'not found')"
fi
echo
echo "which -a node:"
which -a node || true
echo
echo "type -a node:"
type -a node || true

if [[ ${ADDED_TO_BASHRC:-0} -eq 1 ]]; then
  echo
  echo "Added ~/.local/bin to your PATH in ~/.bashrc."
  echo "Open a new shell or run:  source ~/.bashrc"
fi
