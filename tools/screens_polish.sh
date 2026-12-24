#!/usr/bin/env bash
# Shoots the board screenshot matrix. Usage: tools/screens_polish.sh <out dir> [name ...]
# SIZE sets the window (default 1080x1920). Names are the keys of SHOTS in screens_polish.gd.
# The time step is fixed, so mid-animation frames match between runs.
set -euo pipefail
out=$(realpath -m "$1"); shift
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
SIZE=${SIZE:-1080x1920}
timeout 600 xvfb-run -a -s "-screen 0 1080x2400x24" "$GODOT" --path . --rendering-driver opengl3 --fixed-fps 60 --resolution "$SIZE" res://tools/screens_polish.tscn -- "$out" "$@" 2>&1 \
  | grep -E "^SHOT|ERROR|WARN" | grep -v -E "V-Sync|audio drivers|status < 0|leaked at exit|still in use at exit" || true
