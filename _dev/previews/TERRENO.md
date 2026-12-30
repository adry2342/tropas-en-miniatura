# C · Terreno experimental

**Problema y estado actual.** La campaña de main no tiene losas. La prueba #7 añadió variedad, pero lava, hielo y descarga inclinaron combates y mezclaron el daño de terreno con el de habilidades. GDD §14 prioriza el equilibrio y el móvil real.

**Cambio mínimo.** Ensayo en previews, sin guardado ni incorporación al catálogo. Conservar ocho dibujos, advertencia exclusiva de aliado, primer combate limpio y cuatro segundos entre contactos. Separar causas, limitar daño a jefes y reducir el control. Dificultad media por las interacciones con habilidades. Impacto potencial alto en letalidad y ritmo, nulo en producción mientras se ensaye aparte.

**Umbrales fijados antes de medir.** Comparar cada mapa con el control con las mismas 40 semillas, intercambiando lados, seis contra seis con una sola exposición inicial. Retirar o reajustar si cambia la tasa de victoria más de 5 puntos porcentuales en cualquier mapa. Comparar además al menos ocho pares de campañas automáticas con idénticos recursos y semillas. Retirar si la media de rondas alcanzadas difiere en más de una o si cambia más de una victoria neta. Cero muertes imputadas al tirador previo, veneno ambiental mortal incluso con Píldora roja, ningún aturdimiento de jefe y tope de 12 de daño por exposición de jefe. Fallar una condición basta para no avanzar. Superarlas solo habilita ampliar la muestra y probar en móvil real si la elección de casilla aporta una decisión útil. No basta para integrar.

## Diseño y reproducción

Todo el ensayo vive en `_dev/previews/`. No se modifica la campaña ni se escriben perfiles o partidas. `terrain_trial.gd` sustituye en memoria el script de la escena de tropa durante la prueba y lo restaura al salir. El control comparte el mismo código sin exposición. Para la prueba manual se abre `peligros.tscn` con F6 y se cambia de mapa con 1–8.

- Lava pasa de 12 % a 3 % en tres pulsos. Hielo pasa de 0,7 a 0,25 s y reduce el deslizamiento. Descarga pasa de 3 % y 0,8 s a 1 % y 0,25 s.
- El daño de terreno conserva al atacante previo únicamente si la víctima sobrevive. El reloj de residuos aplica ocho pulsos letales en cuatro segundos sin tocar el veneno de Píldora. La penalización de curación se aplica una sola vez. Para los jefes se limita el total antes de dividirlo entre pulsos.
- El aviso solo responde al aliado. Se recolocan los botones centrales si hay losa, se pueden consultar los efectos y se desactivan los avisos al empezar.
- `terrain_test` comprueba 4096 sorteos, distribución por zonas, ocho efectos, reactivación, inmunidades y las dos interacciones de habilidades. `terrain_ui` usa eventos de pulsación y arrastre sobre los ocho mapas, alternando escala 100 y 120.
- `terrain_squads` alterna el bando expuesto con seis pistolas idénticas por lado, casillas espejo y una única exposición del mismo integrante al empezar. La gravedad tiene el centro a 18 píxeles hacia el frente. Se reinicia la semilla para cada combate. El tope de 5400 pasos equivale a 90 s a 60 Hz. `--duelo` reduce el caso a 1 contra 1 con 12 semillas, como comprobación adicional de lava.
- `terrain_campaign` reutiliza las pantallas, combates y recompensas de `full_run`. Fija mapa, seis reclutas de nivel 5 con tres entrenamientos y especialidades de rango IV, semilla de la ruleta, cartas y posiciones enemigas por la vía de reanudación. Los dos recorridos usan los mismos recursos y no compran. Se conserva el tope de la herramienta, que fuerza al jefe en la ronda 40 si no apareció antes. El generador de combate se reinicia al empezar cada ronda. Los efectos y las habilidades pueden consumir números aleatorios distintos. Repetir semillas no garantiza fotogramas idénticos.

Desde la raíz del proyecto con Godot 4.7.2, en PowerShell, con un directorio de datos de prueba. `--fixed-fps` indica el paso de presentación, se mantiene la física del proyecto a 60 Hz.

```powershell
$env:APPDATA = Join-Path (Get-Location) '.godot/testdata'
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
godot --headless --import
godot --headless --fixed-fps 60 --quit-after 20000 _dev/previews/terrain_test.tscn
godot --headless --fixed-fps 60 --quit-after 5000 _dev/previews/terrain_ui.tscn
foreach ($mapa in 'control','pradera','nieve','desierto','volcan','bajamar','laboratorio','vacio','neon') {
    godot --headless --fixed-fps 10 --quit-after 150000 _dev/previews/terrain_squads.tscn -- $mapa
    if ($mapa -in 'control','volcan') {
        godot --headless --fixed-fps 10 --quit-after 150000 _dev/previews/terrain_squads.tscn -- $mapa --duelo
    }
}
foreach ($semilla in 1..8) {
    godot --headless --fixed-fps 30 --quit-after 150000 _dev/previews/terrain_campaign.tscn -- --semilla=$semilla --entreno=3 --rondas=40
    godot --headless --fixed-fps 30 --quit-after 150000 _dev/previews/terrain_campaign.tscn -- --semilla=$semilla --entreno=3 --rondas=40 --terreno
}
```

Solo se cuentan ejecuciones con los marcadores finales de cada prueba. Un cierre por límite sin marcador invalida la ejecución.
