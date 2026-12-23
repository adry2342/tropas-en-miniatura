# Guía de animación y vestuario

## Revisar una tropa en Godot

Abre [laboratorio.tscn](../previews/laboratorio.tscn) en Godot 4.7 y pulsa **F6**. Verás el mismo recluta en los dos bandos. La escena usa [TroopRig](../../Scripts/Troops/troop_rig.gd), la clase que anima las tropas de la partida. Se excluye de la exportación.

![Comparación en el sexto punto del ciclo](../../docs/img/laboratorio.png)

1. Elige **Carrera**, **Fusil de asalto** y **Soldado**. Baja a ¼× y pulsa Pausa. La barra recorre el ciclo completo. Usa **−1** y **+1** o las flechas izquierda y derecha para recorrer las doce referencias. Activa **Atrás** para caminar o correr en sentido inverso sin perder la orientación del arma. Espacio alterna entre pausa y reproducción.
2. Inspecciona 5 → 6 → 7 → 8 → 9 → 10 con **Articulaciones**. La pierna cercana recoge el talón bajo el muslo y la lejana sigue por detrás. Los dos perfiles deben conservar las mismas distancias. Comprueba el cierre 12 → 1.
3. Activa **Miniatura** para juzgar si se lee en combate. Alterna **Jefe** para probar el paso pesado. Prueba **Variante** con la cabeza descubierta y después con cada accesorio. También cambia la caída y la celebración.
4. Selecciona un arma y revisa disparo, recarga, granada y cambio. En cuchillo y puños, Disparo ejecuta el ataque y Recarga permanece en reposo. El visor permite estudiar la pose de explosión. El movimiento real del impacto, los proyectiles y el desprendimiento del arma se revisan en [anim_preview.tscn](../previews/anim_preview.tscn).

## Convención de producción

Usamos **articulaciones continuas con poses de referencia**. El tiempo de juego controla la fase. Las claves describen contactos, impulsos y siluetas. El motor calcula posiciones intermedias. Esta combinación permite mezclar puntería, respiración y paso manteniendo una sola colección de armas y complementos.

| Archivo | Responsabilidad |
|---|---|
| [figurine_art.gd](../../Scripts/Troops/figurine_art.gd) | Arte SVG, paletas, chaqueta, cinturón, base del pantalón, mangas, segmentos, botas, puños y granada. |
| [troop_wardrobe.gd](../../Scripts/Troops/troop_wardrobe.gd) | Selección determinista de facciones, tono, peinado y accesorio de especialidad. |
| [troop_leg.gd](../../Scripts/Troops/troop_leg.gd) | Trayectoria cíclica, apoyo, rodilla, rotación y contacto de la suela. |
| [troop_rig.gd](../../Scripts/Troops/troop_rig.gd) | Capas, anclajes, cinemática de brazos, acciones, impactos, caídas y victoria. |
| [troop.gd](../../Scripts/Troops/troop.gd) | Movimiento real, equipo activo, disparo, reloj de recarga y estados de combate. |
| [equipment_art.gd](../../Scripts/Troops/equipment_art.gd) | Arte lateral de armas para inventario y juego. Para el resto del catálogo, ver [Arte del Códice](ARTE_CODICE.md). |

### Espacios y composición

