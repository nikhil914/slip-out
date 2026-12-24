#!/usr/bin/env bash
# Prints draw calls and primitives for three board states. Usage: tools/perf.sh [high|balanced|saver]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
case "${1:-high}" in
  high) export GRAPHICS=1 ;;
  balanced) export GRAPHICS=2 ;;
  saver) export GRAPHICS=3 ;;
  *) echo "Usage: tools/perf.sh [high|balanced|saver]" >&2; exit 1 ;;
esac
cp tools/perf.gd _perf.gd
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://_perf.gd" id="1"]\n\n[node name="Perf" type="Node"]\nscript = ExtResource("1")\n' > _perf.tscn
timeout 180 xvfb-run -a -s "-screen 0 1080x1920x24" "$GODOT" --path . --rendering-driver opengl3 --fixed-fps 60 --resolution 540x960 res://_perf.tscn 2>&1 | grep -E "^PERF|SCRIPT ERROR" || true
rm -f _perf.*
