# Sonido de Tropas en miniatura

El juego se distribuye en silencio. Cada hueco es opcional y se comprueba al usarlo por primera vez. Si falta el archivo, ese momento queda en silencio.

## Criterios para las próximas pistas

Se retiró la selección anterior completa, incluidos los clics y las fanfarrias. El silencio actual es intencionado. El gestor `Audio` y los eventos siguen activos, así que se puede probar una pista aislada sin recuperar los archivos anteriores.

- **Música.** Buscar una aventura cálida y con profundidad, acorde con las tropas de juguete. Evitar melodías estridentes, demasiado infantiles o excesivamente solemnes. Reservar la mayor intensidad para los jefes.
- **Interfaz.** Usar clics suaves y breves, con pocos agudos. Probar varias pulsaciones seguidas y comprobar que el paso del cursor no resulte molesto.
- **Combate.** Mantener distinguibles disparos, explosiones y bajas. El gestor limita el combate a ocho voces simultáneas (`MAX_COMBAT_VOICES`) y aplica −9 dB a los efectos (`SFX_GAIN_DB`). Ajustar primero cada archivo y su `base_db`. Para sonidos repetidos, revisar `min_ms`, `max_voices` y `priority`.

## Añadir un sonido

1. Crea la carpeta indicada si aún no existe. Copia el archivo al proyecto con el nombre exacto de la tabla, en minúsculas. Por ejemplo, basta con `res://Assets/Audio/sfx/ui_click_02.ogg` para activar los clics.
2. Deja que Godot lo importe, reinicia la partida desde el editor y vuelve a exportar para actualizar el ejecutable. El gestor guarda en memoria qué archivos encontró durante cada ejecución.
3. Si hay que acreditar la pista, añade autor, origen y licencia a `res://Assets/Audio/LICENSES.txt` en UTF-8. Créditos muestra esta sección cuando el archivo tiene contenido.

Usa **Ogg Vorbis (.ogg)**. Para la música de fondo se recomienda estéreo, sonoridad integrada de **−16 LUFS** y un bucle sin cortes. El gestor activa el bucle salvo en victoria y derrota. Importa los efectos sin bucle y usa mono para los posicionales. Si hay varias variantes, basta con una. El gestor alterna entre las disponibles.

## Música

Todos los nombres de esta tabla son relativos a `res://Assets/Audio/music/`.

| ID | Archivo | Cuándo suena |
| --- | --- | --- |
| `intro` | `intro.ogg` | Carga inicial, mientras se equipa el soldado. |
| `menu` | `menu_command_center.ogg` | Menú principal, Centro de mando y selección del primer recluta. |
| `shop` | `shop.ogg` | Intendencia durante la planificación. Al cerrarla vuelve la música de la ronda. |
| `battle` | `battle_normal.ogg` | Mapa entre rondas, planificación y combate normal o de élite. |
| `boss` | `battle_boss.ogg` | Planificación y combate contra el Jefe de Sector. |
| `final_boss` | `battle_final_boss.ogg` | Planificación y combate contra el Jefe Final. |
| `victory` | `victory.ogg` | Celebración de la victoria. Pista corta, una sola vez. |
| `defeat` | `defeat.ogg` | Pantalla de derrota. Pista corta, una sola vez. |

## Efectos

Todos los nombres de esta tabla son relativos a `res://Assets/Audio/sfx/`. Las fanfarrias de victoria y derrota son independientes de las pistas de música del mismo nombre. Si añades ambas, sonarán juntas.