- El esqueleto trabaja en **1086 × 1448**, con el origen en el centro y la suela en `FEET_Y = 672`. El alto solicitado se divide por `SRC_H`. Se dibuja mirando a la derecha y el nodo completo se refleja para mirar a la izquierda. Un destello de daño conserva el sentido de la mirada.
- El dibujo de la cabeza usa el lienzo de **543 × 724**. `DOWN = 0.5` convierte del esqueleto al dibujo. Para una zona de impacto sobre la cabeza usa `_outfit.to_global(Vector2(271.5, 362) + punto * DOWN)`. La marca y el destino del proyectil comparten `shot_point()`. El cuello pivota en `NECK = (273,335)`. La cara compensa parte del vaivén del pecho y reacciona al apuntar y al retroceso. La coleta tiene su propio giro en `TIE = (144,212)`.
- `Root` gira desde los pies. De las caderas cuelgan la pierna lejana, la cercana y `Upper`. El pecho gira alrededor de `WAIST`. Al respirar o inclinarse, se transmite a ambas caderas el desplazamiento del cinturón. El pantalón ocupa su propia región bajo el cinturón, con el mismo color base que la pierna próxima. El borde redondeado del muslo entra en la pelvis.
- Los brazos tienen dos segmentos de 118 unidades. Los contornos de ambos van por debajo de los dos rellenos. El nodo de cada segmento se interpola junto a manga y puño. `_apply_layering` resuelve el orden para una mano, dos manos o asistencia de recarga.
- Para un retrato usa `UiKit.mount_portrait`. Para ocultación, invocación o arrastre usa `set_figure_opacity`. El grupo de composición existe solo durante la transparencia y evita que se vean las articulaciones interiores. Los retratos y las escenas animadas en `_process` prescinden de la interpolación física adicional.

### Crear una prenda, piel o accesorio

1. Dibuja la pieza en coordenadas del lienzo correspondiente con silueta simple, tinta `#271a20`, trazo redondeado de 9 unidades en la ilustración a media escala, una sombra y una luz. Trabaja con una pieza por material. El cuello, la hebilla y el pantalón deben conservar su color aunque cambie la chaqueta. Usa `Art.fist(tono)` para cada puño. El tono se aplica a la piel y la tinta permanece oscura. La granada en mano y en vuelo utiliza `Art.grenade()`.
2. Usa `Art.texture` o `Art.layer` con límites que incluyan el grosor del borde. La clave de caché debe cubrir las diferencias visuales de pieza, bando, tono y corte. Excluye el nombre y el identificador completo del recluta. La textura se rasteriza una vez, corrige el alfa de los bordes y genera mipmaps. Mantén `LINEAR_WITH_MIPMAPS` al reducir.
3. Para una especialidad, registra su ID en `ROLES` y en `headgear()`. Usa la variante recogida del pelo, con la nuca bajo el borde del casco. Una coleta visible se dibuja detrás de la cara. A cada silueta de `CUTS` le corresponde la sombra y la luz de `LOCKS` en la misma posición. Durante la carga `tuck_hair()` instala la nuca bajo el pelo suelto, que se recoge al entrar el casco. Así se conservan la cara, los ojos y el reloj de animación. Comprueba oreja, ceja, visera y gafas al parpadear. La capucha del infiltrado integra su máscara. Todas las capas de cabeza deben compartir el anclaje de `_outfit`.
4. Conserva `TroopCard.appearance_id()` como fuente de la combinación, incluidas las partidas guardadas. Separa la elección de aspecto del azar de combate. Si se añade un peinado, revisa qué combinaciones existentes cambiarían al variar el módulo. No asignes `SpecialtyData.texture` a un nuevo traje articulado. Ese campo conserva la ruta de sprite fijo para recursos externos.
5. Revisa las dos orientaciones, ambos uniformes y los seis cortes. Repite con las siete especialidades, en la tienda, en un retrato de veterano y sobre el campo. Una herramienta de dibujo externa es opcional. Lo que se comparte en Git es la fuente vectorial, sus anclajes y su prueba.

### Paso y carrera

`WALK` y `STRIDE` contienen doce claves `Vector4` cada una. Los componentes son avance, elevación del talón, inclinación de bota en radianes y empuje de rodilla. La segunda pierna se desfasa medio ciclo.

| Pista | Apoyo de cada pie | Recorrido por intervalo | Qué revisar |
|---|---|---|---|
| Marcha | 6 de 12 intervalos | 28 unidades | Una suela siempre en el suelo. La cadera sube al pasar sobre el apoyo. |
| Carrera | 4 de 12 intervalos | 45 unidades | Impulso y vuelo con recuperación del talón. La rodilla lejana queda detrás. |

