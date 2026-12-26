# Captura un mapa de combate (en el segundo monitor): bash _dev/checks/mapa.sh --mapa=pradera --turno=0 --corto
cd "$(dirname "$0")/../.."
source _dev/checks/pantalla.sh
timeout 60 "$GODOT" "${OTRO_MONITOR[@]}" --path . res://_dev/checks/field_art.tscn -- "$@" </dev/null 2>&1 | grep -vE "^Godot|^D3D12|godot_ai|^$|Generando|Restaurando|guardadas"
