# Tropas en miniatura — GDD vivo y estado del proyecto

> [!IMPORTANT]
> **[NORMA OBLIGATORIA DE DESARROLLO](NORMAS_DESARROLLO.md)**
>
> **Una idea nueva solo entra en producción cuando demuestra que mejora el juego y justifica su coste.** Toda propuesta, incluso la más sencilla, requiere revisión.

> **Para quien lea esto (persona u otra IA):** este documento es el "compact" del juego, todo lo necesario para continuar el desarrollo sin el historial de chats. Si algo no cuadra con el código, **manda el código** (y conviene actualizar este archivo).
> Última actualización: **2026-12-28** · versión del proyecto **0.8.1**.
> El GDD original de la idea está en `_dev/docs/historico/` (solo histórico; está superado por este).

---

## 1. Qué es

- **Género:** auto-battler roguelite 2D. Colocas tus tropas en una cuadrícula y luchan solas contra oleadas.
- **Inspiración:** TFT y MiniTroopers.
- **Motor:** Godot **4.7.2** (GDScript).
- **Pantalla:** horizontal, 1152×648 base, `stretch canvas_items / expand`.
- **Plataformas:** Windows, Linux y Android (ARM64).
- **Autores:**
  - **adry2342** (Adrián) diseña y dirige.
  - **Sergio García Figueiras** es coautor.
  - Claude programa y hace el arte por código.
- **Licencia:** todos los derechos reservados (`LICENSE`). Excepciones: las fuentes OFL de `Assets/Fonts`, Godot (MIT) y el addon `godot_ai`.
- **Repositorio:** https://github.com/adry2342/tropas-en-miniatura, rama `main`.
- **Carpeta local:** `C:\Users\adri\Documents\proyectos\tropas-en-miniatura`.
- **Fase actual:** **alpha jugable**. El bucle completo (run, mapa, batallas, tienda, subidas, jefes, veteranos y meta-progresión) funciona.
- **Pendiente principal:**
  - Equilibrado.
  - Mecánicas de 3 especialidades.
  - Mejoras del árbol de especialidades.
  - Sonido.
  - Interfaz de móvil.

---

## 2. Flujo de pantallas

```
Menú principal (main_menu)
  └─ Centro de mando (command_center) ← hub permanente, escena ilustrada con zonas clicables
       ├─ Mesa de guerra → Nueva run → Selección de recluta (troop_selection_screen) → Mapa
       ├─ Archivo → Códice (libro)
       ├─ Terminal de especialidades → blíster de juguete
       ├─ Radio → Configuración
       ├─ 6 tubos criogénicos → ficha del veterano guardado
       ├─ Puerta del hangar → Modo Infinito (requiere seis veteranos)
       └─ Cartel SALIDA (arriba a la izquierda) → Menú principal
Mapa (map.tscn): ruleta que decide el tipo de la siguiente ronda → Batalla
Batalla (battle.tscn): planificación (despliegue, Intendencia, subir niveles) → combate → recompensas → mapa
Fin de run (game_over_panel): derrota, o victoria contra el Jefe Final (guardar un veterano con nombre)
```

- **Escena principal:** `Scenes/UI/main_menu.tscn`.
- **Autoloads:**
  - `EventBus`: señales globales.
  - `GameStateManager`: estado de la run.
  - `ProfileManager`: perfil persistente.
  - `SettingsManager`: ajustes (vídeo, audio, interfaz; `user://settings.cfg`).
  - `PauseMenu`: menú de pausa global (Esc / Atrás de Android) en el mapa y la batalla. En el Centro de mando, Esc abre «Menú» (seguir, ajustes, menú principal), y en el menú principal pregunta antes de salir. Dentro de un panel, Esc vuelve atrás. Prueba: `_dev/checks/escape_menu.tscn`.
  - Los **créditos** se abren desde Configuración.
  - `_mcp_game_helper`: solo para desarrollo con la IA; se quita al exportar.

---

## 3. La run

- **Inicio:**
  - Se ofrecen **3 reclutas** y se elige **uno**.
  - El primero no trae **ningún objeto**. Cambian el nombre, el arma y el reparto de vida y daño.
  - En la ficha de selección solo se ve el arma y su tipo, sin estadísticas del arma.
  - Se empieza con **15 monedas** y **1 PM** (Punto de Mando).
- **Reparto de 200 puntos (2026-12-22, `UnitFactory.SPLIT_MAX`):** en toda tropa nueva, vida + daño (en %) suman siempre 200, de 85/115 a 115/85 en pasos de 5. Antes cada uno variaba ±10 % por su cuenta y había reclutas mejores en todo.
  - Medido con `_dev/checks/squad_sim.tscn` (4 contra 4, armas al azar, contra 100/100, lados intercambiados, 400 combates por fila, margen ±5 puntos al 95 %):

    | Vida/daño | Victorias | | Vida/daño | Victorias |
    |---|---|---|---|---|
    | 100/100 | 53,0 % | | 120/80 · 80/120 | 49,5 % · 45,8 % |
    | **115/85 · 85/115** | **50,0 % · 48,8 %** | | 130/70 · 70/130 | 36,0 % · 42,8 % |
    | 110/110 (antes) | 72,5 % | | 90/90 (antes) | 24,0 % |

  - Con ±30 el extremo de vida se hunde, por eso no se usa. A nivel 8 con entrenamiento, ±15 sigue parejo (48,0 % y 52,5 %; 200 combates, ±7).
  - Las tropas guardadas y los veteranos conservan sus valores. En los enemigos, la dificultad de la ronda escala después vida y daño, así que su suma cambia.
- **Rondas:** cada victoria suma una ronda.
  - **Ronda 3 en adelante:** el 20 % de las rondas son **Batalla Élite**.
  - **Cada 10 rondas** hay un **Jefe de Sector** fijo. Su vida es 360, 650, 1050 o 1550 según el sector, y después +500 por sector.
  - **Desde la ronda 11**, la ruleta del mapa puede sacar al **Jefe Final**: +0,5 % por ronda, unos 10 % en la ronda 30.
  - Ganar al Jefe Final es la **victoria de la run**. Perder el ejército entero es la **derrota**.
- **Ejército:** máximo **6 tropas** contando tablero y reserva. Se pueden **desplegar hasta 6** en la cuadrícula de 5 filas × 4 columnas de la izquierda.
- **Economía** (`Scripts/Systems/economy.gd`):
  - Por baja enemiga: 1 moneda; élite 2; jefe 4.
  - Por victoria: +2 monedas, más **interés** de +1 por cada 10 monedas (máximo +2).
  - **PM:** 1 por victoria; 2 en élite o Jefe de Sector.
- **Subir de nivel** (`LevelUpSystem`):
  - Cuesta PM. El coste de Nv.1 a Nv.10 está en `LEVEL_COST = [0,1,1,2,2,3,3,4,4,5]`.
  - Cada subida ofrece **2 opciones al azar** y eliges una. Tipos: habilidad (55), objeto (25) o arma (20).
  - **Habilidades que encajan con el arma (2026-11-11):** las que pegan con el arma **principal** pesan ×2,5 (`LevelUpSystem.WEAPON_SKILL_FACTOR`; tabla por familia en `SKILL_WEAPON_AFFINITY`). Con cuchillo, Segunda piel o Píldora roja salen en un 14 % de las subidas (5 % con otra arma); con francotirador, Trinchera en un 10 % (5 %). La carta lo avisa: «🎯 Encaja con su arma».
  - En el **Nv. 5** el recluta elige **especialidad** entre 2 al azar de las desbloqueadas.
  - Nivel máximo: **10**.
  - **Entrenamiento:** +10 de vida y +6 de daño, acumulable.
- **Intendencia (tienda):**
  - Ofrece **4 objetos o armas**. Precios de objeto: 6, 10, 15 o 22 según rareza; de arma: 9, 12, 15 o 18.
  - Se vende al 50 %. La primera tirada nueva cuesta 1.
  - La rareza máxima depende de la ronda: rara antes de la R4, épica hasta la R8 y legendaria después.
  - También se **reclutan tropas** por 13–19 monedas. Estas sí pueden traer objeto (35 %, y entonces cuestan más), arma rara (25 %) o especialidad (20 %, +4 monedas).
- **Mejora de armas:** la ⭐ sube el arma hasta el nivel 4. Cuesta 1, 2 y 3 PM y da **+7 de daño por nivel** (y un extra por familia: pistola +4 de precisión, automática +2 de cargador, escopeta +6 de cadencia, precisión +40 de alcance, pesada −0,35 s de recarga, explosivo +6 de radio, cuerpo a cuerpo +7 de movilidad). Valores en `Economy.WEAPON_UPGRADE_DAMAGE` y `WEAPON_UPGRADE_FAMILY` (2026-11-11: antes +4 y extras menores; nadie mejoraba el arma). La ficha del arma enseña lo que da cada mejora.

---

### Estadísticas en puntos (2026-10-10)
Ninguna estadística se mide en % (`TroopStats.PTS` = 100). Claves de modificador: `health, damage, fire_rate, accuracy, range, magazine, reload, move_speed, armor, dodge, aoe, pierce, poison, heal, suppress_hit`.
- **Daño, Cadencia, Curación, Veneno:** 100 puntos = lo base del arma; cada punto suma una centésima (+15 de daño → pega 115/100). La ficha muestra Daño 115, Cadencia 115 (y en la tarjeta los disparos/s).
- **Precisión, Armadura, Evasión:** 0–100 puntos (de cada 100 disparos/impactos/daño).
- **Vida, Alcance (px), Cargador (balas), Recarga (s), Movilidad, Explosión (px):** se suman tal cual.
- Siguen en % solo las curaciones proporcionales a la vida máxima (botiquín 20 %, autocuración 2 %/s, Doctor 6 %) y los umbrales de vida.

## 4. La batalla

### 4.1 Planificación

#### Peligros del terreno

La primera ronda siempre está despejada. Desde la segunda, cada ronda tiene un 50 % de probabilidad de incluir entre una y tres casillas peligrosas, con un máximo de una en cada zona (aliados, pasillo central y enemigos). La semilla guardada y la ronda determinan las posiciones. El despliegue no influye en el sorteo.

Pulsa el terreno para consultar su efecto antes de combatir. El triángulo solo aparece al colocar un aliado en peligro. Las casillas vacías y las enemigas nunca lo muestran, incluso con Radioperador. No impide colocar, cambiar de sitio ni retirar tropas. El contacto se calcula por los pies después de las animaciones de entrada. Afecta a los soldados de ambos bandos, incluidos los que empiezan sobre la casilla. No afecta a señuelos ni invocaciones. Tras activarse, cada soldado tiene 4 s de inmunidad al terreno. Si sigue dentro al terminar, vuelve a activarlo. El daño se calcula sobre la vida máxima y respeta los escudos.

| Mapa | Casilla | Efecto |
|---|---|---|
| Pradera | Zarzas | 3 % de daño y −40 % de movilidad durante 2 s |
| Nieve | Hielo | Deslizamiento sin control durante 0,7 s |
| Desierto | Arenas movedizas | −60 % de movilidad durante 2 s |
| Volcán | Lava | Tres pulsos del 4 % de daño, uno por segundo |
| Bajamar | Agua | −35 % de cadencia durante 3 s |
| Laboratorio | Residuos tóxicos | Veneno del 8 % durante 4 s con la reducción de curación habitual del 50 % |
| Vacío | Anomalía gravitatoria | Atracción hacia el centro durante 1 s |
| Neón | Baldosa electrificada | 3 % de daño y 0,8 s de aturdimiento |

Ensayo sin guardar en `_dev/previews/peligros.tscn` con las teclas 1–8. Las pruebas `terrain_test` y `terrain_ui` cubren el sorteo, efectos, colocación y controles.

