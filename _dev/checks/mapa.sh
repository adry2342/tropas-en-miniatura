# Captura un mapa de combate: bash _dev/checks/mapa.sh --mapa=pradera --turno=0 --corto
cd "$(dirname "$0")/../.."
timeout 60 "/c/Program Files (x86)/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe" --path . res://_dev/checks/field_art.tscn -- "$@" </dev/null 2>&1 | grep -vE "^Godot|^D3D12|godot_ai|^$|Generando|Restaurando|guardadas"
