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

## Revisión de C sobre cc37aa6

Codex, revisión de terreno en Godot 4.7.2 para Windows, sin ventana. Los 4096 sorteos dieron 2040 rondas con peligro y 1362, 1369 y 1339 losas en zona aliada, enemiga y central. Cero errores de uso, daño, habilidades y controles en las pruebas de terreno e interfaz.

| Escuadras, una exposición | Victorias del bando expuesto | Tasa | Diferencia frente al control |
|---|---:|---:|---:|
| Control | 39/80 | 48,75 % | — |
| Zarzas | 37/80 | 46,25 % | −2,50 pp |
| Hielo | 43/80 | 53,75 % | +5,00 pp |
| Arenas | 34/80 | 42,50 % | −6,25 pp |
| Lava | 39/80 | 48,75 % | 0,00 pp |
| Agua | 40/80 | 50,00 % | +1,25 pp |
| Residuos | 31/80 | 38,75 % | −10,00 pp |
| Gravedad | 42/80 | 52,50 % | +3,75 pp |
| Descarga | 37/80 | 46,25 % | −2,50 pp |

Los 720 combates de escuadra concluyeron sin empates. En duelos de lava, 11 victorias en 24 y ningún empate, frente a 11 victorias y dos empates en 24 sin peligro. No se agotó el tiempo de ningún duelo. La exposición única aísla el efecto inicial. La campaña sí permite volver a pisar la losa.

**Decisión.** Descartar esta variante para producción. Arenas y residuos incumplen el umbral. Una diferencia de cinco puntos equivale a solo cuatro victorias en 80. El límite es un filtro conservador, no una prueba estadística de causalidad o equivalencia. La muestra sirve para detectar qué probar después. No acredita rendimiento o legibilidad en teléfono real ni una mejora de las decisiones del jugador.

### Campañas automáticas

Las 16 ejecuciones finalizaron con `FULL_RUN … OK`. Se cotejaron los seis nombres en orden de despliegue de cada par. Las dos columnas indican la última ronda alcanzada y el desenlace.

| Semilla | Sin terreno | Con terreno | Losas sorteadas |
|---:|---|---|---:|
| 1 | 21, victoria | 21, victoria | 16 |
| 2 | 21, victoria | 21, victoria | 19 |
| 3 | 34, victoria | 34, derrota | 34 |
| 4 | 27, victoria | 27, victoria | 21 |
| 5 | 37, victoria | 37, victoria | 42 |
| 6 | 24, victoria | 24, victoria | 21 |
| 7 | 28, victoria | 28, victoria | 33 |
| 8 | 24, victoria | 24, victoria | 20 |

Media de 27 rondas en ambas condiciones, con 8/8 victorias de control y 7/8 con terreno. Se cumple por el margen mínimo el criterio de victorias. En la semilla 3 el control venció al jefe final con un único superviviente. Las losas sorteadas no equivalen a exposiciones. Estas campañas parten de una escuadra reforzada, con una tasa de éxito alta que limita la sensibilidad de la comparación. Harían falta más formaciones y partidas de personas antes de reconsiderar el cambio.

### Segunda muestra exploratoria, fuera de campaña

Tras registrar los fallos de arenas y residuos se repitieron únicamente esos dos casos con las mismas 40 semillas y ambos lados. La escena `terrain_half.tscn` reduce a la mitad la penalización o el daño sin alterar el ensayo original. Se invoca con los mismos argumentos que `terrain_squads.tscn` y el mapa `desierto` o `laboratorio`.

| Cambio exclusivo de la segunda muestra | Victorias | Diferencia frente al mismo control |
|---|---:|---:|
| Residuos del 8 al 4 % en 4 s | 31/80 | −10,00 pp |
| Arenas del 60 al 30 % de pérdida de movilidad en 2 s | 46/80 | +8,75 pp |

Cero empates y tiempos agotados. Tampoco se propone esta segunda variante. En arenas la diferencia cambia de signo y vuelve a superar el límite. Sería prematuro atribuir una ventaja al frenado con esta muestra. No se repitieron las campañas con esta variante, que ya falla el primer criterio.