#### Despliegue
- Arrastras las tropas de la reserva a tu zona de la cuadrícula: **5 filas × 4 columnas** (`deployment_grid.gd`, 2026-12-23; antes 7×5).
  - **Perspectiva como la del menú:** las filas del fondo son más estrechas y bajas (`FAR_SCALE` 0,84; pasillo central `CENTER_GAP` 256 px delante y 215 al fondo, para que los botones de 176 no toquen las casillas; hasta el 2026-12-23 eran 0,75 y 240, `ROW_HEIGHTS` 60→87 px). Las tropas miden 90 px de media (`FIGURE_HEIGHT`; 100 hasta el 2026-12-24, cuando se tapaban demasiado en fila): del 86 % al fondo al 108 % delante (`FIGURE_DEPTH`, solo dibujo), y se dibujan por orden de profundidad. Tamaño y filas van a la par para que se vea una parte parecida de cada tropa en todas las filas. La casilla es el índice `fila * 4 + columna`: la columna 0 es la retaguardia y la 3 el frente.
  - **Damero continuo** (`DeploymentGrid._zone_svg`, dibujado como SVG a la resolución de la pantalla porque los polígonos de Godot no suavizan los bordes): dos tonos por zona, sin huecos entre casillas y con líneas que engordan al acercarse. Lo que lo tumba es que las casillas encogen de verdad hacia el fondo. Descartado: casillas casi iguales (parecían una pared) y losas sueltas con suelo entre filas (parecían escalones). Medido con `wave_sim` y `balance_sim` frente a la v0.8.0: diferencias dentro del margen de error.
  - El campo mide siempre 1152 × 648 y `DeploymentGrid.view_transform` lo encaja entero en la ventana, con cualquier forma y escala de interfaz. Las tropas no cambian de coordenadas. El combate no pasa de 16:9: en ventanas más anchas (el panel de juego de Godot, un móvil) queda centrado con franjas negras, porque los mapas están compuestos para ese encuadre. Los márgenes de más (`Biome.EXTENT`) siguen pintados por si el modo infinito usa un campo mayor. Prueba: `_dev/checks/full_run.tscn -- --escala=120`, `--ventana43` o `--ventana21`; a la vista, los ocho mapas en `_dev/checks/encuadre.tscn`.
  - La pista «Arrastra aquí tus tropas» solo sale con el tablero vacío. La barra del ejército lleva tarjetas de 116 × 94 (retrato y arma arriba; nombre, nivel, especialidad y huecos de objeto debajo), llega hasta los pies de la última fila y se esconde al arrastrar. Intendencia y Combatir siguen en el centro.
  - Las partidas guardadas con el tablero 7×5 se adaptan al cargar (`run_save.gd`, `BOARD`; `DeploymentGrid.migrate_cell`). Prueba: `_dev/checks/save_board.tscn`.
- Haciendo clic en una tropa se abre su **ficha**: estadísticas, arsenal, objetos, especialidad, habilidades y el botón de subir nivel.
- Los enemigos van **ocultos** en la planificación. Sin **Radioperador** desplegado no se sabe dónde están. Con él aparece el **radar** (`Scripts/Battle/enemy_heatmap.gd`), que ilumina casillas de la zona enemiga. Lo que cuenta depende del **rango del árbol**, no del nivel de la tropa: base, zona aproximada · I, cuántos hay al fondo, en el centro y cerca · II, casilla exacta · III, arma y oficio · IV, nombre, nivel y vida.
- **Nombre y nivel** («Nombre · Nv.X»):
  - Aparecen al pasar el ratón o arrastrar, también en planificación. Fijos tapaban medio cuerpo de la tropa de detrás; la barra del ejército ya dice quién es quién.
  - Las barras de vida y cargador siguen la misma regla antes del combate, cuando siempre están llenas.
  - La vida es verde en tus tropas y roja en las enemigas (`TroopOverlay.OWN_LIFE` / `ENEMY_LIFE`). El rojo es también más oscuro, para quien no distingue bien los colores.
- **Ficha rápida al pasar el ratón** (`Scripts/UI/troop_hover_card.gd`, la crea `battle.gd`; 2026-11-11): al dejar el ratón 0,2 s sobre una tropa visible (tuya o enemiga, en planificación o en combate) sale a su lado una ficha con nombre, nivel, vida, DPS, armas (★ y cuál lleva en la mano), munición, objetos y habilidades con su símbolo de categoría. No recibe ratón (el clic sigue abriendo la ficha completa) y no sale con un menú abierto, arrastrando ni en móvil (no hay ratón).
  - Los enemigos nunca los muestran en planificación, para no delatar su posición.

### 4.2 Combate (tiempo real, IA automática; ver `Scripts/Troops/troop.gd`)

**Objetivo y movimiento**
- Cada tropa prioriza a los enemigos de **su carril** (la fila donde la desplegaste) y no cambia de objetivo a cada momento.
- **Órdenes de ataque (`TroopCard.ORDERS`, ficha de la tropa):**
  - **Automático:** distancia, riesgo y salud.
  - **Los más fuertes:** mayor amenaza (DPS y alcance); los jefes cuentan el doble.
  - **Los más débiles:** menos vida actual.
  - **Los de delante / Los de atrás:** según la posición en el campo, no la distancia a la tropa.
  - Fuertes y débiles solo miran a quien está a tiro o hasta 160 px más allá del enemigo más cercano, para no cruzar el campo ignorando al de delante. El objetivo actual tiene ventaja (20 % o 40 px) para que no baile.
  - «Duelo al sol» manda sobre cualquier orden.
  - El 2026-12-22 se retiraron las demás (cercano, lejano, menos peligroso, herido, nivel, jefes, marcados, por arma y por especialidad): repetían otra opción o casi nunca tenían candidatos. Una tropa guardada con una orden que ya no existe pasa a Automático.
  - Victorias cuando las cuatro tropas llevan la misma orden contra Automático (300 combates por orden, margen ±6 puntos al 95 %): Automático 53 %, delante 48 %, débiles 45 %, fuertes 34 %, atrás 23 %. Las que sustituyen: cercano 49 %, herido 47 %, peligroso 27 %, lejano 17 %. Son órdenes para casos concretos; «los de atrás» en toda la escuadra es una mala idea.
  - Pruebas: `_dev/checks/dropdowns.tscn` (reglas) y `_dev/checks/squad_sim.tscn` (medición; `-- --orden=weak --peleas=50 --semilla=1`).
- Cada arma tiene una **distancia de combate**:
  - El cuchillo pega el cuerpo.
  - La pistola y la escopeta se acercan.
  - El fusil se queda a media distancia.
  - El francotirador y la bazuca disparan desde lejos.
- La aproximación es en arco desde su carril, y las tropas se separan de sus compañeros.
- **Se pelea de lado** (`SIDE_ON`, 2026-12-23). Las figuras solo existen de perfil y el arma se inclina 17° como mucho. Con el rival a menos de 170 px y casi en vertical, la tropa da un paso lateral de hasta 0,55 s por objetivo sin dejar de atacar ni perder precisión. El cuchillo llega recto y se coloca mientras ya pega: rodear antes de llegar le hacía perder. No se recoloca quien está en guardia o tras sacos, ni un arma pesada salvo que tenga al rival justo encima. Prueba: `_dev/checks/side_fights.tscn`.
- Las armas con `fire_on_move` disparan andando, con −12 % de precisión. Las pesadas se paran para disparar.

**Precisión y daño**
- La precisión depende de la distancia: hasta `optimal_range` no hay penalización; más allá pierde `accuracy_falloff` por cada 100 px. Más cerca gana hasta `close_bonus`, que en el francotirador es negativo (de cerca falla).
- **No hay golpe crítico** (se quitó del todo el 2026-10-10: ni estadística, ni multiplicador, ni armas, habilidades u objetos que lo den). El daño de cada impacto es siempre el mismo (arma × daño); sí hay esquiva.
- **Letal:** probabilidad muy baja por segundo de fuego (0,4 %) de un impacto que mata. Contra jefes es ×3.

**Cargador y recarga**
- Cada arma tiene un cargador. **Para recargar hay que estar quieto**: mientras recarga, la tropa no se mueve, y si algo la empuja la recarga se detiene.
- **Varias armas:**
  - Todas las armas del arsenal van equipadas y usa la **principal**.
  - Si se queda sin balas **bajo fuego** (le han disparado en los últimos 2,5 s, o un enemigo le apunta y la alcanza), cambia a la de reserva que tenga balas y alcance, y que haga más DPS. El cambio tarda 0,35 s y se ve en la animación.
  - Tras 3 s sin peligro vuelve a la principal y la recarga.

**Balas falladas y fuego amigo**
- Una bala fallada sale desviada y le da a lo primero que cruce. Si es un enemigo, cuenta como acierto. Si es un compañero, es **«¡Fuego amigo!»**.
- Solo las balas pueden causar fuego amigo. Las explosiones y el cuerpo a cuerpo **nunca** dañan a los aliados.

**Explosivos**
- La bazuca, el lanzagranadas y la granada (objeto) hacen daño en radio, con menos fuerza hacia el borde.
- El impacto letal solo afecta al objetivo principal.

**Marcas en el suelo**
- **Retícula roja:** el objetivo está marcado por un Radioperador.
- **Anillo azul:** el objetivo está suprimido (por un Soldado o por balas aturdidoras).
- **Tinte verde:** el objetivo está envenenado (balas venenosas): pierde vida poco a poco, sin que lo pare la armadura, y se cura la mitad.
- **Anillo azul discontinuo:** el Vigía está En guardia.
- **Aura roja:** frenesí (adrenalina o venganza).

**Textos flotantes**
- Daño, «¡Fallo!», «😰 Suprimido», «🧪 Envenenado», «¡Granada!», «🔄 cambio de arma», «🔭 En guardia», «🔭 ¡Reacción!».

### 4.3 Recompensas
- **Pausa antes del cartel (2026-11-11):** al caer el último enemigo el combate queda decidido, pero el cartel espera `battle.VICTORY_DELAY` (1,6 s; 2,4 s contra un jefe) para que se le vea caer.
- Tras ganar se muestra lo **ganado en la ronda** en grande (💰 +N y ⭐ +N) con su desglose (bajas, victoria, interés) y las medallas si era un jefe. El total ya no sale ahí: se ve en el monedero (que ahora también suma el bono de victoria y el interés).
- La Intendencia se rellena para la siguiente ronda.

---

## 5. Armas (`Resources/Weapons/*.tres`, clase `WeaponData`)

| id | Familia | Rareza | Daño | Disp/s | Alcance | Precisión | Cargador | Recarga | Notas |
|---|---|---|---|---|---|---|---|---|---|
| pistola | Pistola | común | 9 | 1.6 | 360 | 0.78 | 7 | 1.0 | Dispara andando; arma de recluta |
| subfusil | Automática | común | 5 | 4.5 | 225 | 0.68 | 18 | 1.8 | Dispara andando; arma de recluta |
| fusil_asalto | Automática | común | 7 | 2.2 | 345 | 0.78 | 15 | 2.0 | Dispara andando; arma de recluta |
| escopeta | Escopeta | común | 4.5 ×5 perdigones | 0.75 | 125 | 0.62 | 4 | 2.2 | **`pellet_stack_bonus` 0.2**; dispara andando; arma de recluta |
| cuchillo | Cuerpo a cuerpo | común | 11 | 1.4 | 40 | 0.95 | ∞ | — | Impacto instantáneo; ×1.3 de velocidad |
| rifle_francotirador | Precisión | rara | 45 | 0.3 | 900 | 0.93 | 3 | 2.5 | `close_bonus` −0.35 (de cerca falla); desde la R4 |
| ametralladora | Pesada | rara | 6 | 4.0 | 400 | 0.62 | 25 | 4.0 | ×0.8 de velocidad; desde la R3 |
| bazuca | Explosivo | épica | 45 | 0.5 | 645 | 0.72 | 1 | 3.5 | Radio 75; desde la R6 |
| lanzagranadas | Explosivo | rara | 25 | 0.6 | 285 | 0.75 | 4 | 2.5 | Radio 70. **No está en `GameContent`, así que no sale en el juego**, aunque tiene arte |

- **Escopeta, cómo hace el daño:** cada perdigón que acierta hace su daño, y cada perdigón **extra** que da al mismo blanco en el mismo disparo sube el daño de todos un 20 %. Un perdigón da 4.5; dos, 10.8; tres, 18.9; cinco, 40.5. De lejos rasca y a quemarropa destroza.
- **Lanzallamas: ELIMINADO** (2026-10-09). Ya no existe el proyectil `LLAMA`. El enum actual es `Projectile { BALA, GRANADA, COHETE, NINGUNO }` y el cuchillo usa `projectile = 3`. Las partidas guardadas con lanzallamas lo cargan como escopeta (`GameContent.LEGACY_WEAPON`).
- **Icono de cada arma:** `WeaponData.get_icon()` devuelve el dibujo de `equipment_art.gd`. Se usa en toda la interfaz: ficha, arsenal, tienda, subidas de nivel, Códice, cuartel y fin de run. Los emojis de arma ya no se usan en la interfaz; el campo `emoji` sigue existiendo como dato de respaldo.

---

## 6. Especialidades (`Resources/Specialties/*.tres`, clase `SpecialtyData`; efectos en `Scripts/Systems/effects.gd`)

**Principio de diseño:** una especialidad es una **faceta única del soldado en el campo de batalla** que lo diferencia de los demás. **No** depende del arma que lleve, porque cualquier tropa puede llevar cualquier arma. Las familias afines solo dan +15 de daño y +10 de precisión.

Se elige al llegar a Nv. 5.

