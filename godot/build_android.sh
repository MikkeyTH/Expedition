#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
GODOT=${GODOT:-godot}
mkdir -p build
"$GODOT" --headless --path . --editor --import --quit
"$GODOT" --headless --path . --export-debug Android build/Shadows-Hero.apk