Mezcla ambas pistas con el mismo peso que emplea `Leg.travel()`. El viaje por vuelta es doce veces el recorrido por intervalo, ajustado por amplitud, tamaño y peso del jefe. Al retroceder se invierte el avance de fase. Para cambiar el paso, ajusta las claves y `WALK_STEP` o `RUN_STEP` conjuntamente. Verifica los apoyos y la cadencia con ambos tamaños.

La fase es continua y cíclica. La rodilla se calcula a partir de cadera y tobillo. La pista lejana va retrasada y su rodilla tiene un límite suave. La cercana acorta el retroceso al recoger el talón. La rotación de la bota descuenta el punto más bajo del tacón o la puntera. El apoyo queda fijo a velocidades ordinarias y se limita la cadencia en los extremos.

### Revisar hombros, codos y manos

La complexión normal, atlética o musculosa depende de `build_of(identity)` en `troop_wardrobe.gd`. Usa las identidades 4800, 6975 y 6729 para inspeccionar las tres, respectivamente. El perfil visual se reconstruye a partir de la apariencia, sin guardar un campo nuevo ni cambiar las estadísticas. Ajusta la silueta y el ancho de la manga en `figurine_art.gd` mediante `BUILDS`. Conserva las longitudes de ambos huesos. Los pivotes `SH_FRONT` y `SH_BACK` también intervienen en el alcance del arma.

Cada pivote se coloca respecto al borde visible de la chaqueta a su altura. Ambos deben entrar en el pecho una distancia parecida y la copa de la manga debe cubrir la esquina del hombro. Compara la distancia al borde, porque el pecho de tres cuartos no está centrado en el origen. `rig_motion` comprueba las dos medidas. Si mueves un pivote, traslada lo mismo `FIST_FRONT` o `FIST_BACK` para conservar el codo en reposo y reparte el cambio en `HANDOFF`. Revisa también `hold` y las poses absolutas de `_reload_pose`. Si el puño delantero de un arma a dos manos queda demasiado cerca del hombro, el codo salta al apuntar hacia arriba con el retroceso.

1. Compara los mismos identificadores de apariencia antes y después, a tamaño de batalla y en primer plano. Empieza sin arma y con el torso de tres cuartos. En ambos equipos se debe distinguir el borde de la manga del cuello y del bolsillo. Comprueba también un uniforme sin galones.
2. Observa los dos extremos del balanceo en carrera y el momento en que el antebrazo vuelve sobre el bíceps. El contorno exterior debe ser continuo. No debe verse el fondo por el codo ni una raya transversal en la articulación.
3. Revisa una pistola con brazo libre, un fusil con dos apoyos y las recargas con cambio de apoyo. El grosor del brazo no debe modificar la posición del puño. Para generar hojas de poses usa `_dev/checks/weapon_poses.tscn` con `-- --capture` y `_dev/checks/rig_motion.tscn` con `-- --capturas`. Inspecciona también las caídas y las celebraciones.
4. Si aparece una separación, compara el agarre del arma con el centro del puño y verifica que manga y brazo compartan el movimiento del hombro. Evita tapar un hueco agrandando la manga o desplazando la mano por arma.

### Añadir un arma o una recarga

1. Define el recurso y el dibujo en `equipment_art.gd`. En `WEAPON_RIG` indica la empuñadura `grip`, la salida `muzzle` y, si hay dos manos, `support` en píxeles **del dibujo del arma**. `hold` se expresa en el espacio del pecho. `kick` contiene desplazamiento, ángulo y duración del retroceso. `TEX_K` convierte las distancias del dibujo una sola vez.
2. La pose del arma determina los agarres. `_fit_grips` busca una posición alcanzable por ambos brazos. `_lock` y `_solve_arms` colocan puños y codos. Un cargador se dibuja aparte en `MAGAZINE`, en las coordenadas del arma. `texture(id, true)` devuelve el arma sin él y `_swap_magazine` lleva el vacío al suelo y trae otro del cinturón. Para una pieza que se desliza sin salir, como el guardamanos de la escopeta, define `slide` y dibuja su desplazamiento en `ReloadProps`. Al ocultarse o cambiar de arma se restaura la textura entera.
3. Programa los gestos en `_reload_pose(u)` con `u` entre 0 y 1. Usa curvas suaves y devuelve las manos al apoyo antes del disparo siguiente. La fase procede de `reload_left` y `_reload_duration`. Si la recarga coincide con el cambio, se reparte el gesto en el tiempo restante. El cambio usa el punto común `HANDOFF` y la misma duración de 0,35 s que el bloqueo del disparo. Un impacto leve conserva la recarga. Un derribo grave la interrumpe.
4. Verifica los extremos de puntería, el fogonazo en la bocacha, la mano liberada al lanzar, el cambio hacia otra familia y la interrupción al morir. Usa `muzzle_global()` y el callback de liberación de granada como orígenes reales del proyectil. Los tiempos de daño y la munición pertenecen a la simulación.

