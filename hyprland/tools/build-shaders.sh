#!/usr/bin/env bash
# Biên dịch shader của Quickshell (quickshell/shaders/*.frag → *.frag.qsb). File .qsb được commit
# sẵn, nên chỉ cần chạy lại khi sửa shader. Cần qsb (gói qt6-qtshadertools).
set -euo pipefail
dir="$(cd "$(dirname "$0")/../quickshell/shaders" && pwd)"
qsb=$(command -v qsb || echo /usr/lib64/qt6/bin/qsb)
for f in "$dir"/*.frag; do
  "$qsb" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$f.qsb" "$f"
  echo "✓ ${f##*/}.qsb"
done
