#!/usr/bin/env bash
# Usage: tools/shot.sh <out.png> <level> [x,y|waitN ...]
set -euo pipefail
out=$(realpath -m "$1"); shift
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
cp tools/shot.gd _shot.gd
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://_shot.gd" id="1"]\n\n[node name="Shot" type="Node"]\nscript = ExtResource("1")\n' > _shot.tscn
timeout 120 xvfb-run -a -s "-screen 0 1080x1920x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 540x960 res://_shot.tscn -- "$out" "$@" 2>&1 | grep -E "ERROR|WARN" | grep -v -E "V-Sync|audio drivers|status < 0" || true
rm -f _shot.*
