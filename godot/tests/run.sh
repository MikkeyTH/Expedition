#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
node web/tests/smoke.cjs
log=$(mktemp)
trap 'rm -f "$log"' EXIT
"${GODOT:-godot}" --headless --path godot --script res://tests/smoke.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR|^ERROR:' "$log"; then
    exit 1
fi
