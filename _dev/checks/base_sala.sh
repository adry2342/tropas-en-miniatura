#!/bin/bash
# Uso: bash _dev/checks/base_sala.sh --pieza=archive   (ver base_sala.gd). Ventana mínima en el segundo monitor.
cd "$(dirname "$0")/../.."
source _dev/checks/pantalla.sh
timeout 60 "$GODOT" "${OTRO_MONITOR[@]}" --resolution 320x180 --path . res://_dev/checks/base_sala.tscn -- "$@" </dev/null 2>&1 | grep -E "ERROR|WARNING|at:|SCRIPT" | head -30
echo "listo: _dev/shots/"
