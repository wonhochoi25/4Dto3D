#!/bin/zsh
SHOWCASE_PROJECT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
SHOWCASE_GODOT_BIN="${GODOT_BIN:-$HOME/Applications/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$SHOWCASE_GODOT_BIN" ]]; then
  SHOWCASE_GODOT_BIN="/Applications/Godot.app/Contents/MacOS/Godot"
fi
if [[ ! -x "$SHOWCASE_GODOT_BIN" ]]; then
  print 'Open project.godot, select game/showcase/presentation_relay.tscn, and press F6.'
  exit 1
fi
exec "$SHOWCASE_GODOT_BIN" --path "$SHOWCASE_PROJECT_DIR" --rendering-method gl_compatibility --windowed --resolution 1440x900 res://game/showcase/presentation_relay.tscn "$@"
