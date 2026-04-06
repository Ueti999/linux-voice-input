#!/bin/bash
# linux-voice-input uninstaller

set -e

BIN_DIR="$HOME/.local/bin"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/voice-input"
SCRIPT_NAME="voice-input"

bold()   { printf '\033[1m%s\033[0m\n' "$*"; }
green()  { printf '\033[32m✓\033[0m %s\n' "$*"; }
yellow() { printf '\033[33m⚠\033[0m %s\n' "$*"; }

bold "linux-voice-input uninstaller"
echo

# ---------- スクリプト削除 ----------
if [ -f "$BIN_DIR/$SCRIPT_NAME" ]; then
  rm -f "$BIN_DIR/$SCRIPT_NAME"
  green "Removed $BIN_DIR/$SCRIPT_NAME"
else
  yellow "Script not found at $BIN_DIR/$SCRIPT_NAME"
fi

# ---------- 設定ファイル ----------
if [ -d "$CONFIG_DIR" ]; then
  printf "Remove config directory %s (contains your API key)? [y/N] " "$CONFIG_DIR"
  read -r ANSWER
  case "$ANSWER" in
    y|Y|yes|YES)
      rm -rf "$CONFIG_DIR"
      green "Removed $CONFIG_DIR"
      ;;
    *)
      yellow "Kept $CONFIG_DIR"
      ;;
  esac
fi

# ---------- GNOME ショートカット解除 ----------
if command -v gsettings >/dev/null 2>&1 && pgrep -x gnome-shell >/dev/null 2>&1; then
  KEYBASE="org.gnome.settings-daemon.plugins.media-keys"
  KEYPATH="/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/voice-input/"

  EXISTING=$(gsettings get "$KEYBASE" custom-keybindings 2>/dev/null || echo "@as []")
  case "$EXISTING" in
    *"$KEYPATH"*)
      NEW=$(echo "$EXISTING" | sed "s|, *'$KEYPATH'||; s|'$KEYPATH', *||; s|'$KEYPATH'||")
      gsettings set "$KEYBASE" custom-keybindings "$NEW"
      gsettings reset "$KEYBASE.custom-keybinding:$KEYPATH" name 2>/dev/null || true
      gsettings reset "$KEYBASE.custom-keybinding:$KEYPATH" command 2>/dev/null || true
      gsettings reset "$KEYBASE.custom-keybinding:$KEYPATH" binding 2>/dev/null || true
      green "Removed GNOME shortcut binding"
      ;;
    *)
      yellow "No GNOME shortcut binding to remove"
      ;;
  esac
fi

echo
bold "Uninstall complete."
echo "  Note: system packages (xdotool, jq, etc.) are not removed automatically."
echo "  Run 'sudo apt remove xdotool xclip' if you want them gone."
