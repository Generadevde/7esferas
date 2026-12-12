#!/bin/bash
# uso: ferramentas/foto.sh <roteiro> [pasta_saida] [segundos_max]
# Roda o jogo com o roteiro de ferramentas/roteiros/<roteiro>.gd e salva as fotos.
cd "$(dirname "$0")/.."
SAIDA="${2:-/tmp/fotos/$1}"
MAX="${3:-300}"
mkdir -p "$SAIDA"
FOTO_ROTEIRO="$1" FOTO_SAIDA="$SAIDA" LIBGL_ALWAYS_SOFTWARE=1 timeout "$MAX" xvfb-run -a -s "-screen 0 1366x768x24" \
  godot --path . --rendering-driver opengl3 --resolution 1366x768 2>&1 \
  | grep -vE "V-Sync|^Godot Engine|^OpenGL|^$|Vulkan" | head -80
ls "$SAIDA"
