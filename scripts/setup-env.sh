#!/usr/bin/env bash
set -euo pipefail

GODOT_VERSION="${GODOT_VERSION:-4.7.2-stable}"
GODOT_BIN="$HOME/.local/bin/godot"

# Ensure ~/.local/bin is on PATH in both interactive and non-interactive bash shells
mkdir -p "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH"
if [ -f "$HOME/.bashrc" ]; then
  sed -i '/case \$- in/,/esac/d' "$HOME/.bashrc" 2>/dev/null || true
fi
PATH_LINE='export PATH="$HOME/.local/bin:$PATH"'
grep -qxF "$PATH_LINE" "$HOME/.bashrc" 2>/dev/null || echo "$PATH_LINE" >> "$HOME/.bashrc"

# Install system packages needed for Git LFS, linting, and headless Movie Maker rendering
REQUIRED_PKGS=(git-lfs ffmpeg xvfb mesa-vulkan-drivers libgl1-mesa-dri curl unzip)
MISSING_PKGS=()
for pkg in "${REQUIRED_PKGS[@]}"; do
  if ! dpkg -s "$pkg" >/dev/null 2>&1; then
    MISSING_PKGS+=("$pkg")
  fi
done

if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
  echo "Installing system packages: ${MISSING_PKGS[*]}"
  sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${MISSING_PKGS[@]}"
fi

# Install gdtoolkit (gdlint + gdformat)
if ! command -v gdlint >/dev/null 2>&1 || ! command -v gdformat >/dev/null 2>&1; then
  echo "Installing gdtoolkit..."
  pip install --quiet --no-input gdtoolkit
fi

# Install Godot Engine Linux binary
EXPECTED_PREFIX="${GODOT_VERSION%-*}"
if [ ! -x "$GODOT_BIN" ] || ! "$GODOT_BIN" --version 2>/dev/null | grep -q "^${EXPECTED_PREFIX}"; then
  echo "Installing Godot ${GODOT_VERSION}..."
  TMP_ZIP="$(mktemp /tmp/godot-XXXXXX.zip)"
  curl -fsSL \
    "https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip" \
    -o "$TMP_ZIP"
  unzip -q -o "$TMP_ZIP" -d "$HOME/.local/bin"
  mv -f "$HOME/.local/bin/Godot_v${GODOT_VERSION}_linux.x86_64" "$GODOT_BIN"
  chmod +x "$GODOT_BIN"
  rm -f "$TMP_ZIP"
fi

# Pull Git LFS audio/image assets if inside a git repository
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git lfs install --local >/dev/null 2>&1 || true
  git lfs pull
fi

# Import Godot project assets on fresh checkouts
if [ ! -d ".godot" ]; then
  echo "Importing Godot project assets..."
  "$GODOT_BIN" --headless --import --quit
fi

echo "Environment ready:"
echo "  godot:    $("$GODOT_BIN" --version)"
echo "  gdlint:   $(gdlint --version)"
echo "  gdformat: $(gdformat --version)"
echo "  ffmpeg:   $(ffmpeg -version | head -n 1)"
