#!/bin/bash
# linux-voice-input installer
#
# Usage:
#   ./install.sh                    # interactive
#   ./install.sh --no-shortcut      # skip GNOME shortcut binding
#   ./install.sh --shortcut "<Super>v"  # use a different keybind
#
# Curl one-liner:
#   curl -fsSL https://raw.githubusercontent.com/Ueti999/linux-voice-input/main/install.sh | bash

set -e

REPO_URL="https://github.com/Ueti999/linux-voice-input"
SCRIPT_NAME="voice-input"
BIN_DIR="$HOME/.local/bin"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/voice-input"
CONFIG_FILE="$CONFIG_DIR/config.env"
SHORTCUT_BINDING="<Super>v"
SKIP_SHORTCUT=0

# ---------- 引数パース ----------
while [ $# -gt 0 ]; do
  case "$1" in
    --no-shortcut)  SKIP_SHORTCUT=1 ;;
    --shortcut)     SHORTCUT_BINDING="$2"; shift ;;
    -h|--help)
      sed -n '2,10p' "$0"
      exit 0
      ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
  shift
done

bold()  { printf '\033[1m%s\033[0m\n' "$*"; }
green() { printf '\033[32m✓\033[0m %s\n' "$*"; }
yellow() { printf '\033[33m⚠\033[0m %s\n' "$*"; }
red()   { printf '\033[31m✗\033[0m %s\n' "$*"; }

bold "linux-voice-input installer"
echo

# ---------- OS チェック ----------
if ! command -v apt >/dev/null 2>&1; then
  red "This installer currently supports Debian/Ubuntu only (apt not found)."
  echo "  Manual install: copy ./voice-input to $BIN_DIR/ and install dependencies yourself."
  exit 1
fi

# ---------- 依存パッケージのインストール ----------
DEPS=(alsa-utils curl jq libnotify-bin)
SESSION_TYPE="${XDG_SESSION_TYPE:-x11}"
if [ "$SESSION_TYPE" = "wayland" ]; then
  DEPS+=(wtype wl-clipboard)
else
  DEPS+=(xdotool xclip)
fi

bold "Step 1/4: Installing system packages"
echo "  Packages: ${DEPS[*]}"
echo "  (You may be prompted for your sudo password)"
sudo apt-get update -qq
sudo apt-get install -y "${DEPS[@]}"
green "Dependencies installed"
echo

# ---------- スクリプト配置 ----------
bold "Step 2/4: Installing voice-input script to $BIN_DIR"
mkdir -p "$BIN_DIR"

# このインストーラと同じディレクトリの voice-input を使う
SOURCE_SCRIPT="$(dirname "$(readlink -f "$0")")/$SCRIPT_NAME"
if [ ! -f "$SOURCE_SCRIPT" ]; then
  red "Source script not found at $SOURCE_SCRIPT"
  echo "  If you're running install.sh via curl, clone the repo instead:"
  echo "    git clone $REPO_URL && cd linux-voice-input && ./install.sh"
  exit 1
fi

cp "$SOURCE_SCRIPT" "$BIN_DIR/$SCRIPT_NAME"
chmod +x "$BIN_DIR/$SCRIPT_NAME"
green "Installed: $BIN_DIR/$SCRIPT_NAME"

# PATH チェック
case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) yellow "$BIN_DIR is not in your PATH. Add this to your shell rc:"
     echo '    export PATH="$HOME/.local/bin:$PATH"' ;;
esac
echo

# ---------- API キー設定 ----------
bold "Step 3/4: OpenAI API key configuration"
mkdir -p "$CONFIG_DIR"

if [ -f "$CONFIG_FILE" ] && grep -q "^OPENAI_API_KEY=" "$CONFIG_FILE"; then
  green "Existing config found at $CONFIG_FILE (skipping)"
else
  echo "  We'll save the key to $CONFIG_FILE (chmod 600)."
  printf "  Enter your OpenAI API key (or press Enter to skip and edit later): "
  read -r API_KEY
  {
    echo "# linux-voice-input config"
    echo "# Get an API key from https://platform.openai.com/api-keys"
    if [ -n "$API_KEY" ]; then
      echo "OPENAI_API_KEY=$API_KEY"
    else
      echo "OPENAI_API_KEY="
    fi
    echo ""
    echo "# Whisper transcription language (e.g. en, ja). Empty = auto-detect."
    echo "VOICE_INPUT_LANGUAGE="
    echo ""
    echo "# Whisper model"
    echo "VOICE_INPUT_MODEL=whisper-1"
  } > "$CONFIG_FILE"
  chmod 600 "$CONFIG_FILE"
  if [ -n "$API_KEY" ]; then
    green "API key saved to $CONFIG_FILE"
  else
    yellow "Skipped — edit $CONFIG_FILE later to add your key"
  fi
fi
echo

# ---------- GNOME ショートカット設定 ----------
bold "Step 4/4: Global hotkey binding"
if [ "$SKIP_SHORTCUT" -eq 1 ]; then
  yellow "Skipped (--no-shortcut)"
elif ! command -v gsettings >/dev/null 2>&1; then
  yellow "gsettings not found — bind the hotkey manually:"
  echo "    Settings → Keyboard → Custom Shortcuts → +"
  echo "      Name:     Voice Input"
  echo "      Command:  $BIN_DIR/$SCRIPT_NAME"
  echo "      Shortcut: Super+V (do NOT use Ctrl+V — it breaks paste)"
elif ! pgrep -x gnome-shell >/dev/null 2>&1; then
  yellow "GNOME not detected — bind the hotkey manually for your DE."
  echo "    Command: $BIN_DIR/$SCRIPT_NAME"
else
  KEYBASE="org.gnome.settings-daemon.plugins.media-keys"
  KEYPATH="/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/voice-input/"

  EXISTING=$(gsettings get "$KEYBASE" custom-keybindings 2>/dev/null || echo "@as []")
  case "$EXISTING" in
    *"$KEYPATH"*) ;; # 既に登録済み
    "@as []"|"[]")
      gsettings set "$KEYBASE" custom-keybindings "['$KEYPATH']"
      ;;
    *)
      NEW=$(echo "$EXISTING" | sed "s/]$/, '$KEYPATH']/")
      gsettings set "$KEYBASE" custom-keybindings "$NEW"
      ;;
  esac

  gsettings set "$KEYBASE.custom-keybinding:$KEYPATH" name "Voice Input"
  gsettings set "$KEYBASE.custom-keybinding:$KEYPATH" command "$BIN_DIR/$SCRIPT_NAME"
  gsettings set "$KEYBASE.custom-keybinding:$KEYPATH" binding "$SHORTCUT_BINDING"

  green "GNOME shortcut bound: $SHORTCUT_BINDING → $BIN_DIR/$SCRIPT_NAME"
fi
echo

bold "Done!"
echo "  Press your hotkey (default: Super+V) to start recording."
echo "  Press it again to stop, transcribe, and paste."
echo
echo "  Config: $CONFIG_FILE"
echo "  Uninstall: ./uninstall.sh"
