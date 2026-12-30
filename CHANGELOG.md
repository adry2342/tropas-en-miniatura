# Changelog

Todas las versiones notables de **Tropas en miniatura**. Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/); versiones con [SemVer](https://semver.org/lang/es/).

## En revisión

- **A.** Equipo visible, río de lava continuo y placa COMBATE con la letra de la sala.
- **B.** Entrada conjunta de un segundo al confirmar. Se guardan las casillas antes de mostrar al rival y se conserva la pausa solicitada por Android.
- **C.** Los peligros del terreno se evalúan en una propuesta aparte, fuera de campaña e Infinito.
- **D.** Infinito con cinco veteranos, sexta plaza provisional, dificultad por ronda, relevos, tres vidas y récord. Las bajas se cobran al ganar. Guardado independiente con respaldo, abandono confirmado y órdenes compartidas por los portadores vivos.

## [0.8.1] - 2026-12-28

### Añadido

- Tres objetos nuevos que se dejan en el suelo: **bote de humo** (evasión para quien esté dentro), **caja de munición** (recargas más cortas cerca de ella) y **bengala de señal** (marca a los enemigos que ilumina).
- **Órdenes doradas:** cuatro habilidades legendarias que activas tú con un botón durante el combate. Basta un toque: el juego elige a quién afecta y el botón lo dice antes de pulsar. Una por ronda, y la usada descansa dos.
  - **Último en pie:** bandera de 4 s; esa tropa y sus dos aliados más cercanos reciben un 20 % menos de daño.
  - **Tiempo bala** (nueva): los dos enemigos más peligrosos van un 30 % más despacio durante 3 s.
  - **Cambio de sitio:** el más herido se releva con un compañero y ambos ganan escudo.
  - **Ruleta rusa:** duelo a cara o cruz contra el enemigo más peligroso que no sea un jefe. El tambor da un solo giro, frena poco a poco y la bala se para justo delante de quien cae.
- **14 habilidades pasivas:** A quemarropa, Ataque de oportunidad, Batería de emergencia, Constitución, Corrección de tiro, Fuego cruzado, Manos rápidas, Piernas ligeras, Punto débil, Rabia contenida, Reactor inestable, Recarga en marcha, Respirar hondo y Tirador paciente.
- **12 objetos:** Armadura reactiva, Bolsa de herramientas, Botas militares, Cargador ligero, Casco de acero, Dron de vigilancia, Escudo cinético, Filo dentado, Granada de humo, Placas desechables, Pólvora comprimida y Reloj averiado.
- **Entradas animadas:** cada especialidad llega a su casilla a su manera (corriendo, rodando, en paracaídas…), siempre que la colocas, la mueves o la intercambias con otra.
- **Minimoto del Mecánico** (rango I): un botón bajo «¡Combatir!» decide quién sale en moto. Entra a toda velocidad, carga hasta tener al enemigo a tiro, salta y la moto se convierte en su torreta. A cambio no da escudo ni guarda repuestos.

### Cambiado

- Ruleta rusa, Cambio de sitio y Último en pie dejan de actuar solas y pasan a ser órdenes doradas, con efectos nuevos. Los veteranos que las tuvieran conservan la orden. Los enemigos ya no las llevan.
- El **Centro de mando** está rehecho pieza por pieza con el dibujo del resto del juego: la sala, las cápsulas, la mesa táctica, el terminal, el hangar, la radio, el archivo y el cartel de salida. Cada objeto se mueve por su cuenta y responde al pasar el ratón, al pulsarlo y al salir. Los colores son sobrios, los soldados flotan en sus cápsulas, la lámpara del centro parpadea de vez en cuando, la radio busca frecuencias, el terminal va enseñando las especialidades y la baliza roja del hangar se enciende al entrar.
- En modo Ventana, el juego lleva su propia barra de título, azul y dorada, en vez de la de Windows.
- Los avisos y rótulos del Centro de mando usan el estilo de las demás ventanas del juego.
- Las tropas en fila se tapan mucho menos: son algo más pequeñas y su nombre y sus barras solo salen al pasar el ratón o al arrastrarlas.
- La barra del ejército vuelve a las tarjetas grandes, con la tropa, su arma y sus huecos de objeto a la vista. Los objetos sueltos también se ven mejor, y si sueltas uno otra vez sobre la barra no se equipa. Con la interfaz ampliada, la barra se reduce para no tapar a la última fila.
- El brazo del arma cuelga natural cuando no lleva nada. El cuchillo y la pistola se sujetan adelantados, separados del cuerpo.
- Cepos, minas y cables se reparten por la zona que cruzan los enemigos. Ya no caen siempre delante de uno concreto ni en fila: aciertan algo más de la mitad de las veces.
- «Carne de cañón» estrena efecto: el protector lanza un escudo atado a una cadena y los dos quedan con una insignia. Con cada golpe, el escudo salta delante del protegido y unos eslabones encendidos llevan su parte del daño al protector.
- La vida de los enemigos es roja y la de tus tropas, verde.
- El combate siempre se ve con el encuadre original del mapa, en 16:9. En ventanas más anchas ya no se enseñan los márgenes sobrantes a los lados.
- La escala de interfaz va del 80 al 120 %. Quien tuviera más pasa a 120 %.
- En Ajustes, a pantalla completa se ve la resolución real del monitor y se explica cómo elegir otra. En ventana, la barra de título queda siempre a la vista, y la resolución del propio monitor maximiza la ventana en vez de encogerla.
- «Pantalla completa» y «Ventana sin bordes» ya se distinguen: en la primera el ratón no sale del juego (con Alt+Tab se suelta) y en la segunda puede pasar al otro monitor. Ajustes lo explica.
- La resolución elegida ya no cambia sola al entrar en combate ni al jugar dentro de Godot. Solo se recuerda otra si estiras o maximizas la ventana.
- En el mercado de neón y el volcán la cuadrícula se ve tumbada en el suelo, como en los demás mapas.
- Los créditos están dentro de Ajustes, y «¡JUGAR!» queda centrado en el menú principal.
- El juego ya no baja a 15 FPS al cambiar de ventana. Quien quiera ese ahorro puede activarlo en Ajustes → Vídeo → «Ahorro en segundo plano».
- La cuadrícula es un damero continuo pintado en el suelo y ya no parece una pared inclinada. Las casillas del fondo son más pequeñas que las de delante, así que sus filas quedan algo más cerca del centro. El equilibrio medido no cambia.
- La cuadrícula llega casi al borde de la pantalla y aprovecha mejor los lados. El pasillo central es más ancho, así que «Intendencia» y «¡Combatir!» ya no quedan pegados a las casillas. También bajan un poco y dejan de tapar el paisaje.
- El mercado de neón pasa a ser unos bajos fondos: tuberías de cobre, tanque alquímico, dirigibles, suelo de chapas con un gran engranaje y una grieta con bruma al fondo.
- La ficha del radar cabe entera en su casilla, también con dos enemigos seguidos.
- Desaparece la columna amarilla del frente: toda tu zona usa los mismos dos tonos, como la enemiga.
- Las tropas se ven un poco más pequeñas al fondo y un poco más grandes delante. Quien está en una fila lejana ya no queda medio tapado por el compañero de delante. Alcances, velocidad y colisión no cambian.
- Las tropas pelean de lado. Cuando su siguiente rival está justo encima o debajo, dan un paso corto a un lado y se colocan frente a él. Vale igual para los dos bandos.
- **En móvil:** el botón de pausa es más grande, las pestañas de la Intendencia suben a la cabecera para que la ventana quepa entera, y Ajustes esconde lo que solo sirve en un ordenador (modo de pantalla y resolución).
- En la visita al cuartel, «Siguiente» ya no se mueve de sitio de una parada a otra.

### Corregido

- **Android:** al salir del juego en pleno combate y volver, la partida se quedaba parada y sin menú. Ahora espera en pausa, con el menú a la vista.
- **Android:** «Atrás» contaba dos veces. Cerraba una ventana y abría otra, o abría y cerraba la pausa a la vez.
- **Android:** el contador de monedas dejaba un hueco de más a la izquierda y la barra de órdenes podía taparlo.
- **Android:** al entrar en una batalla saltaba solo el aviso de «¡Combatir!», y el botón de pausa salía como un emoji naranja.
- Escape ya no cierra el juego. En el Centro de mando abre un menú con los ajustes y la salida, y en el menú principal pregunta antes de salir.
- En el laboratorio, el símbolo radiactivo tiene su forma correcta, el líquido corre por dentro de las tuberías y las goteras caen a su velocidad.
- Una marca débil ya no hereda el daño extra de otra más fuerte que había terminado.
- En el desierto podía aparecer una bomba volcánica gigante sobre el pozo de petróleo si antes se había jugado el volcán.
- Las líneas inclinadas de la cuadrícula ya no salen dentadas.
- En pantallas muy anchas o casi cuadradas, la sala del Centro de mando sigue hasta los bordes.
- Las piezas que se mueven en los mapas se ven nítidas en pantallas grandes.
- «Segunda piel» ya no baja el escudo a 40 al curar a una tropa que tenía más.
- Al caducar el escudo temporal del Infiltrado IV, la tropa conserva el que haya ganado después.
- La artillería del Radioperador ya no provoca errores internos si él cae o termina la ronda antes de los impactos.

### Eliminado

- Fondos de batalla y radar antiguos, las imágenes del estuche de madera y el código, las señales y los símbolos de texto que ya no usaba nadie.

## [0.8.0] - 2026-12-23

**Campo de batalla nuevo, ocho mapas y las siete especialidades terminadas.** Reúne todo lo hecho desde la 0.7.6. Las partidas y los perfiles anteriores se conservan.

### Campo de batalla

- Tablero de **5 filas × 4 columnas** con casillas grandes y la misma perspectiva que el menú: las filas del fondo se alejan. Las tropas se ven tan grandes como en la pantalla de inicio y se tapan según su profundidad. Las partidas guardadas con el tablero anterior se adaptan solas.
- El campo entero cabe siempre en la pantalla, con cualquier forma de ventana y con la interfaz del 80 al 150 %. Cambiar la escala o la ventana en pleno combate no mueve a nadie de su sitio.
- Desaparece el cartel «DESPLIEGUE». Una pista corta aparece solo con el tablero vacío. La barra de reserva ocupa una fila y sigue escondiéndose al arrastrar.
- El jefe se dibuja 1,5 veces más grande que una tropa. Su alcance y su cuerpo no cambian.

### Ocho mapas

- **Pradera, nieve, desierto, bajamar, laboratorio, volcán, vacío dimensional y mercado de neón**, cada uno con su paisaje y su propia vida.
- Cada partida los baraja y dura dos rondas en cada uno. En la segunda cambia la hora o el tiempo, y el decorado varía entre partidas. Son ambiente: no cambian las reglas.

### Especialidades

- **Mecánico, Infiltrado y Saboteador ya funcionan**, y los **28 rangos** de los siete árboles tienen efecto. Los que se compraron cuando aún no hacían nada se activan solos.
  - **Mecánico:** monta una torreta de juguete que acaba convertida en un mini tanque teledirigido.
  - **Infiltrado:** nadie le apunta al empezar y, con el rango IV, aparece detrás de las filas enemigas.
  - **Saboteador:** estropea el arma del enemigo más peligroso, siembra cepos y minas y mejora todas sus trampas.
  - **Soldado, Doctor y Vigía** estrenan los rangos II, III y IV; el **Radioperador**, los cuatro.
- El **radar** del Radioperador ilumina casillas y mejora con el rango comprado: recuento, casilla exacta, arma y oficio, y ficha completa. Antes dependía del nivel de la tropa.
- El Mecánico se consigue al derrotar al 2.º Jefe de Sector y el Saboteador al derrotar al 3.º. Antes pedían llegar a la ronda 40 y completar un modo que no existe.
- La pantalla de especialidades es ahora un **blíster de juguete**: la tropa en su burbuja, cuatro piezas por conseguir, qué hace cada una, cuánto cuesta y qué falta. Las especialidades bloqueadas explican cómo conseguirlas.
- Los especialistas se reconocen por la silueta, con equipo propio en cabeza, espalda y cintura. El Infiltrado deja el turbante y el Saboteador ya no se confunde con el Vigía. Los del enemigo van de azul, también el casco del Mecánico y la cruz del Doctor.

### Equilibrio de armas

- Bazuca: 45 de daño. Pistola: 360 de alcance y 270 de distancia óptima. Subfusil: 5 de daño por bala. El botiquín cura un 20 % de la vida.
- El cuchillo ya no gana alcance con la mira telescópica.

### Resto de cambios

- Se añade una [norma de desarrollo](_dev/docs/NORMAS_DESARROLLO.md) para revisar cada idea antes de incorporarla.

- El fondo del Centro de mando se adapta a las seis cápsulas criogénicas: plataforma, tuberías, luces, techo y cartel. La tubería termina en un codo con bridas y una caja de conexión. Las cápsulas se juntan para dejar entero el emblema y responden al clic en todo el cristal.

- Brazos con tres complexiones (normal, atlética y musculosa) que cada tropa conserva según su apariencia. Hombreras más pequeñas y hombros a la misma altura respecto al pecho, también con cuchillo, sin armas y en la carga.

- Sombras de los personajes con degradado en combate, menú, carga, caídas y celebraciones. En la entrada a la intendencia la sombra sigue la postura del cuerpo.

- La pantalla de carga sustituye la plataforma por un sendero propio con vegetación.

- Ajustes separa sus pestañas y recupera «Desbloquear todo» en Pruebas, también en las exportaciones. La visita al cuartel se repite desde Interfaz y desaparece el botón circular de ayuda.

- Vida y daño de cada recluta suman siempre 200, de 85/115 a 115/85. Ya no hay reclutas mejores en todo por suerte. Las tropas guardadas no cambian.

- Órdenes de ataque reducidas a cinco: Automático, los más fuertes, los más débiles, los de delante y los de atrás. Las tropas mantienen mejor su objetivo y no cruzan el campo para buscar al más fuerte o al más débil. Las guardadas con una orden retirada pasan a Automático.

- Listas desplegables de Ajustes con los colores del panel, la opción resaltada y una marca dorada en la elegida.

- Limpieza del repositorio: fuera los dibujos antiguos de armas y piezas de tropa (ya se dibujan por código), imágenes sin uso, especificaciones de octubre y escenas de prueba abandonadas. No cambia nada en la partida.

- Los jefes ya no se desplazan con granadas ni proyectiles. El cuchillo llega desde cualquier lado, también contra tropas normales; antes se quedaba empujando sin pegar por arriba y por abajo. Una tropa ya no arrastra a otra al rozarla. Pánico útil acelera y gira sin tirones, y Retirada táctica no atraviesa cuerpos.

- Recargas redibujadas: el cargador vacío cae al suelo y la mano trae otro del cinturón. La ametralladora cambia la caja, sube la cinta bala a bala y expulsa vainas al disparar. La escopeta, el francotirador y el lanzagranadas también tiran sus cartuchos.

- Enemigos más parejos: algo más fuertes entre las rondas 2 y 19, con más tropas de choque que avanzan y, desde la 15, uno de cada tres con habilidades y objetos que combinan entre sí.

- Explosión nueva: fogonazo, bola de fuego que se enfría hasta ser humo, onda, polvo, brasas y cascotes. El daño y el radio no cambian.

- Trinchera levanta una barricada de sacos delante del soldado, hilera a hilera, y se desmonta al moverse o al recibir una explosión. Los valores de la habilidad no cambian.

- Cepo, mina, cable trampa, granadas de gas y cegadora, aturdimiento y marcas de condena y deuda redibujados con el estilo del juego.

- Las figuras se funden enteras. Al oscurecerse la pelea del menú o aparecer los enemigos ya no se ve la cabeza bajo el pelo.

- Vainas, cargadores, minas y cables quedan siempre bajo las tropas, vivas o caídas. Antes se veían encima de los cuerpos.

- Tutorial de la primera batalla rehecho: cinco pasos con una mano que agarra y arrastra, un soldado de muestra, la casilla de destino iluminada y el botón del ratón que toca pulsar. Cada paso avanza al hacer la acción. Desaparece la flecha en diagonal.

- Pistola redibujada: corredera metálica con estrías y ventana de expulsión, miras, guardamonte y cachas de madera. Su daño, alcance y cadencia no cambian.

### Segunda revisión visual · 20 de diciembre de 2026

- Marcha y carrera con apoyos propios, paso inverso y giro de cabeza sobre el cuello. Se han redibujado ojos, pelo, orejas, puños, botas, uniforme y accesorios. El laboratorio permite recorrer las poses en ambos sentidos.
- Relieves, reflejos y miras en las nueve armas ilustradas. Granada compartida en mano y vuelo, fogonazo en caché, estela agrupada por cohete y sombras bajo las botas, en los saltos y en las salidas de victoria.
- Carga con pelo recogido bajo el casco y respuesta al peso de las piezas. Nubes a dos profundidades, combate del menú sin deformar la simulación, huellas y cambios de luz al cruzar el umbral del cuartel.
- Camino con rodadas, vegetación y piedras. El terreno estático se reutiliza hasta cambiar el tamaño de la ventana. Los copos de la primera ronda se animan en la GPU.
- El Códice distingue la selección, las categorías y las fichas bloqueadas. Se conserva la precisión decimal de las armas. La escopeta indica la bonificación real del 20 % por acierto adicional y el cuchillo muestra golpes por segundo.
- Pruebas de animación, Códice abierto y bloqueado, ventanas 4:3 y 21:9, resolución QHD, terreno y nieve. Las reservas de [música y efectos](_dev/docs/AUDIO.md) siguen disponibles y en silencio.

### Animación continua, vestuario y Códice · 20 de diciembre de 2026

- **Movimiento.** Esqueleto articulado con doce referencias interpoladas, apoyo ligado al desplazamiento, recogida del talón, rodillas y botas diferenciadas en los dos sentidos. Los brazos interpolan junto con las manos. El paso pesado, el salto y la respiración comparten las mismas articulaciones.
- **Aspecto.** Uniforme, cinturón y pantalón tienen colores independientes. Seis peinados y una variante de pelo recogido para los siete accesorios de especialidad. El retrato, la previsualización, el jefe y las tropas en combate comparten piezas en caché con mipmaps. El camuflaje se compone sobre la silueta. Se conserva la orientación al recibir daño.
- **Armas.** Agarre, apoyo, bocacha, fogonazo y retroceso según el arma. Recargas con cargador, cartuchos y corredera, cinta, cerrojo, tambor o cohete. El cambio desde manos vacías y el paso a otra familia utilizan un punto de entrega común. Se conservan el lanzamiento de granadas y los ataques de cuchillo y puños.
- **Caídas y victoria.** Doce caídas desde la pose actual, seis reacciones por zona, explosiones, bajas estando tumbado y seis celebraciones con seis salidas. El impacto en cabeza sigue la cara. Se corrige el acceso a la antigua constante `LANE_WEIGHT` que impedía colocar trampas y cables.
- **Interfaz.** 86 ilustraciones de objetos, especialidades, habilidades activas y heredadas y controles auxiliares. Cuatro símbolos vectoriales de categoría. Se usa el mismo arte en el Códice, las fichas, las ofertas, la tienda, el terminal y el selector de veteranos.
- **Inicio.** El personaje se equipa en siete tiempos durante la carga. El fundido se adapta a la resolución. Al jugar, el guía atraviesa la tienda con polvo de pisadas, bandera, luces, lonas y acercamiento a la mesa real. Se corrige el cierre durante la carga y el contorno interactivo del Centro de mando.
- **Herramientas.** [Laboratorio F6](_dev/previews/laboratorio.tscn), [guía de animación y texturas](_dev/docs/ANIMACION_RECLUTA.md), [guía del Códice](_dev/docs/ARTE_CODICE.md) y pruebas reproducibles en `_dev/checks`. Se mantienen en silencio las [pistas y los efectos reservados](_dev/docs/AUDIO.md).

Las mediciones de rendimiento y la técnica de captura de peinados del apartado siguiente corresponden a la revisión anterior. El esqueleto nuevo reutiliza texturas por pieza y prescinde del atlas de caras por ronda.

### Menú y tropas en alta resolución · 19 de diciembre de 2026

- **Resolución nativa.** La batalla del menú se dibuja directamente en la ventana. Antes se ampliaba una imagen de 1152 × 648, lo que pixelaba el fondo en monitores de mayor resolución. El título y los botones conservan su diseño. [Ver captura a 2560 × 1440](docs/img/menu-1440p.png).
- **Paisaje.** Nuevo cielo degradado con sol, nubes móviles, montañas nevadas, pinos, arbustos y camino con piedras y hierba. El valle y las nubes se importan desde [ilustraciones SVG](Assets/Frontline) que también se usan en la intro y otras pantallas.
- **Tropas.** Las piezas del cuerpo y las armas usan filtrado con niveles de detalle (mipmaps) para estabilizar los contornos al moverse o cambiar de tamaño. Se comparten los materiales de los uniformes por bando. Cada soldado conserva su aspecto, parpadeo y animaciones.
- **Rendimiento.** El menú dibuja los peinados y accesorios de los doce soldados una vez por ronda en una textura compartida. El suavizado MSAA 4× se aplica solo al crear esa textura y se omite en OpenGL Compatibility.

#### Comprobaciones en Windows

Con Godot 4.7.2, DirectX 12, RTX 3050 Ti Laptop, 2560 × 1440, doce tropas y VSync desactivado, las llamadas de dibujo bajaron de 852–953 a 361–456 por fotograma. En cinco muestras de un segundo por prueba se registraron 263–407 FPS antes y 314–413 FPS en la última prueba. Otra ejecución optimizada alcanzó 448–535 FPS. Son mediciones breves del menú en este equipo. Para repetirlas, mantén la ventana en primer plano y desactiva el límite de FPS.

Se comprobaron los cambios de ronda, los ajustes, el redimensionado a 720p y 1080p, el paso al Centro de mando y la escena de prueba de combate con DirectX 12 y OpenGL. También se verificó el arranque del ejecutable de Windows. Queda pendiente comprobarlo en un dispositivo Android real.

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
- **Audio opcional.** Se retiraron todas las pistas y efectos anteriores, incluidos clics, disparos y fanfarrias. Se mantienen el gestor, los volúmenes y los eventos. La [guía de sonido](_dev/docs/AUDIO.md) detalla los ocho espacios de música, los efectos y las pruebas para reintroducirlos por separado.
- **Arranque.** La primera imagen de Godot es estática. La intro posterior muestra un recluta aleatorio que se equipa sin barra de progreso ni nombres superpuestos. Los autores figuran en Créditos.
- **Pausa.** El botón en pantalla queda reservado a Android. En PC se usa Esc.
- El montaje del soldado dura al menos 2,5 segundos si se deja terminar la intro.
- El mapa de calor se calcula en la tarjeta gráfica: ya no se traba al cambiar el tamaño de la ventana.
- Movimiento más fluido en monitores de más de 60 Hz (interpolación de física).
- Menos trabajo por fotograma en combate (búsquedas de tropas compartidas, menos redibujados).
- El letrero del radar va arriba de la zona enemiga (antes lo tapaba el panel del Ejército).
- La sección Pruebas de la Configuración solo aparece en builds de desarrollo.

### Corregido
- Se eliminó la dependencia circular entre las tropas y el controlador de batalla que podía bloquear la primera ronda y dejar sin animación al bando derecho del menú.
- Se corrigieron el destello negro al pasar de la intro al menú y los errores de tropas que seguían procesando movimiento al salir del menú.
- Los controles de volumen dejan de provocar parpadeos. Cambiar VSync conserva el tamaño del panel y «Mostrar FPS» se adapta a ventanas estrechas.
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
