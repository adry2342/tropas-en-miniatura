# Para `source`: las pruebas con ventana se abren en el segundo monitor y con ajustes propios, sin tocar los de la
# persona ni taparle el monitor principal. Uso: source _dev/checks/pantalla.sh; "$GODOT" "${OTRO_MONITOR[@]}" --path . …
GODOT="/c/Program Files (x86)/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"
OTRO_MONITOR=(--screen 1 --windowed)
export APPDATA="$(cygpath -w "${TEMP:-/tmp}")\\tropas-pruebas"
_ajustes="$(cygpath "$APPDATA")/Godot/app_userdata/Tropas en miniatura"
mkdir -p "$_ajustes"
printf '[video]\nwindow_mode=0\nresolution=Vector2i(1280, 720)\nmonitor=1\nvsync_mode=0\n[audio]\nmaster_volume=0\n' > "$_ajustes/settings.cfg"
# Sin segundo monitor (apagado, sesión bloqueada) la ventana acabaría en el principal: mejor no abrirla.
_monitores=$(powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.Screen]::AllScreens.Count" | tr -d '\r')
if [ "${_monitores:-0}" -lt 2 ]; then
	echo "pantalla.sh: solo hay ${_monitores:-0} monitor(es); las pruebas con ventana irán sin ella" >&2
	OTRO_MONITOR=(--headless)
fi
# Godot no debe importar las capturas: ocuparían el doble.
mkdir -p _dev/shots && touch _dev/shots/.gdignore
