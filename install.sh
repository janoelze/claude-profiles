#!/bin/sh
# Installs claude-profiles to ~/.local/bin.
#   curl -fsSL https://raw.githubusercontent.com/janoelze/claude-profiles/main/install.sh | sh
set -e

SRC="https://raw.githubusercontent.com/janoelze/claude-profiles/main/claude-profiles"
DEST_DIR="${CLAUDE_PROFILES_INSTALL_DIR:-$HOME/.local/bin}"
DEST="$DEST_DIR/claude-profiles"

mkdir -p "$DEST_DIR"
curl -fsSL "$SRC" -o "$DEST"
chmod +x "$DEST"
echo "installed $DEST"

case ":$PATH:" in
  *":$DEST_DIR:"*) ;;
  *) echo "note: $DEST_DIR is not on your PATH; add this to your shell rc:"
     echo "  export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac
