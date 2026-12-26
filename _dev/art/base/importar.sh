#!/bin/bash
# Importa en Godot las imágenes de la base, con mipmaps para que se vean limpias a cualquier tamaño.
# Uno cada vez: si otro proceso está importando, espera.
cd "$(dirname "$0")/../../.."
GODOT="/c/Program Files (x86)/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"
CERROJO="${TEMP:-/tmp}/tropas-import.lock"
until mkdir "$CERROJO" 2>/dev/null; do sleep 1; done
trap 'rmdir "$CERROJO"' EXIT
importar() { timeout 100 "$GODOT" --headless --path . --import </dev/null 2>&1 | grep -E "ERROR|Parse Error" ; }
# Una importación fallida no se repite sola: se olvida para que vuelva a intentarlo
for f in $(grep -l '^valid=false' Assets/CommandCenter/*.import 2>/dev/null); do
	sed -i '/^valid=false/d' "$f"; rm -f ".godot/imported/$(basename "${f%.import}")"-*
done
nuevas=0
for f in Assets/CommandCenter/*.png; do [ -f "$f.import" ] || nuevas=1; done
[ $nuevas = 1 ] && importar
sed -i 's/^mipmaps\/generate=false/mipmaps\/generate=true/' Assets/CommandCenter/*.png.import
importar
echo "importado"