| id interno | Nombre | Pasiva base |
|---|---|---|
| soldado | **Soldado** | **Fuego de supresión:** cada impacto suprime al blanco 1,5 s (−15 de precisión, −22 de movilidad, −20 de cadencia). |
| medico | **Doctor** | **Primeros auxilios:** cada 4 s cura un 6 % al aliado más herido a 220 px. **Estabilizar:** una vez por combate salva a un aliado que iba a caer (queda en pie con un 25 %). |
| comunicaciones | **Radioperador** | Radar en la planificación (`4.1). Cada 4 s **marca** al enemigo más peligroso (+15 de daño recibido, pierde el camuflaje). Una vez por combate, a los 6 s, pide **artillería**: 3 proyectiles de 26 sobre el grupo más denso. |
| vigia | **Vigía** | **En guardia:** quieto 1,2 s → +50 de alcance y +10 de precisión. Cada enemigo que **entra** en su alcance recibe un **disparo de reacción** (+50 de daño; uno por enemigo y combate; 0,8 s entre reacciones). Apunta al más peligroso. +20 de daño contra suprimidos o marcados. |
| mecanico | **Mecánico** | **Taller de campaña:** escudo del 8 % de vida al aliado más cercano. En el bando del jugador monta además una **torreta** de juguete que dispara sola y atrae el fuego. |
| infiltrado | **Infiltrado** | **Entre sombras:** nadie le apunta los primeros 1,5 s si hay otro aliado en pie. Se descubre al atacar. |
| saboteador | **Saboteador** | **Sabotaje:** el enemigo más peligroso pierde 25 de cadencia y 15 de precisión 3,5 s desde su primer ataque. |

- **Vigía:** id `"vigia"` (`Resources/Specialties/vigia.tres`). Familias afines: Precisión y Automática. El cambio de id rompe a propósito los perfiles viejos con Francotirador (se ignoran); no hay tablas de ids heredados (`LEGACY_*` eliminadas).
- Zapador y Municionero se **borraron** del todo (sus `.tres` y habilidades). Las minas (`mine.gd`) las usa ahora el Saboteador.
- **Vigía, código:** `Effects._tick_guard`, `Effects.in_guard`, `troop.reaction_shot()`. El rango extra se aplica con el buff `range_pct`, que `get_attack_range()` ya aplica.

**Desbloqueo por hitos** (`SpecialtyProgression.UNLOCKS`):
- Al cumplir el hito la especialidad queda «lista». Se desbloquea **a mano** en el terminal del Centro de mando.
- Hitos: Soldado desde el principio · Doctor al llegar al 1.er Jefe de Sector (R10) · Radioperador al llegar al 2.º (R20) · Mecánico al **derrotar** al 2.º · Vigía al llegar al 3.º (R30) · Saboteador al **derrotar** al 3.º · Infiltrado al vencer al Jefe Final.
- Hasta la 0.7.6 el Mecánico pedía llegar a la ronda 40 y el Saboteador completar el Modo Infinito, entonces inexistente. Esos hitos siguen valiendo en los perfiles antiguos (`milestone_met`).

**Árbol de especialidad** (`SpecialtyProgression.DEFAULT_TREES`; efectos en `Scripts/Systems/specialty_effects.gd`):
- Cuatro rangos por especialidad que se compran en orden con 🏅 (3, 5, 8 y 12). Se acumulan y solo afectan a las tropas del jugador.
- Los perfiles con rangos comprados cuando aún no hacían nada los tienen activos al cargar.

| Oficio | I | II | III | IV |
|---|---|---|---|---|
| Soldado | supresión de 2 s | el suprimido hace −6 de daño | si cae un enemigo suyo o suprimido, +12 de cadencia 3 s a él y al aliado más cercano (200 px) | con menos del 35 % de vida, una vez: escudo del 12 % a él y a dos aliados (220 px) |
| Doctor | +30 de curación | la cura limpia veneno y supresión | cura también al segundo más herido, al 70 % | estabiliza con un 45 % (58,5 % con el rango I) y el rescatado recibe la mitad de daño 0,8 s |
| Radioperador | recuento por franjas | casillas exactas | arma y oficio | nombre, nivel y vida; primera marca a 1 s (antes 2 s); artillería a 5,5 s (antes 6 s) |
| Mecánico | elige a pie o en minimoto con torreta reforzada (+⅓ de vida y reparación del 3 %/s) | 20 de armadura y explota al caer (22 de daño, 65 px) | **mini tanque**: mismo cañón y blindaje, avanza; un cuarto menos de vida | escudo del 10 %, disparos que frenan (−15 de movilidad) y torreta de emergencia una vez |
| Infiltrado | +25 de daño a quien apunta a otro | +35 de movilidad 2,5 s al empezar | con menos del 35 % de vida, una vez: 1 s sin ser objetivo y salto de 70 px atrás | **empieza detrás de las filas enemigas**, con escudo del 12 % 2,5 s; no le apuntan 3,5 s aunque ataque |
| Vigía | guardia en 0,8 s | conserva la guardia 0,8 s al moverse y +15 de precisión (antes +10) | la reacción frena −35 de movilidad 1,5 s y ya no se pierde si no podía disparar | contra marcados o suprimidos, +30 de daño y vuelve a los 0,25 s |
| Saboteador | sabotaje de 4,5 s y ese enemigo recibe +5 de daño | un cepo gratis (8 de daño, 0,6 s clavado) | una mina gratis (12 de daño); sus trampas hacen +15 % y frenan −20 de movilidad 1,5 s | un segundo enemigo con la mitad de efecto y de tiempo; primera recarga +30 % (máx. +2 s) o primer golpe bloqueado 0,6 s |

- **Frenos:** escudo total ≤ 25 % de la vida; un solo Estabilizar por aliado y combate; máximo 3 artefactos de suelo iniciales por Saboteador; 3 s sin volver a quedar clavado tras un cepo o un cable; torretas y tanques no cuentan como bajas ni alargan el combate.
- **Sinergias buscadas:** Radioperador (marca) y Soldado (suprime) → Vigía IV. Torreta o señuelo → Infiltrado I. Habilidades de trampas → Saboteador III. Doctor II contra venenos.
- **Medido:** con una sola tropa especialista, ningún rango pasa de +30 puntos de victoria. Un pelotón entero en rango IV gana unos 17 puntos en la ronda 34 y casi nada en la 27. Tablas y decisiones en [OFICIOS_V08.md](OFICIOS_V08.md).
- **Pruebas:** `_dev/checks/specialty_ranks.tscn` (cada rango hace lo que dice) y `_dev/checks/balance_sim.tscn` (porcentaje de victorias por oficio y rango).
- **Descartado:** elegir a mano el sabotaje y letalidad por suerte. Las habilidades doradas y los vehículos tripulados estaban aquí porque obligaban a pausar un combate automático; entraron el 2026-12-28 en una versión que no lo hace (ver «Órdenes doradas» y «Minimoto»).

#### Minimoto (rango I del Mecánico, 2026-12-28)

- **Elección.** Bajo «¡Combatir!» aparece un botón si hay un Mecánico de rango I en el tablero. Cada toque pasa al siguiente: todos a pie → en moto el primero → en moto el segundo… Un solo piloto por ronda. Se recuerda en las rondas siguientes (`GameStateManager.bike_card`, no se guarda con la partida). Sustituye a la ventana que salía en cada ronda.
- **A cambio.** El piloto monta su torreta o tanque al bajar y renuncia al escudo para un aliado y a los repuestos durante esa ronda. Los demás conservan su equipo.
- **Conducción** (`Scripts/Battle/minimoto.gd`). Entra desde fuera de la pantalla haciendo el caballito, con el tablero parado medio segundo. Carga por su carril a 640 px/s, clava el freno al tener al enemigo a tiro, salta en 0,36 s y la moto se pliega en la torreta. No dispara mientras conduce. El chasis tiene un 25 % de la vida máxima del piloto, absorbe la mitad del daño normal de las balas hasta agotarse y recupera una vez un 12 % si baja de la mitad. Suma 10 puntos de evasión frente a balas, con el límite habitual. No cambia los impactos letales.
- **Equilibrio.** 60 combates con un Mecánico de rango I entre cuatro tropas: en moto 52 %, a pie 62 % (margen ±13). Repetir con `balance_sim`: `--casos=spec:mecanico --rango=1 --llevan=1 --peleas=100 --transporte=pie` y `--transporte=moto`.
- **Pruebas.** `_dev/checks/minimoto_test.tscn` y, para verla sin guardar, `_dev/previews/minimoto.tscn`.

#### Entradas al tablero (2026-12-28)

- `Scripts/Troops/deployment_entry.gd`: 1,9 s, ocho coreografías (una por especialidad y otra para el recluta). Es solo un dibujo; la tropa ya está en su casilla. Se lanza en **cada** colocación: desde la reserva, al moverla, al intercambiarla con otra y al empezar la ronda. Levantarla o empezar el combate la corta; un clic para ver su ficha, no.
- Sin marcas en el suelo ni estela: solo la sombra de la tropa. Prueba: `_dev/checks/deployment_test.tscn`.

**Medallas de mando 🏅:**
- Se ganan **al momento al derrotar a un jefe**: Jefe de Sector N da 3 + (N−1); el Jefe Final da 8.
- Son persistentes en el perfil. Valores provisionales.

---

## 7. Habilidades y objetos

**Habilidades** (`Resources/Skills/*.tres`)
- No ocupan hueco. Salen en las subidas de nivel.
- **Todas son libres: cualquier tropa puede tener cualquier habilidad** (2026-10-09). El sistema de elección no cambia: al subir de nivel salen 2 al azar (a veces 3).
- **Habilidades generales (2026-10-10, lista definitiva preliminar).** Las antiguas se retiraron de forma **provisional** (`GameContent._LEGACY_SKILLS`: no se ofrecen ni salen en el Códice, pero los veteranos guardados las conservan). Datos en `_dev/tools/gen_skills.py` (genera los `.tres`); mecánicas en `Scripts/Systems/skill_effects.gd` (`Effects.sk`) y efectos visuales en `Scripts/Battle/skill_fx.gd`.
- **Categorías** (`SkillData.category`), con símbolo dibujado por código (`Scripts/UI/category_badge.gd`) en la subida de nivel, la ficha (agrupadas) y el Códice (ordenado por categoría): **△ Daño** (rojo) · **□ Tanque** (verde) · **S Movilidad** (cian) · **○ Trampas y munición** (ámbar).
- Campos nuevos de `SkillData`: `player_only` (los enemigos no la reciben: las órdenes doradas, Deuda de sangre, Señuelo) y `needs` (`"magazine"` / `"bullets"`: solo se ofrece si la tropa lleva un arma con cargador o de bala).
- **Vida máxima permanente por habilidad:** `TroopCard.skill_health` (se guarda en el perfil), la suma `TroopStats`.

| Cat. | Habilidad | Efecto (puntos) | Simplificado/equilibrado respecto al Word |
|---|---|---|---|
| △ | Bala de rebote | 10 % de que un impacto de bala rebote a otro enemigo a ≤170 px con el mismo daño | — |
| △ | Gatillo del destino | La última bala de cada cargador (cargadores ≥3): acierta seguro, ignora el 50 % de la evasión, 10 % de letal | Cada cargador en vez de 1 vez por ronda (si no, casi nunca se nota) |
| △ | Cadena de pólvora | Al matar, el cuerpo explota a los 0,6 s: 18 + 12 % vida máx. del caído (máx. 70), radio 75, en cadena | Tope de daño para que un jefe no borre la pantalla |
| △ | Todo al rojo | +6 de daño por acierto seguido, sin límite; un fallo lo reinicia | +6 en vez de +10 (el francotirador acierta 93 %) |
| △ | Deuda de sangre (legendaria) | El enemigo que mata a un aliado queda «en deuda»; al morir se levanta de tu lado 10 s a puñetazos; no cae mientras viva el dueño de la habilidad | **Simplificada:** sin elegir soldado antes de la ronda ni condición del 5 % de vida |
| □ | Ni muerto me ganas | Su asesino queda condenado: muere a los 5 s (jefe: pierde la mitad de su vida actual) | — |
| □ | Venganza | Al caer un aliado, disparo inmediato al asesino (+50 de daño); si acierta, +5 vida máx. permanente (máx. +50) | +5 en vez de +1 |
| □ | ¿Bueno con esa arma? Imagínate yo | Si le atacan con su misma arma, +3 vida máx. permanente (1 vez por combate) | +3 en vez de +1 |
| □ | Carne de cañón | Se une al aliado con menos vida máx. y recibe el 30 % de su daño | El aliado se elige solo (sin menú previo). `guard_bond.gd`: el protector lanza un escudo con una cadena que se tensa y se rompe. Después solo queda una insignia junto a la vida de cada uno. En cada golpe repartido, el escudo salta y unos eslabones encendidos corren hasta el protector. Dorado y azul el nuestro; acero y rojo el enemigo |
| □ | Ojo por ojo | Tras el primer golpe guarda el daño de 3 s; al matar recupera el 50 % (segmento en la barra) | (sin nombre en el Word) |
| □ | Te llevas parte de mí | Al caer reparte el 40 % de su vida máx. + el daño sobrante (máx. otro 40 %) entre los aliados (orbes) | Acotado |
| □ | El problema es matarme | −4 de daño recibido por golpe de cada enemigo concreto, máx. −40 | Con tope (sin él, una ametralladora le haría inmune) |
| S | Esquive | +10 de evasión y +10 por cada esquiva, hasta +40 | — |
| S | No me pillas dos veces | +5 de evasión contra quien le acierta, máx. +30 por enemigo | Con tope |
| S | Pánico útil | <20 % de vida: 3,5 s en zigzag disparando, +35 evasión, +25 movilidad, −12 precisión | — |
| S | Paso fantasma | +8 de evasión; cada 3 esquivas desaparece 1 s y reaparece cerca (pierden el objetivo) | +8 base para que pueda activarse |
| ○ | Doble tirada de recarga | La recarga dura entre 60–120 % (tira dos, la mejor); Cargador veloz y Recarga desesperada tiran dos veces | La recarga no tenía tirada: se la doy |
| ○ | Efecto mariposa | Tras la 1.ª baja, cada aliado: nada / +30 vida / +25 % balas / 2 s invisible / 4 s +40 movilidad y evasión | — |
| ○ | Cargador veloz | 35 % de recargar en 0,1 s | 35 % en vez de 75 % |
| ○ | Trampas | Cepos repartidos por la zona que van a cruzar los enemigos: 0 (50 %), 1 (35 %) o 2 (15 %); 20 de daño y 2 s clavado | Se colocan solos (sin que el jugador los ponga) |
| ○ | Munición fantasma | 10 % de no gastar bala; con cuchillo, 5 % de cuchillada mortal | — |
| ○ | Píldora roja | 6 s con +45 movilidad y +30 evasión; veneno del 30 % de su vida en 10 s que nunca mata | El veneno no mata |
| ○ | Cable trampa | Cable en la zona que van a cruzar los enemigos: el primero que lo cruza cae 1,5 s y 4 s con 8 % de letal por bala | — |
| ○ | Señuelo | Muñeco con su aspecto delante de él; aguanta 6 impactos. No choca con nadie (se pasa a través de él) | — |
| ○ | Hacerse el muerto | 1.ª vez <10 % de vida: 60 % de tirarse al suelo 3 s; nadie le apunta | — |
| ○ | Recarga desesperada | 1 vez, recargando con <25 % de vida: recarga instantánea con 1..cargador balas | 25 % en vez de 15 % |
| ○ | Robo de cargador | 30 % al morir un enemigo a ≤220 px: corre al cuerpo y se lleva sus balas (puede pasarse del cargador) | — |

- **Tanda 2 (2026-10-10, ideas propias, 2 por categoría).** Pensadas para funcionar solas y combinar de rebote con otras:

| Cat. | Habilidad | Efecto | Inspiración |
|---|---|---|---|
| △ | Fondo del cargador | Las balas del último tercio del cargador: +25 de daño | Recámaras «calientes» de los shooters |
| △ | Duelo al sol | El primer enemigo que le hace daño es su rival: le apunta, +30 de daño contra él, −10 contra el resto; si cae, el siguiente que le dé | Duelos de western (Red Dead) |
| □ | Segunda piel | Escudo de 15 al empezar (se gasta antes que la vida); la curación que sobra se vuelve escudo (máx. 40); franja azul sobre la barra | Escudos/sobrecuración (Overwatch, Hades) |
| □ | Trinchera | Cada 1,5 s quieto, un saco terrero: −7 de daño recibido por saco, máx. 3; se pierden al moverse (se dibujan) | Coberturas (Gears, XCOM) |
| S | Inercia | Moviéndose gana +10 de evasión/s hasta +25; parado la pierde (−15/s) | Momentum (Titanfall) |
| S | Retirada táctica | Al vaciar el cargador (≥3) salta 70 px lejos del enemigo más cercano y recarga con +25 de evasión | Dash de recarga (Apex, Valorant) |
| ○ | Balas trazadoras | 1 de cada 4 balas es trazadora (estela roja): al acertar marca 2,5 s (+10 de daño recibido de todos) | Trazadoras reales / marcas |
| ○ | Cebo explosivo | Las 2 primeras recargas de cada combate dejan una mina de proximidad a sus pies (25 de daño, radio 60) | Minas de recarga (CoD, TF2) |

- **Órdenes doradas (2026-12-28, `Scripts/UI/golden_orders.gd`).** Son las únicas habilidades que activa el jugador. Un toque y se cumplen, sin elegir objetivo ni confirmar: el juego lo escoge con una regla fija y el botón lo dice antes de pulsar («Protege a 3», «Frena a 2 rivales», «50 % · contra Nakamura»). Si no serviría de nada, el botón está apagado y explica por qué. En este orden, en la barra y en el Códice:

| Nº | Orden | Para qué | Efecto | A quién |
|---|---|---|---|---|
| 1 | Último en pie | Proteger | Bandera 4 s: −20 % de daño recibido y sin supresión | La portadora y sus dos aliados más cercanos (180 px) |
| 2 | Tiempo bala | Frenar | −30 % de cadencia y movilidad 3 s (−15 % a jefes) | Los dos enemigos a la vista con mayor `threat_value` |
| 3 | Cambio de sitio | Rescatar | Intercambio de puestos y escudo del 8 % durante 2 s | El aliado con el que más conviene: el más herido de los dos acaba más lejos del enemigo |
| 4 | Ruleta rusa | Arriesgar | Duelo: una bala, seis recámaras, 50 % para cada uno, sin escudos ni rescates | El enemigo más peligroso que no sea jefe ni esté protegido. No en moto |

  - **Reglas comunes:** legendarias, solo del jugador y una de cada por ejército. Una orden por ronda; la usada descansa dos (`GameStateManager.order_ready`, se guarda con la partida). Salen poco: entre el 1 y el 3 % de las cartas de subida de nivel.
  - **Ritmo:** el combate no se detiene, salvo el duelo (unos 2,6 s: 1,8 de giro, un respiro de 0,25 y el disparo). El tambor da entre 1,5 y 2,5 vueltas en un solo giro que arranca, frena y deja la bala justo delante de quien cae; los retratos se encienden según pasa la bala. Sus piezas se dibujan una vez y solo rotan (`order_fx.gd`): redibujarlo entero bajaba el emulador de Android de 60 a 19 FPS. Sin círculos en el suelo ni sobre las tropas: a quién le afecta lo dice un icono sobre su cabeza que dura lo mismo que el efecto.
  - **Sustituyen** a las tres pasivas del mismo nombre (Ruleta rusa a los 3 s, +40 de daño al quedarse solo y relevo ante un golpe mortal).
  - **Equilibrio:** pulsadas solas a los 1,5 s, una tropa de cuatro, 60 combates: Último en pie 60 %, Tiempo bala 67 %, Cambio de sitio 43 %, Ruleta 57 %; pasiva de referencia (Bala de rebote) 55 %. Margen ±13.
  - **Pruebas:** `_dev/checks/ordenes_test.tscn` y, para ensayarlas sin guardar, `_dev/previews/ordenes.tscn`.
- **Tanda 3 (2026-12-28, `Scripts/Systems/field_tactics.gd`):** 14 pasivas y 12 objetos. También pueden tocarles a los enemigos.

| Pasiva | Efecto |
|---|---|
| A quemarropa | +18 % de daño dentro de 80 px. También sirve con cuchillo. |
| Ataque de oportunidad | Cada 150 px recorridos, el siguiente ataque gana un 25 % de daño. Una sola carga. |
| Batería de emergencia | Empieza con un 6 % de escudo. Al romperlo, frena un 25 % a dos enemigos cercanos durante 2 s. Cada 6 s como máximo. |
| Constitución | +12 % de vida máxima. |
| Corrección de tiro | Cada fallo da +6 de precisión hasta acertar. Máximo +18. La escopeta solo falla si ningún perdigón acierta. |
| Fuego cruzado | +12 % de daño si otro aliado ha alcanzado al mismo blanco en los últimos 1,5 s. |
| Manos rápidas | Cambio de arma un 30 % más rápido. Con una sola arma, +6 % de velocidad de recarga. |
| Piernas ligeras | +15 de movilidad. |
| Punto débil | +0,25 puntos porcentuales de impacto letal con balas. Sin balas, +8 % de daño contra objetivos sin escudo. |
| Rabia contenida | +3 % de daño por cada 10 % de vida perdida, hasta un 21 %. Curarse reduce el beneficio. |
| Reactor inestable | Cada 5 s libera el 20 % del daño sufrido en una onda contra dos rivales cercanos. Máximo por blanco del 15 % de tu vida máxima. |
| Recarga en marcha | Permite recargar caminando al 60 % del ritmo normal. |
| Respirar hondo | Tras 4 s sin recibir daño recupera un 2 % de vida por segundo, hasta un 12 % por ronda. |
| Tirador paciente | Cada segundo sin atacar suma un 8 % al próximo ataque, hasta el 24 %. Recargar cuenta como espera. |

| Objeto | Efecto |
|---|---|
| Armadura reactiva | Al perder un 25 % de vida acumulada, empuja y daña levemente a dos rivales cercanos. Máximo dos veces por ronda. Una corona de chispas señala el alcance. |
| Bolsa de herramientas | +10 % de velocidad de recarga. |
| Botas militares | +18 de movilidad. |
| Cargador ligero | −20 % de capacidad y +25 % de velocidad de recarga. Nunca reduce el cargador por debajo de dos balas. Exige capacidad inicial de tres o más. |
| Casco de acero | +5 de armadura. Reduce a la mitad la probabilidad de impacto letal de bala. |
| Dron de vigilancia | En combate, marca 2 s al primer enemigo que entra en alcance y repite a los 7 s. No revela posiciones durante la planificación. |
| Escudo cinético | Cada 180 px de avance real genera un 5 % de escudo, hasta un 15 % de tu vida. |
| Filo dentado | El cuchillo provoca un 20 % de daño adicional en 2 s. Repetir el golpe renueva el sangrado, sin acumularlo. |
| Granada de humo | Al bajar del 50 % de vida, crea humo durante 2,5 s. Disparar a través resta 15 de precisión a ambos bandos. Un uso. |
| Placas desechables | Los dos primeros impactos normales sobre el soldado hacen un 35 % menos de daño. Las placas saltan al romperse. |
| Pólvora comprimida | +18 % de daño y −15 % de radio para explosivos personales. No altera el cañón del tanque. |
| Reloj averiado | Al bajar del 30 % de vida recupera el 40 % de la vida perdida en los últimos 3 s. Una vez por combate. |

- **Munición inicial aleatoria (2026-10-10):** al empezar el combate cada arma con cargador (>1) tiene un 40 % de salir llena (`troop.START_FULL_CHANCE`); si no, sale con `ceil(cargador × √azar)` balas (`START_AMMO_CURVE` 0,5): lo normal es bastante, a veces medio cargador y alguna vez 1 bala. Afecta a los dos bandos. Da juego a Gatillo del destino, Fondo del cargador, recargas, Robo de cargador, Retirada táctica y Cebo explosivo.
- **Granadas como objeto** (el Word las pone aquí): nuevas **Granada cegadora** (Suprimido 3 s en radio 85) y **Granada de gas** (veneno 36 en 4 s, radio 75), con nube/destello propios (`SkillFX.blast`). Cada tipo de granada lleva su propio temporizador.
- **Señuelos y resucitados** (`meta "summon"`): no cuentan para ganar/perder, no dan monedas ni son bajas, no salen en la reserva ni como candidatos a veterano.
- **Colocación de trampas (2026-12-24, `SkillEffects._trap_spots`):** la de noviembre mordía casi siempre (92 % de los cepos) y ponía mina y cepo en fila delante del mismo enemigo. Ahora cada trampa cae al azar cerca del camino de un enemigo distinto (`TRAP_SHARE`, desviada hasta `TRAP_DRIFT`), una de cada cinco en cualquier fila (`TRAP_LOOSE`), y todas separadas entre sí (`TRAP_GAP`). Medido con `trap_probe` en 180 combates: cepos 55 %, cables 49 %. Con `trap_spread`, mina y cepo en fila 1 de 60 veces. El Saboteador no pierde fuerza en `balance_sim`. Las enemigas siguen en el centro.
- **Colocación anterior (2026-11-11):** antes iban al centro de la tierra de nadie y casi nadie las pisaba (medido en 24 combates: cepos 6 %, cables 7 %). Ahora cada una va delante de un enemigo (primero los que van a andar; entre ellos, los de su carril), sobre la línea hacia el objetivo que elegiría, al 40 % de lo que le falta para ponerse a tiro (entre 46 y 140 px de él) y nunca dos en el mismo sitio. Medido en 40 combates con una sola tropa trampera: cepos 91 % y cables 75 %. **Solo las del jugador** (`ENEMY_TRAPS_ON_PATH = false`): las enemigas siguen en el centro para no subir la dificultad de golpe. El cepo se pisa con los pies (`Mine.TRAP_FEET`). Sonda: `_dev/checks/trap_probe.tscn`.
- **Señuelo sin colisión (2026-11-11):** `collision_layer/mask = 0`, no cuenta para la separación entre compañeros y se dibuja al 72 % de opacidad (`troop.DECOY_ALPHA`).
- Estados nuevos en `troop.gd`: derribado (`stun_left`, tumbado), clavado (`root_left`), haciéndose el muerto (`feign_left`), pánico, robo, condenado (`doom_left`, cráneo con cuenta atrás). Buffs genéricos nuevos: `dodge` y `accuracy` (puntos).
- Prueba visual: `_dev/previews/skills_preview.tscn` (`GROUP` 0–4: cada categoría o todas mezcladas).
- **Antiguas (retiradas, provisional):** Piel dura, Pulso firme, Ojo certero, Sangre fría, Gatillo fácil, Recarga rápida, Velocista, Camuflaje, Cargador ampliado, Instinto veterano, Oficial, Cirujano, Autocuración, Coordenadas precisas, Enlace táctico, Mira láser, Traje ghillie.

**Objetos** (`Resources/Items/*.tres`)
- **Munición: hueco propio** (`TroopCard.ammo`, objetos con `slot = MUNICION`), aparte de los 3 de objetos. *(2026-10-09)*
  - Sin munición especial = **Balas normales** (`ammo = null`).
  - Cargar otra munición **sustituye** a la que tenía, que **se pierde**. «Quitar» la devuelve a la reserva y vuelve a las normales.
  - **Solo afecta a las armas de bala** (`TroopStats.uses_ammo`: `projectile == BALA`). Cuchillo, bazuca y lanzagranadas la ignoran; con varias armas, cada una calcula sus estadísticas aparte. Las claves `poison_pct`, `pierce` y `suppress_hit` se borran fuera de las armas de bala.
  - **4 tipos** *(rehechos el 2026-10-10)*. Regla: cada especial paga un **handicap** por su ventaja; ninguna es siempre mejor que las normales. Todas las especiales son **rareza 1 (10 💰, `Economy.ITEM_PRICE[1]`)**.

    | Munición | Modificadores | Gana… | Pierde… |
    |---|---|---|---|
    | **Normales** (sin objeto) | — | en el caso general: daño completo e inmediato | — |
    | **Venenosas** 🧪 | `damage −35`, `poison 60` | jefes y blancos con armadura o que se curan (+10 % contra un jefe de 500 de vida y 20 % de armadura) | enemigos débiles o con fuego concentrado: el veneno llega tarde y el que queda al morir se pierde (TTK contra 50 de vida: hasta +20 %) |
    | **Perforantes** 🔩 | `damage −15`, `pierce 1` | grupos en fila: con dos enemigos alineados, ×1,7 de daño | un solo blanco: −15 % |
    | **Aturdidoras** 😰 | `damage −25`, `suppress_hit 1.5` | control: cada impacto deja **Suprimido** 1,5 s (−20 de cadencia, −22 de movilidad, −15 de precisión) | −25 % de daño siempre |

  - **Veneno** (`TroopStats.POISON_DURATION` 3 s, `POISON_HEAL_CUT` 0,5; estado `"poison"` en `troop.gd`): cada impacto añade a la **reserva** del blanco el `poison_pct` × su daño (antes de la armadura). La reserva se le resta en ticks de 0,5 s y se vacía en 3 s; cada impacto nuevo reinicia la cuenta (no se suman duraciones). **Ignora armadura** y el envenenado **se cura un 50 % menos**. Como es proporcional al daño, es igual de justo con la escopeta (5 perdigones) que con el rifle o la ametralladora: no hay tope de acumulaciones porque no hace falta. Tinte verde y texto «🧪 Envenenado». El fuego amigo no envenena (ni suprime).
  - **DPS de la ficha** (`estimate_dps`) = directo × (1 + `poison_pct`); `compute` da también `direct_dps` y `poison_dps`.
  - **Tabla de equilibrio** (`_dev/checks/ammo_balance.tscn`; tropa base, daño ×1, precisión a distancia óptima, TTK con daño esperado por disparo; jefe = 500 de vida y 20 % de armadura):

    | Arma | Munición | Directo | Veneno | Total | 2 en fila | TTK 50 | TTK 100 | TTK jefe |
    |---|---|---|---|---|---|---|---|---|
    | Pistola | Normales | 9.1 | — | 9.1 | 9.1 | 4.8 s | 9.6 s | 60.6 s |
    | | Venenosas | 5.9 | 3.6 | 9.5 | 9.5 | 5.0 s | 10.0 s | **54.0 s** |
    | | Perforantes | 7.8 | — | 7.8 | **15.5** | 5.4 s | 10.8 s | 70.8 s |
    | | Aturdidoras | 6.9 | — | 6.9 | 6.9 | 6.1 s | 12.1 s | 80.4 s |
    | Subfusil | Normales | 8.4 | — | 8.4 | 8.4 | 5.7 s | 11.4 s | 71.6 s |
    | | Venenosas | 5.5 | 3.3 | 8.8 | 8.8 | 6.0 s | 11.7 s | **64.5 s** |
    | | Perforantes | 7.2 | — | 7.2 | **14.4** | 6.4 s | 13.1 s | 85.8 s |
    | | Aturdidoras | 6.3 | — | 6.3 | 6.3 | 7.1 s | 14.4 s | 97.3 s |
    | Fusil de asalto | Normales | 9.3 | — | 9.3 | 9.3 | 4.1 s | 9.8 s | 63.3 s |
    | | Venenosas | 6.0 | 3.6 | 9.7 | 9.7 | 4.6 s | 10.0 s | **56.5 s** |
    | | Perforantes | 7.9 | — | 7.9 | **15.8** | 4.6 s | 11.2 s | 74.1 s |
    | | Aturdidoras | 7.0 | — | 7.0 | 7.0 | 5.5 s | 12.6 s | 85.4 s |
    | Escopeta | Normales | 10.5 | — | 10.5 | 10.5 | 2.7 s | 7.6 s | 47.7 s |
    | | Venenosas | 6.8 | 4.1 | 10.9 | 10.9 | 3.0 s | 7.6 s | **43.5 s** |
    | | Perforantes | 8.9 | — | 8.9 | **17.9** | 2.7 s | 7.6 s | 57.5 s |
    | | Aturdidoras | 7.9 | — | 7.9 | 7.9 | 4.0 s | 8.9 s | 65.1 s |
    | Rifle de francotirador | Normales | 10.0 | — | 10.0 | 10.0 | 3.3 s | 6.7 s | 46.8 s |
    | | Venenosas | 6.5 | 3.9 | 10.4 | 10.4 | 3.3 s | 6.7 s | **43.4 s** |
    | | Perforantes | 8.5 | — | 8.5 | **17.1** | 3.3 s | 6.7 s | 56.8 s |
    | | Aturdidoras | 7.5 | — | 7.5 | 7.5 | 3.3 s | 10.0 s | 63.5 s |
    | Ametralladora | Normales | 9.1 | — | 9.1 | 9.1 | 3.3 s | 10.3 s | 64.6 s |
    | | Venenosas | 5.9 | 3.5 | 9.4 | 9.4 | 4.0 s | 10.3 s | **57.6 s** |
    | | Perforantes | 7.7 | — | 7.7 | **15.4** | 3.8 s | 11.5 s | 75.7 s |
    | | Aturdidoras | 6.8 | — | 6.8 | 6.8 | 4.3 s | 12.5 s | 86.2 s |

    Las proporciones son iguales en todas las armas (venenosas 104 % del DPS a la larga, perforantes 85 % / 170 % en fila, aturdidoras 75 %): ninguna arma sale especialmente favorecida.
  - Solo se ofrece munición en las subidas a quien lleva alguna arma de bala. Se guarda en el perfil (`"ammo"`).
- **Objetos:** máximo **3 huecos** por tropa (máx. 1 armadura, sin repetir).
- Lista:
  - Chaleco táctico (+25 de vida, −5 de movilidad)
  - Blindaje pesado (+20 de armadura, −14 de movilidad)
  - Botiquín (una vez, por debajo del 40 % de vida, se cura un 20 %)
  - Inyector de adrenalina (frenético 5 s al empezar)
  - Mira telescópica (+50 de alcance, +12 de precisión)
  - **Equipo de campaña** (`Scripts/Battle/field_kit.gd`, 2026-12-23): se deja en el suelo y se gasta una vez por combate.
    - Bote de humo: al primer daño, +20 de evasión a los aliados de dentro (radio 75, 4 s).
    - Caja de munición: 3 cargas; quien recarga a menos de 130 px termina 2 s antes.
    - Bengala: radio 100, 7 s; los enemigos iluminados quedan marcados con +25 de daño recibido y visibles.
    - Medido (4 contra 4, semillas repetidas y lados cambiados; la lleva una tropa / las cuatro): humo 56 / 82 %, caja 53 / 80 %, bengala 52 / 72 %. Chaleco y adrenalina, una tropa: 56 y 57 %.
    - Alambre de espino: en `_TRIAL_ITEMS`, fuera de la tienda. Mide 53 / 82 %, pero la revisión lo descartó por solaparse con los cepos y el cable trampa.
  - **Granada**
- **Granada:**
  - Cada 6 s, **solo si hay un enemigo a media distancia, entre 70 y 210 px** (primero su objetivo y si no el más cercano en esa franja).
  - Mientras la lanza **no se mueve ni dispara**: guarda el arma, saca la granada, toma impulso, la lanza y vuelve a empuñar. Dura 0,8 s.
  - Hace 30 de daño en radio 70. Si no hay nadie en la franja, espera.
  - Código: `Effects._throw_grenade`, `GRENADE_MIN_RANGE/MAX_RANGE` y `troop.throw_grenade`.

---

## 8. Enemigos y jefes
- Se generan proceduralmente (`battle.gd`, `UnitFactory.make_enemy`).
- Suben de nivel con la ronda: 1 nivel cada 5 rondas, con especialidad desde el Nv. 2.
- **Escalado por ronda:** +4 % de vida y +3,5 % de daño.
- **Número de enemigos:** mínimo de 1 más 1 cada 10 rondas; máximo de 6. La élite tiene más vida, más daño y más enemigos.
- **Jefe:** se dibuja 1,5× más grande (`BOSS_SCALE`; antes 1,8×, con tropas más pequeñas) y su cuerpo físico sigue siendo de 1,8× (`BOSS_BODY`), con ×2,1 de vida y ×1,5 de daño.
  - Animaciones propias: paso pesado con polvo, respiración lenta, retroceso fuerte y caídas de mayor duración.
  - Su nombre lleva «☠».
  - **No se desplaza ni se aturde** por granadas, cohetes ni golpes fuertes mientras está en pie. Conserva el destello de daño y el retroceso de su propia arma. Al caer sí sale despedido.
  - El arma blanca mide su alcance desde el borde de los cuerpos (`troop._body_reach`), así que llega a un jefe desde cualquier lado. También mejora contra tropas normales situadas justo encima o debajo, donde antes empujaba sin golpear.
  - Las tropas usan el modo de movimiento flotante: un cuerpo ya no arrastra a otro al rozarlo.
  - El cable trampa y el cepo sí afectan a los jefes.
- **Refuerzo inicial** (`battle.early_boost`): las batallas normales suben hasta un 25 % de poder entre las rondas 4 y 10 (un 12 % más de vida y de daño) y vuelven a la curva base en la 20. La élite recibe la mitad de ese refuerzo. No afecta a la ronda 1 ni a los jefes. Un pelotón medio triplicaba el poder de la oleada en esas rondas.
- **Armas de choque:** quien nace con cuchillo o escopeta los conserva aunque su especialidad prefiera otra arma. Antes quedaban en un 12 % y la oleada se plantaba a distancia; ahora la mezcla se parece a la de los reclutas (31 %).
- **Recetas con sinergia** (`LevelUpSystem.ENEMY_KITS`): desde la ronda 15, uno de cada tres enemigos (`UnitFactory.ENEMY_KIT_CHANCE`, 0,35) elige primero habilidades y objetos de una misma idea según su arma (dos recetas por familia: por ejemplo, ametralladora atrincherada o de cinta larga). Cuando se acaban las piezas de la receta, sigue al azar. Los demás enemigos y los jefes no la usan. El presupuesto de poder de la oleada no cambia.
- **Medición** (`_dev/checks/wave_sim.tscn`, semillas repetidas y lados cambiados):
  - Con la misma oleada en ambos lados, los dos avanzan igual (220 y 220 px en 4 s). La IA no distingue bandos.
  - Avance enemigo en 4 s con las armas de choque: ronda 10, de 148 a 206 px; ronda 20, de 164 a 168 px.
  - Victorias del pelotón simulado (160 combates por celda; margen de ±3 a ±8 puntos según la fila):

    | Batalla y ronda | Sin el cambio | Con el cambio |
    |---|---|---|
    | Refuerzo, normal 4 · 7 · 10 | 97,5 · 96,9 · 98,1 % | 96,3 · 94,4 · 95,0 % |
    | Refuerzo, élite 4 · 7 · 10 | 89,4 · 93,1 · 93,1 % | 85,6 · 91,9 · 90,6 % |
    | Recetas, normal 20 · 30 | 98,8 · 85,0 % | 95,0 · 85,0 % |
    | Recetas, élite 20 · 30 | 88,1 · 65,0 % | 87,5 · 60,6 % |

  - Se descartaron el refuerzo completo en élite (79,4 % en la ronda 4) y las recetas en la mitad de los enemigos (56,3 % en la élite de la 30). Un bando entero con receta gana el 70,6 % a otro igual sin ella en la ronda 30.
  - Se probó colocar al enemigo por tipo de arma y se retiró: no avanzaba más.
  - Límites: pelotón simulado sin bajas acumuladas, medallas ni colocación pensada. Las cifras comparan versiones; no predicen la dificultad para una persona.

---

## 9. Meta-progresión y perfil (`ProfileManager`)
- **Archivo:** `user://profile.json`, o `profile_dev.json` en el editor (la primera vez el editor **copia** el perfil del juego, nunca lo mueve). `SAVE_VERSION 2`.
- **Guardado seguro (2026-12-19):** se escribe en `.tmp`, el anterior queda como `.bak` y se renombra. Si el principal está dañado se carga el `.bak`. Un perfil de una versión futura se carga pero no se sobrescribe.
- **Qué guarda:** veteranos, medallas, rangos de especialidad, especialidades desbloqueadas y listas, e hitos.
- **Veteranos (Cuartel / tubos criogénicos):**
  - Al **ganar al Jefe Final** eliges una tropa de la run, incluso caída, para guardarla.
  - Al pulsar «Guardar» **te pide el nombre del veterano** (propone el que tenga, que se puede cambiar antes en la ficha): máximo 16 letras, no puede estar vacío. En PC se escribe con el teclado (Intro guarda, Esc cancela) y en móvil sale el teclado del sistema (`LineEdit.virtual_keyboard_enabled` + `edit()`).
  - Hay **6 tubos** (`ProfileManager.VAULT_SIZE`). Con todos llenos, eliges a quién sustituye o no guardas a nadie.
  - Con los seis tubos llenos se abre el hangar del **Modo Infinito**. Cada partida usa copias de los veteranos y un guardado independiente.
  - **Formación.** Toca dos retratos para intercambiar puestos. Salen los seis primeros. Cuando cae el último del grupo, entran hasta seis más en las posiciones de salida. Los supervivientes del otro bando conservan el daño. Todo el ejército regresa en la ronda siguiente.
  - **Economía.** La expedición empieza con 3 PM. Cada victoria suma 7 monedas además de las bajas y 4 PM más 1 por cada seis bajas. Contratar cuesta 12 + n × (4 + n) monedas, con n igual al número de reclutas ya comprados. No hay límite fijo. Las fichas admiten nivel 10, especialización y tres objetos, aparte de la munición.
  - **Dificultad.** Cinco enemigos al empezar y uno más cada dos rondas, en grupos de hasta seis. El poder por enemigo toma como referencia la media inicial de los seis veteranos. Empieza en el 56 % y aumenta 2,2 puntos porcentuales por ronda. Cambiar la primera línea no altera el presupuesto enemigo.
  - **Tres vidas.** Perder o interrumpir una batalla resta una vida y repite la ronda. Salir en planificación permite continuar sin penalización. Al agotar las vidas se cierra la expedición y desaparecen sus reclutas.
- **Ayuda del cuartel**. La visita se ofrece al entrar por primera vez. Al terminarla o saltarla, se puede repetir desde **Radio → Configuración → Interfaz → Repetir visita**. Esta opción solo aparece en el cuartel y es independiente del tutorial de batalla.
- **Configuración** (`settings_panel.gd`, pestañas Vídeo / Audio / Interfaz; también desde el menú de pausa): modo de ventana (ventana, completa exclusiva, sin bordes, maximizada), monitor, resolución según el monitor (16:9, 16:10, 21:9, manteniendo la proporción; ventana redimensionable que se recuerda; la que no cabe con su barra de título se maximiza; a pantalla completa enseña la del monitor y no se elige; en la completa el ratón no sale del juego mientras tenga el foco y sin bordes sí; prueba: `_dev/checks/ventana.tscn`), VSync (no / sí / adaptativo), límite de FPS (incl. «igual que el monitor»), contador de FPS, escala de interfaz 80–120 %, 100 % de serie, volúmenes General/Música/Efectos (buses `Music` y `SFX`, aún sin sonido). Los cambios de modo/resolución/monitor piden confirmación y se revierten a los 10 s. En **Ajustes → Pruebas → Desbloquear todo**, una pulsación activa las especialidades, sus rangos disponibles, los hitos de especialidad. Añade 999 medallas una sola vez por perfil. Borrar la partida y desactivar el guardado siguen disponibles solo en depuración.

---

## 10. Interfaz y arte

**Paleta y fuentes**
- La paleta y los componentes están en `Scripts/UI/ui_kit.gd`: `panel`, `label`, `icon_rect`, `icon_label`, `set_weapon_icon` y `make_recruit_card(card, w, show_weapon_stats)`.
- Fuentes (OFL): Cinzel y EB Garamond para el Códice; Share Tech Mono para las fichas de tropa.

**Tutorial de la primera batalla** (`battle_tutorial.gd`, rehecho el 2026-12-22)
- Cinco pasos: colocar una tropa, cambiarla de casilla, abrir su ficha, abrir la Intendencia y combatir. Cada uno avanza cuando la persona hace la acción; no hay botón «Siguiente».
- Una mano agarra, lleva y suelta un soldado de muestra hasta la casilla iluminada. A su lado, un ratón enciende el botón que toca. En pantalla táctil los textos hablan del dedo.
- El resto de la pantalla queda oscuro y no responde. Se aparta mientras hay un menú abierto. Se ve una vez por perfil (`battle_tutorial_done`).

**Ficha de tropa** (`troop_detail_panel.gd`, rehecha el 2026-10-09)
- Se abre al pulsar una tropa: del tablero, de la reserva o un veterano del Cuartel. Es compacta (900 px), con paleta oliva, caqui y latón, títulos en `ShareTechMono` y esquinas de visor.
- **Cabecera:** retrato, nombre, nivel (NV n), especialidad, 💰/⭐ y cerrar.
  - **Renombrar:** al tocar el nombre (o el lápiz pequeño a su lado) se vuelve un campo de texto en el mismo sitio, con el nombre seleccionado. Intro o tocar fuera guarda; Esc cancela solo la edición (no cierra la ficha). Máximo `TroopCard.NAME_MAX_LEN` (16) letras, sin espacios en los extremos; si queda vacío se queda el anterior (`TroopCard.clean_name`). En móvil sale el teclado del sistema.
  - Durante la run emite `roster_changed`: se actualizan al momento la tarjeta de la reserva y el rótulo encima de la tropa. Al terminar la run, el diálogo del veterano propone el nombre actual.
  - En el **Cuartel** también se puede (el veterano es tuyo): emite `vault_card_changed` y se guarda en el perfil.
- **Columna izquierda:**
  - **Arsenal:** celdas con icono y nombre; la principal tiene borde verde y la etiqueta PRINCIPAL; ★n es el nivel de mejora y ▲ avisa de que se puede mejorar. Con «+» se añade un arma de la reserva.
  - **Munición:** un hueco propio, **solo con el icono** (de forma distinta a los objetos: redondeado y azul). Cada munición tiene su icono de 3 cartuchos con la punta de su color y un distintivo (gota verde con burbujas, escudo, rayo; las normales, sin distintivo): `Assets/Items/Ammo/*.png`, generados con `_dev/art/gen_ammo_icons.py` y puestos en el `icon` de cada `.tres`.
  - **Objetos:** 3 celdas con icono y nombre. «+» sale si hay algo equipable en la reserva; «—» si no hay nada.
  - **Estadísticas:** cuadrícula de 6×3 con **todas**, aunque valgan 0 (salen atenuadas): vida, daño, impacto (daño por impacto), cadencia, precisión, óptimo (distancia óptima), alcance, cargador, recarga, movilidad, evasión, armadura, perfora, veneno (DPS del veneno), supresión, explosión, curación y DPS.
- **Columna derecha:**
  - **Especialidad:** nombre, familias afines como etiquetas y la pasiva (al tocarla, una tarjeta con afinidad y sinergia).
  - **Habilidades:** celdas **iguales** en 2 columnas, con ×N si se repite.
- **Pie:** «Retirar a la reserva» (solo si está en el tablero) y «Subir a Nv. n · ⭐ x». En el Cuartel sale «Eliminar veterano» (mantener pulsado y confirmar).
- **Sin textos de ayuda fijos y sin tooltips** (no se duplica la información): al hacer **clic o tocar** (móvil) cualquier arma, munición, objeto, estadística, pasiva o habilidad sale una **tarjeta flotante** con la explicación y las acciones: hacer principal, mejorar el arma, quitar, cargar munición o equipar desde la reserva. La tarjeta se cierra al tocar fuera o con Esc.
- Vista previa de varios estados: `_dev/previews/detail_preview.tscn` (guarda `detail_*.png` en `_dev/shots/`).
- Renombrado: `_dev/checks/rename_test.tscn` (comprobaciones ✔/✘ y `rename_*.png`) y `_dev/previews/rename_boot.tscn` (como `dev_boot`, pero deja escribir con `game_manage input_key`).

**Centro de mando** (`command_center.gd`)
- Sala ilustrada (`Assets/CommandCenter/`) con zonas clicables (`cc_hotspot.gd`). Rehecha pieza por pieza el 2026-12-24 con el dibujo del resto del juego: contorno azul oscuro, colores planos con una sombra y una luz, y rótulos con la letra del título. Los objetos, su sitio y su función no cambian. Los colores van apagados a propósito (paleta de `kit.py`): la sala no debe competir con la interfaz, y cada objeto tiene pocos pilotos.
- Cartel **SALIDA** para volver al menú (deja libre la esquina del contador de FPS). Cartel «BAHÍA CRIOGÉNICA».
- **Cada objeto son dos partes:** la imagen fija (`cc_hotspot.gd`) y su parte viva (`Scripts/UI/CommandCenter/*_life.gd`, sobre `CCLife`): pilotos, agujas, pantallas y piezas que se mueven. `CCLife` recibe `hover` (0 a 1), `kick` (pulsación) y `deny` (no se puede). Las dos partes se aclaran a la vez.
- **Ratón:** al entrar, el objeto crece un poco, se perfila y se anima; al pulsar se hunde; al salir vuelve con suavidad. La puerta cerrada y la cápsula vacía dicen que no con un temblor. Solo responde el dibujo, no su rectángulo.
- **Luz de la sala** (`lamp_life.gd` y `lamp_light.png`): la lámpara de MANDO CENTRAL cuelga de la viga del techo, por delante de la tubería y sin tocarla. Su luz se suma a la pared, respira despacio y parpadea un instante cada 9–20 s.
- **Baliza del hangar:** roja y apagada en reposo. Se enciende al confirmar la entrada o cuando se niega el acceso con `door_life.alarm(segundos)`, que también servirá para futuras animaciones.
- **Mesa táctica centrada en la sala** (eje x = 960, el punto de fuga del suelo): si se mueve de ahí, parece torcida.
- **Terminal:** la pantalla va mostrando el emblema de cada especialidad. **Radio:** cada pocos segundos busca otra frecuencia.
- El fondo (`bg_room.png`, 3413 × 1920) sobra por los cuatro lados: en 21:9 y 4:3 se ve más sala, no franjas.
- **Bahía de seis cápsulas.** Los soldados flotan despacio, cada uno a su ritmo. Ejes cada 122 px desde x = 102. La tubería acaba en un codo con bridas y una caja de conexión en la pared, a la derecha de la última cápsula y por encima del ala del emblema, que queda entera.
- **Arte:** `_dev/art/base/` (un guion por objeto; paleta y piezas comunes en `kit.py`) escribe el SVG en `svg/` y el PNG en `Assets/CommandCenter/` con Chrome sin ventana, a 1,5 veces la medida de la sala. Después, `bash _dev/art/base/importar.sh` (importa con mipmaps). Si se mueve algo que tenga parte viva, hay que cambiar también sus medidas en el `_life.gd`.
- **Comprobar:**
  - `bash _dev/checks/base_sala.sh --pieza=war_table` (o `specialty_terminal`, `hangar_door`, `archive`, `radio_station`, `exit_sign`, `tubo`; con `--llena` y `--abierta`): reposo, ratón encima y pulsado, ampliado. `--sala --ancho=2560 --alto=1440`: la sala entera.
  - `godot --fixed-fps 60 res://_dev/checks/cryo_bay.tscn`: encaje y clic en las seis cápsulas y en la salida.

**Barra de la ventana** (`window_frame.gd`)
- En Windows y modo Ventana, el juego dibuja su propia barra (36 px, azul con filo dorado): icono, título y minimizar, maximizar y cerrar. Se arrastra, se maximiza con doble clic y se estira desde los bordes. En pantalla completa y sin bordes no existe.
- El juego se coloca debajo con `global_canvas_transform`: **`get_window().size` incluye la barra**. Para la medida del juego, `SettingsManager.game_size()`. Una captura de pantalla también la incluye (ver el fundido de `intro.gd`).
- Al no tener marco de Windows, no hay ajuste a media pantalla (Win + flechas).
- Comprobar: `_dev/checks/ventana.tscn`.

**Códice** (`codex_panel.gd`)
- Un **libro** que se abre desde la tapa. Capítulos en orden: Habilidades → Objetos → Armas → Especialidades.
- Doble página: a la izquierda las casillas, a la derecha la «Ficha de campo».
- Paso de hoja animado; salta varias hojas seguidas al cambiar de capítulo.
- Se maneja con ←/→, la rueda, Esc y las cintas de marcapáginas (A/D eliminadas).
- Arte en `Assets/Codex/`, generado con `_dev/art/gen_codex_book.py`.

**Terminal de especialidades** (`specialty_tree_panel.gd`)
- **Blíster de juguete** (2026-12-23; antes un estuche de madera). La especialidad se vende como una figura de colección: cartón impreso con percha y clavo, tablero perforado detrás, burbuja de plástico con la tropa en su peana y cuatro piezas en sus huecos, una por rango. Todo se dibuja por código y se tiñe con el color del oficio.
- Cada pieza dice qué hace, cuánto cuesta y qué falta: **Conseguida**, **Conseguir** (dorado) o «Antes, la pieza II». Un pespunte une las conseguidas. Debajo, «Ahora hace» resume lo que la tropa hace con lo comprado.
- Abajo, una tira de cromos con las siete especialidades y sus cuatro puntos de progreso. Las bloqueadas se ven en silueta y explican cómo conseguirlas.
- Una mejora sin contenido aparece como «En preparación» y no se puede comprar. Al rellenar su nodo en `SpecialtyProgression` pasa a ser comprable sin tocar el panel.
- Prueba: `godot --fixed-fps 60 res://_dev/checks/specialty_panel.tscn -- --capturas` (también `--qhd` o `--estrecha`). Recorre las 7 especialidades, los 5 nodos y 4 perfiles, y comprueba que ningún texto se sale, la compra, la activación y el cierre.

**Mapas de batalla** (`Scripts/Battle/Biomes/`, 2026-12-23)
- Ocho: **pradera, nieve, desierto, bajamar, laboratorio, volcán, vacío dimensional y mercado de neón**. `Biome` es la base (cielo, horizonte, suelo en perspectiva, motas y luz) y cada mapa añade su decorado y su vida propia.
- Cada partida los baraja (`GameStateManager.map_seed`, guardado con la partida) y dura **dos rondas en cada uno**. En la segunda cambia la hora o el tiempo. El decorado también varía entre partidas. La primera batalla del tutorial siempre es en la pradera.
- El suelo jugable (`Biome.FLOOR`) tiene poco contraste y no lleva bultos: el decorado va en el horizonte y en los márgenes. Son solo ambiente, no cambian las reglas. La tiza de las casillas es oscura en todos los mapas: con la clara (neón y volcán hasta el 2026-12-24) el damero no se distinguía y la cuadrícula parecía plana.
- Ver uno: `bash _dev/checks/mapa.sh --mapa=volcan --turno=1 --partida=3`. Todos, con su coste de GPU y de carga: `_dev/checks/maps_sheet.tscn`.

**Tropas animadas y vestuario**

La [guía de animación](ANIMACION_RECLUTA.md) describe la edición, los anclajes y los ensayos reproducibles. Para comprobar un cambio abre [el laboratorio](../previews/laboratorio.tscn) con F6.

- El menú, las fichas y la batalla comparten `TroopRig`. La ropa de `figurine_art.gd` separa chaqueta, cinturón y pantalón. `troop_wardrobe.gd` combina ocho tonos de piel, cinco colores de pelo, seis cortes y las siete especialidades. La cabeza tiene un perfil recogido bajo casco o capucha. El identificador de apariencia se conserva en las partidas.
- `troop_leg.gd` interpola doce poses por vuelta, con dos pistas de apoyo y medio ciclo de desfase. Los pies y las rodillas conservan el orden al reflejar la figura. El jefe acorta el paso y acentúa la pisada. Las manos se anclan al arma y los dos huesos del brazo resuelven el codo.
- `WEAPON_RIG` registra empuñadura, apoyo, bocacha y retroceso. Las recargas siguen la fase real del cargador. El cuchillo y los puños usan impulsos de cuerpo a cuerpo. El intercambio de armas pasa por una posición común y el proyectil de granada nace al soltarla.
- **Especialistas (2026-12-23):** cada oficio se reconoce por la silueta (cabeza, espalda y cintura) y conserva el color del bando. Capas de espalda, pecho, hombros y cintura en `troop_wardrobe.gd`. Hoja de comparación: `_dev/checks/specialists.tscn`.
- La muerte parte de la pose actual. Hay doce trayectorias de caída, reacciones en seis zonas del cuerpo, derribo por explosión, baja ya tumbado, salto, seis celebraciones y seis salidas. Las trampas predicen el movimiento con `target_score`.
- En la intro, las botas, chaleco, casco, gafas y arma se montan sobre el mismo personaje que en combate. Al pulsar Jugar, el guía corre hacia la tienda y se abre la vista de la mesa táctica. La música y los efectos siguen reservados para una incorporación posterior según [AUDIO.md](AUDIO.md).

**Armas e iconos**

- `equipment_art.gd` comparte el dibujo lateral del arma entre inventario y campo de batalla. El [catálogo de arte](ARTE_CODICE.md) contiene el resto de ilustraciones, incluidas las habilidades de veteranos. `CategoryBadge` usa los símbolos de daño, tanque, movilidad y trampas y munición.
- Los PNG originales de armas y piezas de tropa se retiraron el 2026-12-22: todo se dibuja por código. Un `SpecialtyData.texture` explícito activa la ruta de sprite fijo. Las especialidades del catálogo usan el esqueleto.

**Explosión** (`CombatFX.explosion`)
- Rehecha el 2026-12-22 (`fx_explosion.gd`): la estrella de picos anterior no parecía una explosión.
- Fogonazo muy corto, bola de fuego con un solo contorno que se enfría hasta ser humo y sube, onda y polvo a ras de suelo, brasas, cascotes y una mancha quemada que dura 2,6 s.
- El tamaño visual se limita a 62 px de radio para no tapar el combate. El radio de daño no cambia.

**Habilidades y granadas**
- Trinchera monta una barricada delante del soldado: tres sacos, luego dos y luego uno. Si cambia de lado o lo desplazan, la vuelve a montar. Al avanzar se desmonta. Los valores de la habilidad no cambian.
- Cepo, mina, estacas del cable, gas, cegadora, estrellas de aturdido, calavera y gota usan ilustraciones con el contorno del juego (`fx_art.gd`). El cepo se ve cerrado sobre el tobillo mientras retiene. Minas y cables se dibujan bajo las tropas.

---

## 11. Estructura del código (lo importante)

**Autoloads**
- `Scripts/Autoloads/`:
  - `game_state_manager.gd`: run, monedas, PM, ejército, tipo de ronda, recompensas y `run_medals`.
  - `profile_manager.gd`: perfil y veteranos.
  - `event_bus.gd` y `settings_manager.gd`.

**Sistemas** (`Scripts/Systems/`)
- `economy.gd`: todas las constantes de economía.
- `game_content.gd`: catálogo **explícito** de contenido. Si se añade un `.tres`, hay que añadirlo aquí.
- `troop_stats.gd`: `compute(card, weapon)`, que da las estadísticas finales y el DPS estimado.
- `effects.gd`: pasivas, objetos y habilidades con efecto en combate, mediante ganchos (`on_fight_start`, `on_process`, `on_before_shot`, `on_hit`…).
- `level_up_system.gd`, `shop_system.gd`, `unit_factory.gd` (reclutas, enemigos y precios), `specialty_progression.gd`.

**Recursos** (`Scripts/Resources/`)
- `TroopCard`: estado persistente de una tropa (nivel, armas, objetos, habilidades, especialidad y niveles de arma).
- `WeaponData`, `ItemData`, `SkillData`, `SpecialtyData`.

**Tropas y batalla**
- `Scripts/Troops/troop.gd`: `CharacterBody2D` con la IA de combate, el disparo y la muerte.
- `troop_rig.gd`: el muñeco animado.
- `Scripts/Battle/`: `battle.gd` (fases, oleadas y fin), `bullet.gd` (proyectiles, desvío, fuego amigo, explosiones), `combat_fx.gd` (textos, explosión, destellos y reparto de impactos), `deployment_grid.gd`, `enemy_heatmap.gd`, `mine.gd`.

**Interfaz:** `Scripts/UI/`, una escena por pantalla. `pause_menu.gd` es el autoload del menú de pausa.

**Batalla y tropas (2026-12-19):**
- `battle.gd` es `class_name BattleController`; `BattleController.troops(tree)` da la lista de tropas vivas cacheada por paso de física: úsala en vez de `get_nodes_in_group("troops")` en código que corre cada frame.
- La física se interpola (`physics/common/physics_interpolation`): cualquier teletransporte de tropa, proyectil o invocación debe llamar a `reset_physics_interpolation()`.
- `troop.gd` entra en el grupo `troops` en `_enter_tree` (antes de `_ready`) para que la batalla conecte su señal `died`.
- `troop.gd` delega la UI de barras/etiquetas/hover y el arrastre de planificación en componentes de `Scripts/Troops/` (ver ahí).

**Restos sin uso:** borrados el 2026-12-19 (`StateMachine`, `Troops/States`, `hub`, `item_inventory_ui`). El 2026-12-24 se borraron además las funciones, señales y constantes que nadie llamaba, el campo `emoji` de armas, objetos y habilidades, los generadores del Centro de mando antiguo y las carpetas vacías `Data` y `Assets/Effects`. `Assets/Audio` se conserva: el sistema de audio busca ahí sus archivos.

---

## 12. Desarrollo, pruebas y publicación

**Gráficos y rendimiento del menú en PC**

- Se usa el renderizador **Mobile** con **D3D12 en Windows**. En Android se conserva Compatibility. El juego es 2D y no necesita las funciones 3D de Forward+. Se mantienen las alternativas automáticas de Godot para Vulkan y OpenGL 3 si falla el controlador principal.
- Se deja la elección de GPU a Godot y al sistema, sin fijar un índice que podría corresponder a otra tarjeta en otro PC. En Windows, el ejecutable incluye `NvOptimusEnablement` y `AmdPowerXpressRequestHighPerformance`. En el portátil con Radeon integrada y NVIDIA dedicada, `RenderingServer.get_video_adapter_name()` devolvió **NVIDIA GeForce RTX 3050 Ti Laptop GPU**. La selección automática permite usar una integrada si es la única disponible. Una preferencia de Windows o del controlador puede alterar la selección.
- En `frontline.gd` se conservan las órdenes de dibujo del paisaje. Se desplazan las nubes y cada sombra sigue a su tropa. Se mantienen los doce combatientes, sus animaciones y la simulación. Antes, cada fotograma reconstruía también montañas, árboles y terreno.
- Medición histórica anterior al nuevo esqueleto, con Godot 4.7.2 en ventana, foco activo, VSync desactivado y `Engine.max_fps = 0`. Se contaron fotogramas durante 4 s tras 0,65 s de calentamiento. A 1280 × 720 se pasó de 64 a 293 FPS y a 1920 × 1080 de 66 a 325 FPS. Las rondas aleatorias introducen variación. En la comparativa de controladores con el paisaje optimizado a 720p, Mobile con D3D12 dio 338 FPS, Mobile con Vulkan 305, Forward+ con D3D12 295, Forward+ con Vulkan 284 y Compatibility con OpenGL 185.
- Para repetir la medición, abrir `Scenes/UI/main_menu.tscn`, comprobar el adaptador y el foco y dejar visible la ventana. Con «Ahorro en segundo plano» activado (viene desactivado), al perder el foco se aplica el límite de 15 FPS. Al recuperarlo se restablece el límite elegido.

**Norma de trabajo:** ya **no se escriben tests automáticos** (el usuario lo pidió); se borraron todos.
- Para probar se usa `_dev/previews/anim_preview.tscn`: una tropa con cada arma (algunas con granada, una con dos armas y dos Vigías) contra enemigos y un jefe.
- También `_dev/previews/dev_boot.tscn`, que monta una run con 3 reclutas y salta a la batalla.
- **Carpeta `_dev/`** (no forma parte del juego): `docs/` (este GDD, guías, norma de desarrollo, `historico/`), `previews/` (escenas para ver cosas sin jugar), `checks/` (comprobaciones puntuales antiguas), `tools/` (generadores de contenido), `art/` (generadores de arte), `shots/` (capturas, ignorado), `release/` (builds).

**Con la IA:**
- Se trabaja con el MCP de Godot (`godot-ai`): `project_run custom`, `editor_screenshot source=game`, `logs_read source=game/editor` y `filesystem_manage scan/remove`.
- La IA usa una shell en el VM del usuario. Ahí no se puede borrar con `rm` en la carpeta: se usa `filesystem_manage remove`, que manda a la papelera.

**Arte:** el Centro de mando sale de `_dev/art/base/` (SVG con Python y Chrome); el libro, la munición y la marca, de los guiones PIL de `_dev/art/`; tropas y armas son SVG en `figurine_art.gd` y `equipment_art.gd`. Los temporales van a `_dev/shots/`, que está ignorado en git.

**Builds:**
- Al abrir `_dev/release/release_runner.tscn` en el editor (escena `@tool`), se ejecuta `job.json` y se escribe `result.json`. Hace una copia limpia en `%TEMP%`, quita `_mcp_game_helper` y exporta Windows, Linux y Android. También existe `_release/build.bat`.
- Godot de Windows: `C:/Program Files (x86)/Godot_v4.7.2-stable_win64.exe/…`. JDK 25 y Android SDK en `%LOCALAPPDATA%\Android\Sdk`.
- **Keystore de Android:** `…\proyectos\tropas-keystore\tropas-release.keystore`, alias `tropas`. **La contraseña nunca se lee ni se imprime:** solo la usan bats temporales que se autoborran.

**GitHub:**
- `gh` está en `~/bin/gh` dentro del VM, con login por device-flow (puede caducar). Nunca guardar el token en el proyecto.
- El VM bloquea `uploads.github.com`: los assets de las releases se suben con `curl.exe` de Windows desde un bat que se autoborra.
- Los commits van con autor `adry2342 <65015949+adry2342@users.noreply.github.com>`.

**Versionado:**
- Se sube el último número (0.7.2 → 0.7.3…), o el del medio con un cambio grande (0.8.0), en `project.godot` y `export_presets.cfg`, junto con `version/code` de Android.
- Hay que actualizar `CHANGELOG.md` (formato Keep a Changelog) y el README, que lleva capturas en `docs/img`.
- La release se publica en GitHub como **release normal**, no pre-release, con los ejecutables de Windows, Android y Linux, el zip del proyecto y `SHA256SUMS`.
- Última publicada: **v0.8.1** (2026-12-28).

**Probar en Android sin teléfono:**
- Emulador oficial con el dispositivo virtual `Tropas_Pixel8` (Pixel 8, Android 16). Arrancarlo con `emulator -avd Tropas_Pixel8 -no-window -gpu host`: con la gráfica por software, Godot solo enseña una pantalla gris.
- El emulador es x86_64. Para el día a día se exporta una copia con `architectures/x86_64=true`; el APK publicado (ARM64) también se instala, traducido y más lento, y sirve para comprobar la actualización desde la versión anterior.
- Con ese APK traducido los emojis de color salen en blanco (💰, 🏛): Godot encuentra la fuente y el ancho, pero no el dibujo. En x86_64 se ven bien. **Mirarlo en un teléfono real**; si también falla allí, hay que cambiarlos por iconos dibujados.
- Los FPS del emulador no valen como medida: cada orden gráfica se traduce y cuesta de 10 a 40 veces más que en el PC. Sirve para comparar antes y después.
- Repasar siempre: «Atrás» en cada ventana, salir y volver en pleno combate, y pantallas 20:9, 16:9 y 4:3. `UiKit.safe_margins` descuenta las franjas negras del combate.
- Android avisa dos veces de cada «Atrás», y dentro de `_notification` no se pueden añadir nodos: hay que aplazarlo (`PauseMenu`, prueba `escape_menu`).

---

## 13. Historial resumido

- **v4:** combate táctico (carriles, distancias por arma, precisión por distancia, explosiones con caída). Economía más lenta, para partidas de unas 30 rondas.
- **v5:** veteranos (5 tubos), perfil persistente y configuración de vídeo.
- **v6:** sistema de especialidades nuevo (Soldado, Doctor, Radioperador, Francotirador; Mecánico, Infiltrado y Saboteador sin mecánica).
- **v7 / 7.1 / 7.2:** Centro de mando, árbol de especialidades, hitos y desbloqueo manual, candidatos de victoria y sección PRUEBAS.
- **v0.7.2:** primera release pública en GitHub.
- **v0.7.3 (2026-10-08):**
  - Medallas al derrotar a cada jefe.
  - Códice como libro y terminal CRT de especialidades (sustituido el 2026-12-22 por un estuche de insignias y el 2026-12-23 por el blíster).
  - Cartel SALIDA.
  - Tubos criogénicos corregidos.
  - Varias armas por tropa.
  - Tests eliminados.
  - Licencia y README con autores.
- **v0.7.4 (2026-10-09):**
  - Tropas animadas con piezas y brazos (andar, disparar, recargar, cambiar de arma, granada, muerte; jefe con animaciones propias).
  - Arte e iconos nuevos de las armas en toda la interfaz.
  - Lanzallamas eliminado.
  - Escopeta con daño acumulado por perdigón.
  - Granada solo a media distancia y con animación de lanzamiento.
  - Recargar exige estar quieto.
  - Nombre y nivel encima de la barra (siempre en planificación, al pasar el ratón en combate).
  - Explosión nueva.
  - Nombre del veterano al guardarlo, escrito con teclado.
  - Primer recluta con vida fija, sin objeto y sin estadísticas del arma en la ficha.
  - **Francotirador → Vigía (En guardia + disparo de reacción)**, con id `vigia` en todo el código.
  - **Habilidades libres para todos**; se borraron los restos (Zapador, Municionero, `troop_data`, objetos `Unique`).
- **Sin publicar (2026-10-09), después de 0.7.4:**
  - Brazos y manos rehechos (IK de dos huesos, puños encima del arma, mangas limpias); el subfusil pasa a dos manos.
  - Munición con hueco propio (normales, punta hueca, incendiarias, perforantes y **aturdidoras**); solo en armas de bala; sustituye a la anterior.
  - Suprimido también baja la cadencia un 20 %. Se borró la habilidad Bala perforante.
  - Pruebas de munición: `_dev/checks/ammo_test.tscn`; equilibrio: `_dev/checks/ammo_balance.tscn`.
  - Animaciones de agarre rehechas otra vez (arma manda, sin transparencias, muerte con brazos sueltos).
  - **Ficha de tropa rehecha:** compacta, hueco de munición solo con icono, objetos con icono y nombre, estadísticas en cuadrícula, habilidades uniformes y explicaciones en tooltip o tarjeta al tocar.
  - **Renombrar tropas** desde la ficha durante la run (y en el Cuartel): tocar el nombre o el lápiz, Intro guarda, Esc cancela; límite de 16 letras compartido con el veterano (`TroopCard.NAME_MAX_LEN`).
  - **Munición rehecha (2026-10-10):** las incendiarias pasan a **venenosas** 🧪 (−35 % de daño directo; veneno del 60 % del daño de cada impacto en 3 s, ignora armadura, −50 % de curación al envenenado; estado `"poison"`, tinte verde; desaparece todo lo de quemadura, también `WeaponData.burn_*`). **Fuera las de punta hueca.** Perforantes con handicap (−15 % de daño). Las 3 especiales a rareza 1. Icono nuevo de las venenosas (`gen_ammo_icons.py`) e iconos puestos en el `icon` de cada `.tres`. Tabla de equilibrio: `_dev/checks/ammo_balance.tscn`.
  - **Fuera el golpe crítico** en todo el juego (stats, armas, textos «¡Crítico!»/«¡En la cabeza!», contador). El impacto letal se queda. Rehechas: Ojo certero (+6 % daño), Sangre fría (+8 % daño, +5 % precisión), Instinto veterano (+6 % daño, +5 % esquiva), Mira láser (+15 % precisión), Mira telescópica (+15 % alcance, +12 % precisión); Vigía: reacción +50 % de daño y +20 % de daño a suprimidos/marcados. La ficha cambia Crítico/× Crítico por Impacto y Óptimo.

---

  - **Estadísticas en puntos (2026-10-10):** fuera los % de todas las estadísticas y modificadores (ver `3 «Estadísticas en puntos»). Claves `*_pct`/`health_flat` → `health, damage, fire_rate, range, magazine, reload, move_speed, aoe, poison, heal`. Alcance, cargador, recarga, movilidad y radio pasan a valores fijos (mira telescópica +50, cargador ampliado +3, recarga rápida −0,5 s, velocista +18, blindaje −14, adrenalina +27, venganza +14, guardia del Vigía +50 de alcance, Municionero −0,6 s); supresión −22 de movilidad y −20 de cadencia; entrenamiento +10 de vida y +6 de daño. Sin probar en el motor (prohibido por Adri).

- **v0.7.6 (2026-11-11), comentarios de Carlos Casás tras la 0.7.5:** trampas y cable en el camino del enemigo; señuelo sin colisión; ficha rápida al pasar el ratón; mejora de arma +7 de daño por nivel; pantalla de victoria con lo ganado en la ronda; pausa de 1,6 s antes del cartel de victoria; habilidades que encajan con el arma (×2,5); la Intendencia dice el precio además de lo que falta. **Descartado a propósito:** multiplicar ×10 las monedas y que la mejora de arma use otro recurso. Detalle en `CHANGELOG.md`.
- **Sin publicar (2026-12-19), parte técnica:** PR #1 y #2 de mastelky-cloud (alcances, experiencia de escuadrón). Addon Godot AI 4.6.2. Radar del Radioperador en GPU con pistas por nivel. Menú de pausa y botón Atrás de Android. Configuración completa (vídeo, audio, interfaz). Perfil con guardado seguro. Interpolación de física y caché de tropas. Limpieza de código muerto y `_dev/` ordenado. Detalle en `CHANGELOG.md` (Sin publicar).

- **v0.8.0 (2026-12-23):** tablero 5×4 en perspectiva, ocho mapas, las siete especialidades completas con sus 28 rangos, aspecto nuevo de los especialistas, blíster de especialidades, órdenes de ataque, barricadas, recargas y explosión nuevas, tutorial rehecho y ajuste de armas. Detalle en `CHANGELOG.md`, decisiones en [PLAN_V08.md](PLAN_V08.md).
- **v0.8.1 (2026-12-28):** cuatro órdenes doradas a un toque, 14 pasivas, 12 objetos de equipo y tres de campo, entradas animadas, minimoto del Mecánico, Centro de mando redibujado, combate en 16:9, escudos y artillería corregidos y primera ronda completa de pruebas en un Android virtual. Detalle en `CHANGELOG.md`.

## 14. Pendiente / ideas (por orden aproximado)

1. **Equilibrado con partidas reales:** medallas por jefe, curva de enemigos y rangos III y IV de las especialidades (ajustados solo con simuladores).
2. **Probar en un móvil real:** la 0.8.1 solo se ha jugado en un Pixel virtual; faltan el rendimiento de verdad, el calor, la batería y el tacto.
3. Ajustar la curva del Modo Infinito con partidas de veteranos reales.
4. Vehículos tripulados (idea del GDD original). Decidir si se recupera el lanzagranadas como arma.
5. **Sonido** (disparos, explosiones, hoja del Códice…). Icono propio del .exe y de Android.
6. Interfaz pensada para **móvil** (tamaños táctiles).
7. Quitar la sección PRUEBAS antes de la versión final (ya solo sale en builds de depuración).