| Equipo | Acción que hay que ver |
|---|---|
| Pistola | Disparo a una mano. El cargador vacío cae y la otra mano sube uno nuevo. |
| Subfusil y fusil de asalto | Extracción, caída del cargador vacío, viaje al cinturón e inserción del lleno. |
| Ametralladora | Cambio de caja y subida de la cinta bala a bala. Al disparar expulsa una vaina. |
| Escopeta | Dos gestos de introducción de cartucho y bombeo, que expulsa el gastado. |
| Rifle de francotirador | Cerrojo, expulsión y vuelta a la mira. |
| Bazuca | Adelantar el tubo, sostener el peso y servir la recámara trasera. |
| Lanzagranadas | Caen los cartuchos usados y el tambor gira mientras se llena. |
| Cuchillo y puños | Preparación, extensión y recuperación sin cargador. Los puños son temporales. |

Las piezas sueltas están en `PARTS`. El esqueleto emite `part_dropped` y [spent_parts.gd](../../Scripts/Troops/spent_parts.gd) las dibuja todas en un solo nodo, con un tope de 90 y borrado a los 4,7 s. Son decorativas. `_eject_once` suelta cada pieza una vez por recarga. Para comparar tiras usa `reload_sheet.tscn -- --salida=antes` y `--salida=despues` (también `--jefe` e `--izquierda`); se guardan en `_dev/shots/recargas/`.

### Caídas, celebraciones y transiciones

- `play_death` conserva la pose de piernas, torso y brazos al soltar el arma. `FALLS` define doce trayectorias. Cada clave describe desplazamiento, descenso y ángulos de pelvis y pecho en grados. Las seis zonas de impacto modifican la reacción. Una tropa ya tumbada se asienta en el suelo sin un segundo giro. La explosión mezcla la pose previa con el repliegue y la recuperación. El salto recoge ambas piernas.
- `start_cheer` libera las manos. `cheer` reproduce seis celebraciones y seis salidas. La sombra de celebración sigue la proyección del centro de la figura y pierde intensidad al elevarse. Las cuerdas siguen el puño y el equilibrio invertido usa el casco como apoyo. Prueba también con el vencedor orientado hacia un rival que quedaba detrás.
- [intro.gd](../../Scripts/UI/intro.gd) monta al recluta en siete tiempos condicionados por la carga. Las botas siguen a los tobillos, el chaleco al tronco y casco y gafas a la cabeza. El arma usa `swap_weapon`. La imagen del fundido se adapta a la ventana. Al cerrar antes de tiempo se recoge la solicitud en segundo plano.
- [camp_entry.gd](../../Scripts/UI/camp_entry.gd) mueve al guía hacia la tienda. Las pisadas se calculan desde el tobillo de apoyo. El último paso se eleva sobre el tablón y cambia de luz al cruzar el umbral. El primer plano se adapta a la ventana. El decorado está en `Assets/Frontline/camp.svg` y `flap.svg`. En la puerta se ve la mesa del Centro de mando. La cámara recalcula su encuadre si cambia la ventana. Las pistas y efectos siguen reservados para el futuro en [AUDIO.md](AUDIO.md).

## Escenario y efectos

