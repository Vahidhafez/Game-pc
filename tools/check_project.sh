#!/usr/bin/env bash
# Usage: tools/check_project.sh <godot-binary> [project-dir]
# Opens the project headless and fails if Godot reports script errors.
set -u

GODOT="${1:?usage: check_project.sh <godot-binary> [project-dir]}"
PROJECT="${2:-game}"
LOG="$(mktemp)"

"$GODOT" --headless --path "$PROJECT" --import >"$LOG" 2>&1 || true
"$GODOT" --headless --path "$PROJECT" --quit-after 180 >>"$LOG" 2>&1 || true

if grep -E "SCRIPT ERROR|Parse Error|Compile Error|Failed to load script" "$LOG"; then
  echo "::error::Godot reported script errors (see lines above)"
  exit 1
fi

echo "Script check passed: no script errors found."
