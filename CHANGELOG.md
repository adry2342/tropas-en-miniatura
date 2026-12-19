# Changelog

Todas las versiones notables de **Tropas en miniatura**. Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/); versiones con [SemVer](https://semver.org/lang/es/).

## [Sin publicar]

Parte técnica: estructura, ajustes y rendimiento (sin cambios de equilibrio).

### Añadido
- **Tutorial de la primera batalla** (corto y visual, se puede repetir desde Ajustes → Interfaz).
- **Autoguardado de la operación**: se reanuda desde la mesa táctica; oleada, tienda y ruleta quedan fijadas y cerrar en pleno combate cuenta como derrota.
- **Icono propio, pantalla de arranque e intro animada**; **Créditos** en el menú principal.
- Versión visible en el menú, F11/Alt+Enter, 15 FPS sin foco, guardado al cerrar, navegación con teclado.
- **Móvil**: botones táctiles más grandes, mantener pulsado para ver la ficha rápida, horizontal, pantalla encendida, zona segura, autopausa y Atrás coherente.
- **Menú de pausa** en el mapa y la batalla (Esc en PC, botón ⏸ o Atrás en móvil): reanudar, ajustes, volver al Centro de mando o salir al menú (con confirmación).
- **Configuración completa** por pestañas: modo de ventana (también sin bordes y maximizada), monitor, resoluciones según el monitor (16:9, 16:10 y 21:9), ventana redimensionable, VSync adaptativo, límite de FPS (también «igual que el monitor»), contador de FPS, escala de interfaz y volúmenes (preparado para el sonido). Los cambios de pantalla se revierten solos a los 10 s si no se confirman.
- **Radar del Radioperador**: barrido con ecos sobre el mapa de calor; con más nivel, posiciones más precisas, alcance del arma enemiga (Nv. 7) y marca de élite o jefe (Nv. 9).
- Botón «Volver» en la elección del primer recluta.

### Cambiado
- Se retiran por ahora la música y los efectos. El juego queda preparado para añadirlos por archivo, según la [guía de sonido](_dev/docs/AUDIO.md).
- En la intro, el soldado marca el progreso al equiparse pieza a pieza durante al menos 2,5 s.
- El mapa de calor se calcula en la tarjeta gráfica: ya no se traba al cambiar el tamaño de la ventana.
- Movimiento más fluido en monitores de más de 60 Hz (interpolación de física).
- Menos trabajo por fotograma en combate (búsquedas de tropas compartidas, menos redibujados).
- El letrero del radar va arriba de la zona enemiga (antes lo tapaba el panel del Ejército).
- La sección Pruebas de la Configuración solo aparece en builds de desarrollo.

### Corregido
- Abrir el proyecto en Godot podía **mover** el perfil del juego exportado y dejarlo sin progreso; ahora se copia.
- El perfil y los ajustes se guardan de forma segura (archivo temporal + copia de seguridad).
- Las tropas desplegadas desde la reserva no avisaban a la batalla al morir.
- Volver al menú desde la pantalla de recompensas dejaba la operación a medias en memoria.
- El combate seguía simulándose detrás del panel de derrota.

### Eliminado
- Código sin uso: máquina de estados antigua, el Cuartel viejo (`hub`) y el inventario de objetos antiguo.

## [0.7.6] - 2026-11-11

Cambios pedidos por Carlos Casás tras probar la 0.7.5.

### Añadido
- **Ficha rápida al dejar el ratón sobre una tropa** (en la planificación y en combate, también sobre los enemigos): nombre, nivel, vida, DPS, armas (con su ★ y cuál lleva en la mano), munición, objetos y habilidades con el símbolo de su categoría. El clic sigue abriendo la ficha completa.
- **Habilidades que encajan con el arma:** al subir de nivel salen más a menudo (×2,5) las que pegan con el arma principal: escudo (Segunda piel), Píldora roja y esquiva con el cuchillo; sacos (Trinchera), trampas y señuelo con el francotirador; las de cargador con las automáticas… La carta lo avisa («Encaja con su arma»).
- La ficha del arma dice por fin **qué da cada mejora** (antes no se veía en ningún sitio).

### Cambiado
- **Trampas y Cable trampa:** los cepos y el cable ya no se ponen en el centro del campo (casi ningún enemigo llegaba hasta allí: se activaba un 6–7 %), sino en el camino del enemigo más cercano a su carril (ahora se activan el 91 % de los cepos y el 75 % de los cables). Solo las del jugador: las de los enemigos siguen como estaban.
- **Señuelo:** ya no choca con nadie (las tropas pasan a través de él en vez de quedarse atascadas) y se ve algo traslúcido.
- **Mejora de armas un poco más fuerte:** +7 de daño por nivel (antes +4) y algo más de extra por familia (pistola +4 de precisión, automática +2 de cargador, escopeta +6 de cadencia, precisión +40 de alcance, pesada −0,35 s de recarga, explosivo +6 de radio, cuchillo +7 de movilidad). Mismo coste y mismo recurso (⭐).
- **Pantalla de victoria:** enseña en grande lo **ganado en la ronda** (monedas y Puntos de Mando) con su desglose, en vez del total que tienes. El monedero de abajo ya suma también el bono de victoria y el interés.
- **Pausa antes de la victoria:** el cartel espera 1,6 s tras la última baja (2,4 s si era un jefe) para que se vea caer al último enemigo.
- **Intendencia:** cuando no te llega el dinero, el botón dice el precio y lo que falta («10 💰 · te faltan 3») en vez de solo lo que falta.

## [0.7.5] - 2026-10-10

### Añadido
- **30 habilidades generales nuevas** en 4 categorías con su símbolo: △ Daño (Ruleta rusa, Bala de rebote, Gatillo del destino, Cadena de pólvora, Todo al rojo, Deuda de sangre), □ Tanque (Ni muerto me ganas, Venganza, ¿Bueno con esa arma? Imagínate yo, Carne de cañón, Ojo por ojo, Te llevas parte de mí, El problema es matarme), S Movilidad (Último en pie, Esquive, No me pillas dos veces, Cambio de sitio, Pánico útil, Paso fantasma) y ○ Trampas y munición (Doble tirada de recarga, Efecto mariposa, Cargador veloz, Trampas, Munición fantasma, Píldora roja, Cable trampa, Señuelo, Hacerse el muerto, Recarga desesperada, Robo de cargador).
- 8 habilidades más (2 por categoría): Fondo del cargador, Duelo al sol, Segunda piel, Trinchera, Inercia, Retirada táctica, Balas trazadoras y Cebo explosivo.
- **Munición inicial aleatoria:** no siempre se empieza el combate con el cargador lleno (lo normal es bastante, a veces medio, alguna vez 1 bala).
- **Granada cegadora** y **Granada de gas** (objetos).
- Símbolo de categoría en la subida de nivel, la ficha de tropa y el Códice.

### Cambiado
- Las habilidades antiguas se retiran de forma provisional (los veteranos guardados las conservan).
- **Estadísticas en puntos** en vez de porcentajes (+15 de daño, +10 de movilidad…).
- **Munición con hueco propio** y rehecha: Venenosas (veneno que ignora armadura), Perforantes y Aturdidoras, cada una con su desventaja. Fuera las de punta hueca e incendiarias.
- **Fuera el golpe crítico**; el impacto letal se mantiene.
- **Ficha de tropa rehecha**: más compacta, estadísticas en cuadrícula y explicaciones al tocar. Se puede **renombrar** a las tropas.
- Brazos y manos de las tropas rehechos (agarre de las armas sin cortes).

## [0.7.4] - 2026-10-09

### Añadido
- **Tropas animadas**: el soldado está hecho por piezas (piernas, cuerpo y brazos que giran en el hombro). Anda, respira, dispara con retroceso y fogonazo (las balas salen de la boca del arma), recarga, cambia de arma guardando una y sacando otra, lanza granadas y cae al morir. El jefe tiene animaciones propias: paso pesado con polvo, retroceso fuerte y muerte en dos tiempos.
- **Armas en la mano**: las de una mano (pistola, cuchillo, subfusil) con el brazo extendido; las largas (fusil, escopeta, francotirador, ametralladora, bazuca) a dos manos.
- **Arte nuevo de las armas** en el estilo del personaje, con iconos nuevos en toda la interfaz (ficha, arsenal, tienda, subidas, Códice, Cuartel y fin de partida).
- **Nombre del veterano**: al guardarlo en el Cuartel se escribe su nombre (teclado en PC, teclado del sistema en móvil).
- **Vigía** (sustituye al Francotirador): quieto entra *En guardia* (+15 % de alcance y +10 % de precisión) y hace un disparo de reacción a todo enemigo que entra en su alcance. Sigue apuntando al más peligroso.
- `_dev/GDD.md`: documento de diseño y estado del proyecto al día.

### Cambiado
- **Granada**: solo se lanza contra un enemigo a media distancia; mientras la lanza, la tropa guarda el arma y no dispara ni se mueve.
- **Escopeta**: cada perdigón que acierta suma un 20 % de daño a los demás del mismo disparo (de cerca destroza, de lejos rasca).
- **Recargar exige estar quieto.**
- **Explosiones** nuevas: fogonazo, bola de fuego que se vuelve humo, onda redonda hasta el radio de daño, chispas y mancha de quemado.
- Nombre y nivel encima de la barra de vida: siempre visibles en la planificación y al pasar el ratón en combate.
- **Primer recluta**: siempre 100 de vida, sin objeto, y la ficha de elección solo muestra el arma.
- **Habilidades libres**: cualquier tropa puede aprender cualquier habilidad. Cirujano, Enlace táctico y Coordenadas precisas tienen ahora efecto para todos.

### Eliminado
- **Lanzallamas**.
- Especialidades retiradas (Zapador, Municionero) con sus habilidades, la habilidad Comando y recursos antiguos sin uso.
- Las partidas guardadas con Francotirador o lanzallamas ya no los cargan.

## [0.7.3] - 2026-10-08

### Añadido
- **Códice como libro**: el Archivo abre un libro de cuero con hojas de pergamino. La tapa se levanta al abrirlo y las hojas se pasan con animación (botones de las esquinas, ←/→, rueda del ratón o cintas de marcapáginas). Un capítulo por doble página: Habilidades, Objetos, Armas y Especialidades. Fuentes Cinzel y EB Garamond (OFL).
- **Varias armas en combate**: todas las armas del arsenal van equipadas. La tropa usa la **principal**; si se queda sin balas mientras le disparan y otra arma tiene munición y alcanza al objetivo, cambia a esa en vez de recargar. Cuando pasa el peligro vuelve a la principal y la recarga.
- **Terminal de especialidades** rediseñado: pantalla de fósforo verde con encendido de CRT, fichas de unidad, árbol de hexágonos unidos por circuitos con pulso de energía y expediente con la ficha de cada mejora.
- **Cartel de SALIDA** en la pared del Centro de mando para volver al menú principal (sustituye al botón).

### Cambiado
- **🏅 Medallas de mando**: se ganan al momento al derrotar a cada jefe (Jefe de Sector 3, +1 por cada sector siguiente; Jefe Final 8) en lugar de al terminar la partida. Se muestran en la pantalla de recompensas y en el resumen de fin de partida.
- Cámaras criogénicas redibujadas con una perspectiva coherente (tapa, cristal y base alineados en el mismo eje).
- Arsenal de la ficha de tropa: «PRINCIPAL» y «Reserva · hacer principal».
- El Códice pasa varias hojas seguidas al saltar capítulos; el paso de hoja con A/D se quita (siguen las flechas).
- Las tuberías de las cámaras ya no tapan el letrero «Bahía criogénica».

### Eliminado
- Marcador de medallas y jefes finales del Centro de mando.
- Tests y simuladores de `_dev/` (no aportaban en esta fase).

## [0.7.2] - 2026-10-07 — Primera release pública (alpha)

### Añadido
- **Centro de mando** en vista ¾ (Jugar → Centro de mando): mesa táctica, tubos criogénicos, archivo (Códice), terminal de especialidades, hangar del Modo Infinito y radio (Configuración). Objetos con silueta clicable y brillo al pasar el ratón; escala a cualquier pantalla (PC y móvil apaisado).
- **Veteranos**: al vencer al Jefe Final guardas a uno de tus soldados (de todo el ejército) en uno de los 5 tubos; ficha de solo lectura y eliminación con pulsación larga + confirmación.
- **Progresión de especialidades**: 🏅 Medallas de mando al terminar cada partida y árbol de 4 mejoras por especialidad (mejoras pendientes de definir).
- **Especialidades por hitos**: solo el Soldado al empezar; Doctor, Radioperador, Francotirador, Infiltrado, Mecánico y Saboteador se consiguen con hitos y se desbloquean a mano en el Centro de mando al acabar la partida.
- Nuevas especialidades **Mecánico**, **Infiltrado** y **Saboteador** (sin mecánica todavía). El Médico pasa a llamarse **Doctor**.
- **Configuración** (PC): modo de pantalla, resolución, VSync y límite de FPS. Sección **Pruebas** provisional (desbloquear todo, borrar partida, no guardar).
- Confirmación antes de empezar una operación y antes de entrar al Modo Infinito.
- Builds de **Windows**, **Linux** y **Android**.

### Cambiado
- Combate táctico v4: IA por carriles, distancia de combate por arma, precisión por distancia, explosiones con caída, disparo en marcha solo con armas ligeras.

### Eliminado
- Especialidades Municionero y Zapador y el lanzagranadas como arma.

### Corregido
- En la victoria contra el Jefe Final solo aparecían los soldados vivos para guardar como veterano.
- El botón «← Menú principal» del Cuartel no respondía en su mitad derecha.