| ID | Archivos posibles | Cuándo suena |
| --- | --- | --- |
| `ui_click` | `ui_click_01.ogg`, `ui_click_02.ogg` | Pulsar un botón. |
| `ui_hover` | `ui_hover_01.ogg`, `ui_hover_02.ogg` | Pasar el cursor por un botón o una carta de mejora. |
| `ui_open` | `ui_open.ogg` | Abrir un panel, la pausa o la Intendencia. |
| `ui_close` | `ui_close.ogg` | Cerrar un panel, la pausa o la Intendencia. |
| `ui_error` | `ui_error.ogg` | Acción bloqueada, compra fallida o recursos insuficientes. |
| `shop_buy` | `shop_buy.ogg` | Comprar equipo o reclutar en la Intendencia. |
| `coin` | `coin_01.ogg`, `coin_02.ogg` | Cobrar monedas en el monedero, vender o renovar ofertas. |
| `coin_fly` | `coin_fly_01.ogg`, `coin_fly_02.ogg`, `coin_fly_03.ogg` | Cada moneda que vuela al monedero tras una baja. |
| `level_up` | `level_up.ogg` | Subir de nivel o mejorar una especialidad. |
| `card_pick` | `card_pick_01.ogg`, `card_pick_02.ogg` | Elegir un recluta inicial o una carta de mejora. |
| `codex_page` | `codex_page_01.ogg`, `codex_page_02.ogg`, `codex_page_03.ogg` | Cambiar de página en el Códice. |
| `crt_power_on` | `crt_power_on.ogg` | Encender el monitor del árbol de especialidades. |
| `roulette_tick` | `roulette_tick_01.ogg`, `roulette_tick_02.ogg` | Avance de la ruleta del jefe entre rondas. |
| `roulette_stop` | `roulette_stop.ogg` | Parada de la ruleta. |
| `troop_place` | `troop_place_01.ogg`, `troop_place_02.ogg` | Colocar una tropa durante el despliegue. |
| `troop_pickup` | `troop_pickup_01.ogg`, `troop_pickup_02.ogg` | Recoger una tropa del Ejército para arrastrarla. |
| `radar_ping` | `radar_ping.ogg` | Barrido del radar del Radioperador. |
| `battle_start` | `battle_start.ogg` | Empezar el combate. |
| `victory` | `victory.ogg` | Fanfarria al ganar una ronda. |
| `defeat` | `defeat.ogg` | Fanfarria de derrota. |
| `boss_appear` | `boss_appear.ogg` | Comenzar el combate contra cualquiera de los dos jefes. |
| `shot_pistola` | `shot_pistola_01.ogg`, `shot_pistola_02.ogg` | Disparo de pistola. |
| `shot_subfusil` | `shot_subfusil_01.ogg`, `shot_subfusil_02.ogg` | Disparo de subfusil. |
| `shot_fusil_asalto` | `shot_fusil_asalto_01.ogg`, `shot_fusil_asalto_02.ogg` | Disparo de fusil de asalto. |
| `shot_escopeta` | `shot_escopeta_01.ogg`, `shot_escopeta_02.ogg` | Disparo de escopeta. |
| `shot_ametralladora` | `shot_ametralladora_01.ogg`, `shot_ametralladora_02.ogg` | Disparo de ametralladora. |
| `shot_francotirador` | `shot_francotirador_01.ogg`, `shot_francotirador_02.ogg` | Disparo de rifle de francotirador. |
| `shot_bazuca` | `shot_bazuca_01.ogg`, `shot_bazuca_02.ogg` | Disparo de bazuca. |
| `shot_lanzagranadas` | `shot_lanzagranadas_01.ogg`, `shot_lanzagranadas_02.ogg` | Disparo de lanzagranadas. |
| `slash_cuchillo` | `slash_cuchillo_01.ogg`, `slash_cuchillo_02.ogg` | Ataque cuerpo a cuerpo. |
| `reload` | `reload_01.ogg`, `reload_02.ogg` | Recargar un arma. |
| `weapon_swap` | `weapon_swap_01.ogg`, `weapon_swap_02.ogg` | Cambiar de arma en combate o de equipo en la planificación. |
| `bullet_hit` | `bullet_hit_01.ogg`, `bullet_hit_02.ogg`, `bullet_hit_03.ogg` | Impacto de un proyectil o golpe. |
| `bullet_miss` | `bullet_miss_01.ogg`, `bullet_miss_02.ogg`, `bullet_miss_03.ogg` | Disparo fallido o esquivado. |
| `grenade_throw` | `grenade_throw_01.ogg`, `grenade_throw_02.ogg` | Lanzar una granada. |
| `explosion` | `explosion_01.ogg`, `explosion_02.ogg`, `explosion_03.ogg` | Detonación de un proyectil explosivo. |
| `troop_die` | `troop_die_01.ogg`, `troop_die_02.ogg`, `troop_die_03.ogg` | Baja de una tropa. |

Los alias `shot_fusil`, `shot_rifle_francotirador` y `shot_cuchillo` usan los archivos de `shot_fusil_asalto`, `shot_francotirador` y `slash_cuchillo`, respectivamente.

## Volumen y nombres personalizados

En **Configuración → Audio**, ajusta **General**, **Música** y **Efectos** de 0 a 100. El valor 0 silencia el canal. Al pausar, se detienen temporalmente la música y los efectos del campo de batalla. La interfaz sigue sonando.

Para ajustar un sonido concreto, cambia su `base_db` en `MUSIC_TABLE` o `SFX_TABLE` de [audio_manager.gd](../../Scripts/Autoloads/audio_manager.gd). Un valor más negativo reduce el volumen. `SFX_GAIN_DB` se suma a todos los efectos. Para usar otros nombres, edita `file` en música o `files` en efectos conservando el ID.

## Comprobaciones antes de publicar audio

- [ ] Importar los archivos nuevos y guardar en Git tanto los `.ogg` como sus `.ogg.import`. Revisar las licencias y su aparición en Créditos.
- [ ] Arrancar con una sola pista y comprobar que los demás momentos quedan en silencio sin errores. Abrir la Intendencia y cerrarla en una ronda normal y en una de jefe para comprobar que vuelve la pista correcta.
- [ ] Probar los tres volúmenes, el silencio al 0 %, la pausa y la reanudación. Reiniciar para verificar que se conservan los ajustes.
- [ ] Escuchar un combate con muchas tropas. Revisar la prioridad de las explosiones y las bajas, y evitar que música y fanfarria se dupliquen al ganar o perder.
- [ ] Repetir las pruebas en el ejecutable recién exportado. Copiar un archivo al proyecto no modifica un ejecutable anterior.
