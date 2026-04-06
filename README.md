# linux-voice-input

Global push-to-talk voice input for Linux, powered by OpenAI Whisper.

Press a hotkey, speak, press the hotkey again — the transcription is typed into whatever window has focus. Works in terminals, browsers, editors, chat apps, and AI tools like Claude Code.

```
[ Super+V ]  →  🎙 recording
   speak...
[ Super+V ]  →  Whisper transcribes  →  text typed into focused window
```

---

## Why

macOS and Windows have built-in dictation that works system-wide. Linux doesn't. This is a tiny shell script that fills the gap using `arecord` for capture, OpenAI Whisper for transcription, and `xdotool` (X11) or `wtype` (Wayland) to inject the text.

No daemon, no GUI, ~150 lines of bash, ~$0.0005 per query.

## Requirements

- Linux with X11 (default Ubuntu/Debian) or Wayland
- An OpenAI API key — [get one here](https://platform.openai.com/api-keys)
- A microphone

## Install

### Quick install (Debian / Ubuntu)

```bash
git clone https://github.com/Ueti999/linux-voice-input.git
cd linux-voice-input
./install.sh
```

The installer will:

1. Install required apt packages (`alsa-utils`, `xdotool`, `xclip`, `jq`, `libnotify-bin`)
2. Copy `voice-input` to `~/.local/bin/`
3. Prompt for your OpenAI API key and save it to `~/.config/voice-input/config.env` (chmod 600)
4. Bind `Super+V` as a global GNOME hotkey via `gsettings`

### Manual install

```bash
sudo apt install alsa-utils xdotool xclip jq libnotify-bin
cp voice-input ~/.local/bin/
chmod +x ~/.local/bin/voice-input
mkdir -p ~/.config/voice-input
cp config.env.example ~/.config/voice-input/config.env
chmod 600 ~/.config/voice-input/config.env
# Edit the config to add your OPENAI_API_KEY
$EDITOR ~/.config/voice-input/config.env
```

Then bind a hotkey to `~/.local/bin/voice-input` in your DE's keyboard settings.

## Usage

1. Click into any text field — terminal, browser address bar, chat box, anywhere
2. Press **Super+V** → "🎙 Recording..." notification
3. Speak
4. Press **Super+V** again → "Transcribing..." → text appears in the focused window

## Configuration

`~/.config/voice-input/config.env`:

| Variable | Default | Description |
|---|---|---|
| `OPENAI_API_KEY` | *(required)* | Your OpenAI API key |
| `VOICE_INPUT_LANGUAGE` | *(empty = auto)* | Pin transcription language: `en`, `ja`, etc. |
| `VOICE_INPUT_MODEL` | `whisper-1` | Whisper model |
| `VOICE_INPUT_AUDIO_FORMAT` | `cd` | `arecord -f` value (`cd` or `dat`) |

## Cost

OpenAI Whisper API is **$0.006 / minute**. Typical 5-second voice input ≈ **$0.0005**.
At 100 queries/day that's roughly $0.05/day.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| No "Recording..." notification when pressing the hotkey | Hotkey not bound, or bound to a different command | Re-run `./install.sh` or check `Settings → Keyboard → Custom Shortcuts` |
| "No audio captured" | Wrong default microphone or muted | Run `arecord -l` to list devices, check sound settings |
| "Transcription failed: invalid_api_key" | Bad/missing API key | Check `~/.config/voice-input/config.env` |
| Recording starts but pressing hotkey again does nothing | First invocation died (rare) | Delete the stale file: `rm /tmp/voice-input.pid` (or `$XDG_RUNTIME_DIR/voice-input.pid`) |
| Text appears as gibberish | Mic picked up only noise | Speak louder, or pin the language with `VOICE_INPUT_LANGUAGE=en` |
| Wayland: text doesn't appear | `wtype` not installed | `sudo apt install wtype` (or use `ydotool`) |

### Don't bind to `Ctrl+V`

GNOME custom shortcuts override system-wide. Binding `Ctrl+V` will break paste in every GUI app. Stick to `Super+V`, `Ctrl+Alt+V`, or another free combo.

## Uninstall

```bash
./uninstall.sh
```

This removes the script, optionally the config (asks for confirmation), and the GNOME shortcut binding. System packages are kept.

## Architecture

```
[ hotkey press ]
       │
       ▼
┌──────────────────┐
│  voice-input     │ ◄── ~/.config/voice-input/config.env
│  (bash script)   │
└────────┬─────────┘
         │ first invocation:
         │   setsid arecord → /tmp/voice-input.wav
         │   write PID to /tmp/voice-input.pid
         │
         │ second invocation:
         │   read PID, SIGINT arecord
         │   curl → OpenAI Whisper API
         │   xdotool type / wtype → focused window
         ▼
   [ text in window ]
```

## Acknowledgements

Built while wiring up a voice loop for [Claude Code](https://claude.com/claude-code), but works with anything.

## License

MIT — see [LICENSE](LICENSE).