- En [el menú](../../Scripts/UI/frontline.gd), `CanvasLayer` encuadra la pelea con escala uniforme. Los límites, soldados y proyectiles usan 1152 × 648 lógicos. Solo se adapta el paisaje al espacio sobrante. Comprueba los doce puntos de aparición con ventana normal, alta y panorámica.
- [Los mapas](../../Scripts/Battle/Biomes/biome.gd) heredan de `Biome`: pintan cielo, horizonte, suelo en perspectiva, motas y luz, y guardan en caché lo estático. Cada mapa es un archivo de `Scripts/Battle/Biomes/`. Lo que se mueve va en capas aparte y respeta la pausa. No pongas bultos dentro de `Biome.FLOOR`. Comprueba los dos turnos con `mapa.sh` y el coste con `maps_sheet`.
- Las ilustraciones de las armas se componen con `ART` y `FINISH`. El fogonazo se rasteriza una vez. En [bullet.gd](../../Scripts/Battle/bullet.gd) cada cohete deja una única estela con puntos espaciados por distancia. Las balas estabilizan el dibujo cuando la cola alcanza la longitud máxima y recuperan el fundido si se desvían.
- Las piezas de los efectos están en [fx_art.gd](../../Scripts/Battle/fx_art.gd). Cada SVG se rasteriza una vez con `FxArt.warm()` al entrar en batalla. `voluta` y `disco` son blancos y se tiñen al dibujar. `FxArt.puffs` pinta primero todos los contornos y después las volutas, así el humo tiene un solo borde. El humo se encoge en vez de volverse transparente: no hay capas superpuestas ni `CanvasGroup`.
- [La explosión](../../Scripts/Battle/fx_explosion.gd) sigue la rampa `HEAT`, de blanco a naranja, rojo y humo gris. El fuego va detrás de las tropas; el fogonazo, las brasas y los cascotes, delante. Los efectos usan su propio `RandomNumberGenerator` para no alterar el azar del combate.
- Lo que queda en el suelo (vainas, cargadores, minas, cables y la mancha de las explosiones) usa `FxArt.GROUND_Z`, por debajo de las bajas (−2) y de las tropas (0). Una pieza en caída pasa por delante solo hasta su primer bote. `FxArt.bake(id, medidas, cuerpo)` rasteriza y guarda cualquier SVG con el contorno común.
- [La barricada](../../Scripts/Battle/sandbag_wall.gd) dibuja las hileras de `ROWS` según `sandbags`. Es hija de la tropa y va justo después del esqueleto. Al desmontarse conserva el punto del suelo donde estaba.

## Pruebas que se pueden repetir

Desde la raíz, sustituye `godot` por el ejecutable de Godot 4.7.2. Una importación limpia necesita las plantillas solo para exportar.

```sh
godot --headless --import
godot --headless --fixed-fps 60 res://_dev/checks/rig_motion.tscn
godot --headless --fixed-fps 60 res://_dev/checks/weapon_poses.tscn
godot --headless --fixed-fps 60 res://_dev/checks/opening.tscn
godot --headless --fixed-fps 60 res://_dev/checks/trap_probe.tscn
godot --fixed-fps 60 res://_dev/checks/rig_motion.tscn -- --capturas
godot --fixed-fps 60 res://_dev/checks/weapon_poses.tscn -- --capture
godot --fixed-fps 60 res://_dev/checks/shoulders.tscn -- --salida=despues
godot --fixed-fps 60 res://_dev/checks/fx_sheet.tscn -- --salida=despues
godot --fixed-fps 60 res://_dev/checks/figure_fade.tscn
godot --fixed-fps 60 res://_dev/checks/battle_tutorial.tscn -- --salida=despues
godot --fixed-fps 60 res://_dev/checks/opening.tscn -- --capturas --qhd
godot --rendering-method gl_compatibility --fixed-fps 60 res://_dev/checks/opening.tscn -- --capturas --resize
godot --fixed-fps 60 res://_dev/checks/opening.tscn -- --capturas --wide
godot --fixed-fps 60 res://_dev/checks/opening.tscn -- --capturas --classic
godot --fixed-fps 60 res://_dev/checks/field_art.tscn -- --qhd
godot --fixed-fps 60 res://_dev/checks/field_art.tscn -- --boss
godot --rendering-method gl_compatibility --fixed-fps 60 res://_dev/checks/field_art.tscn -- --mapa=nieve --turno=1
godot --fixed-fps 60 res://_dev/previews/laboratorio.tscn -- --prueba --tiras
```

