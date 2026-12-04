#!/usr/bin/env bash
# Lance generate.py : venv s'il existe, sinon python3 système.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VENV="${VENV:-$HOME/bd2c/tp2/.venv}"
if [ -x "$VENV/bin/python" ]; then
  PY="$VENV/bin/python"
else
  PY="python3"
fi
"$PY" "$ROOT/generate.py"
