#!/usr/bin/env bash
# Construit une ISO NoCloud (cidata) par VM dans output/<vm>/seed.iso.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${OUT:-$ROOT/output}"
shopt -s nullglob
found=0

for d in "$OUT"/*/; do
  [ -f "$d/user-data" ] || continue
  found=1
  vm="$(basename "$d")"
  iso="$d/seed.iso"
  files=("$d/user-data" "$d/meta-data")
  if [ -f "$d/network-config" ]; then
    files+=("$d/network-config")
  fi
  echo "== $vm -> $iso"
  genisoimage -quiet -output "$iso" -volid cidata -joliet -rock "${files[@]}"
  ls -lh "$iso"
done

[ "$found" -eq 1 ] || { echo "Aucune VM dans $OUT (lance scripts/generate.sh)" >&2; exit 1; }
