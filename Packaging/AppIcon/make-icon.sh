#!/usr/bin/env bash
# AppIcon-1024.png 와 AppIcon.icns 를 다시 만든다.
set -euo pipefail
cd "$(dirname "$0")"

swift make-icon.swift AppIcon-1024.png

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
set_dir="$tmp/AppIcon.iconset"
mkdir -p "$set_dir"

for s in 16 32 128 256 512; do
  sips -z $s $s AppIcon-1024.png --out "$set_dir/icon_${s}x${s}.png" >/dev/null
  d=$((s * 2))
  sips -z $d $d AppIcon-1024.png --out "$set_dir/icon_${s}x${s}@2x.png" >/dev/null
done

iconutil -c icns "$set_dir" -o AppIcon.icns
echo "wrote $(pwd)/AppIcon.icns"