- **Esqueleto**. La prueba muestrea ambos perfiles y tamaños, marcha y carrera, continuidad de la suela, separación de rodillas y tobillos, saltos, explosiones, muertes, seis zonas, celebraciones, daño, transparencia y muerte tumbado. El umbral de separación entre centros es de 100 unidades del diseño.
- **Armas**. Las muestras a 120 Hz comprueban alcance, separación máxima de 0,05 unidades en agarres bloqueados, posición de bocacha, cambios, recarga, liberación única de granada y limpieza al interrumpir. Incluyen el desenfunde desde manos vacías.
- **Fundido**. `figure_fade` compara una tropa a medio fundir con la misma figura opaca mezclada con el fondo. Para fundir una tropa entera usa `troop.fade_to(alpha)`: `modulate` transparenta cada capa y se ve la cabeza bajo el pelo.
- **Efectos**. `fx_sheet` captura explosión, granadas, barricada, trampas y marcas en `_dev/shots/efectos/` y comprueba que la barricada queda completa, delante del soldado, y se desmonta entera. La última fila comprueba que las vainas quedan bajo una baja y bajo una tropa en pie.
- **Tutorial**. `battle_tutorial` recorre los cinco pasos con pulsaciones reales, comprueba que un clic fuera de lo iluminado no hace nada y que no se repite. `--alta` usa una ventana 4:3.
- **Hombros**. `shoulders` guarda en `_dev/shots/hombros/` las tres complexiones con cuchillo, sin armas, pistola y fusil, además de carrera, gestos, tamaño de batalla y cinco momentos de la intro. Usa `--salida=antes` y `--salida=despues` para comparar un cambio.
- **Escenas**. La prueba de apertura recorre intro, menú, botón Jugar y sala. La sonda de trampas ejecuta cuarenta combates en memoria. Las cifras de activaciones dependen de la partida. Revisa el log completo, incluidos errores de script aunque Godot devuelva código 0.
- **Mapas**. `maps_sheet` recorre los ocho en sus dos turnos y mide GPU y carga. `save_board` comprueba el barajado y las partidas del tablero antiguo.
- **Especialidades**. `specialty_ranks` comprueba en combate los cuatro rangos de cada oficio. `specialists` compara sus siluetas.
- **Inspección visual**. Las capturas se regeneran en `_dev/shots/`. Abre `carrera_0` y `carrera_1`, `vestuario`, `caidas`, `victoria`, `weapons_*`, `carga*`, `fundido`, `entrada*` y `cuartel`. Las tiras WebP contienen 48 muestras por acción para marcha, carrera, disparo, recarga, granada, cambio, caída y victoria. `field_art` coloca cuatro especialistas y captura la planificación y cinco momentos de combate en cualquier mapa, también frente al jefe. Los archivos de una misma prueba se reemplazan en cada ejecución. Revisa también una partida a velocidad real. Los ensayos de escritorio con OpenGL no certifican un dispositivo Android.

## Sombras de las figuras

Usa `Scripts/Troops/ground_shadow.gd` para el contacto con el suelo. La textura radial es compartida. Ajusta radios y densidad al tamaño de la figura. Al saltar, amplía la penumbra y reduce su opacidad. Durante la caída desplaza el apoyo hacia el torso. Evita dibujar simultáneamente la sombra normal y las de caída o celebración.

En la entrada al cuartel, `camp_entry.gd` proyecta la postura de las piernas, cadera, cabeza y arma sobre el camino. `camp_shadow.gdshader` combina esas formas antes de difuminarlas. La proyección desaparece bajo el alero y el contacto de cada bota disminuye al levantar el pie. Revisa las escenas de apertura, batalla, caídas y victoria al cambiar las proporciones del esqueleto.
