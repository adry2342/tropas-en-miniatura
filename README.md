# 🎖️ Tropas en miniatura

> [!IMPORTANT]
> **[NORMA OBLIGATORIA DE DESARROLLO](_dev/docs/NORMAS_DESARROLLO.md)**
>
> **Una idea nueva solo entra en producción cuando demuestra que mejora el juego y justifica su coste.** Toda propuesta, incluso la más sencilla, requiere revisión.

**Auto-battler roguelite en 2D** hecho con **Godot 4.7**. Recluta soldados únicos, despliégalos en el tablero, equípalos y mejóralos ronda a ronda… y aguanta hasta que aparezca el **Jefe Final**. Entre partida y partida, desde tu **Centro de mando**, guardas a tus mejores veteranos y haces crecer a tus especialistas.

![Centro de mando](docs/img/centro_mando.png)

## ⬇️ Descargar

Última versión: **[v0.8.1 (alpha)](https://github.com/adry2342/tropas-en-miniatura/releases/latest)** — Windows (.exe), Android (.apk), Linux y proyecto de Godot (.zip). Todo lo nuevo, en el [CHANGELOG](CHANGELOG.md#081---2026-12-28).

**En revisión.** Equipo visible, unión de la lava y placa COMBATE. Al confirmar el combate, ambos bandos entran en un segundo.

**Novedades de la 0.8.1:** cuatro órdenes doradas que activas tú en pleno combate, 14 habilidades pasivas, 15 objetos, minimoto para el Mecánico, entradas animadas y Centro de mando redibujado. En Android, varios arreglos importantes.

**La 0.8 trajo** el tablero grande en perspectiva, los ocho mapas que cambian con las rondas y las siete especialidades completas.

[![Los ocho mapas de batalla](docs/img/mapas.png)](docs/img/mapas.png)

> Proyecto en desarrollo activo. Interfaz y textos en español. Pensado para PC y móvil en horizontal. La versión de Android se ha probado en un Pixel 8 virtual con Android 16, no en un teléfono real.

---

## Índice
- [Cómo se juega](#cómo-se-juega)
- [Características](#características)
- [Especialidades](#especialidades)
- [Progresión entre partidas](#progresión-entre-partidas)
- [Animaciones y arte](#animaciones-y-arte)
- [Capturas](#capturas)
- [Cómo abrirlo y ejecutarlo](#cómo-abrirlo-y-ejecutarlo)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Sonido: preparado, sin pistas todavía](#sonido-preparado-sin-pistas-todavía)
- [Partidas guardadas](#partidas-guardadas)
- [Estado y próximos pasos](#estado-y-próximos-pasos)
- [Autores](#autores)
- [Licencia](#licencia)

---

## Cómo se juega

1. **Menú principal** → *Jugar* te lleva al **Centro de mando**.
2. En la **Mesa táctica** empiezas una operación (run). Eliges tu primer recluta entre 3 (vida y daño suman siempre 200; sin objeto).
3. Cada ronda tiene dos fases:
   - **Planificación**: arrastras tus tropas a tu zona del tablero (5 filas × 4 columnas), compras en la **Intendencia** (reclutas, objetos y armas con 💰 monedas) y subes de nivel a tus soldados con ⭐ Puntos de Mando.
   - **Combate**: las tropas luchan solas. Cada arma tiene su alcance, precisión y distancia de combate preferida.
4. Las rondas son **infinitas**: cada 10 rondas hay un **Jefe de Sector**, y a partir de la ronda 11 una ruleta puede hacer aparecer al **Jefe Final** (+0,5 % por ronda). Vencerlo gana la partida.
5. Cada jefe que derrotas te da **🏅 Medallas de mando** para mejorar tus especialidades, y si vences al Jefe Final puedes **criogenizar a uno de tus soldados** como veterano y ponerle nombre.

## Características

- **Tropas únicas y animadas**: cada recluta tiene nombre propio, 200 puntos repartidos entre vida y daño, un arma y, a veces, un objeto o una especialidad. Andan, disparan, recargan (quietos), cambian de arma, lanzan granadas y caen al morir; el jefe tiene animaciones propias.
- **Combate táctico automático**: IA por carriles, separación entre compañeros, distancia de combate según el arma, precisión que cae con la distancia, disparo en marcha solo con armas ligeras, explosiones con caída de daño, fuego amigo con balas desviadas, impactos letales y varias armas por tropa (cambia a la de reserva si se queda sin balas bajo fuego).
- **8 mapas** con paisaje y vida propios: pradera, nieve, desierto, bajamar, laboratorio, volcán, vacío dimensional y mercado de neón. Cada partida los baraja, y cada dos rondas cambias de escenario; en la segunda cambian la hora o el tiempo.
- **8 armas** dibujadas en el estilo del juego: cuchillo, pistola, escopeta, subfusil, fusil de asalto, ametralladora, rifle de francotirador y bazuca. Se mejoran con ⭐. La escopeta pega más cuantos más perdigones acierten.
- **Objetos** (3 huecos por tropa: munición, armadura, utilidad) y **49 habilidades pasivas** en 4 categorías (△ Daño, □ Tanque, S Movilidad, ○ Trampas y munición) que se eligen al subir de nivel: cadenas de explosiones, señuelos, cables trampa, resucitar enemigos de tu lado… (cualquier tropa puede tener cualquier habilidad).
- **4 órdenes doradas**, las únicas habilidades que activas tú, con un toque en pleno combate: Último en pie, Tiempo bala, Cambio de sitio y Ruleta rusa.
- **Economía de run**: monedas por baja y por victoria con interés; Puntos de Mando por victoria; presupuesto de poder enemigo que crece cada ronda.
- **Códice** con todas las habilidades, objetos, armas y especialidades.
- **Centro de mando** en vista ¾ con objetos interactivos que brillan al pasar el ratón: mesa táctica, tubos criogénicos con tus veteranos, archivo (Códice), terminal de especialidades, hangar del Modo Infinito y radio (Configuración).
- **Configuración** para PC: ventana / pantalla completa / sin bordes, resolución, VSync y límite de FPS.

## Especialidades

Las tropas eligen especialidad al llegar a **Nv. 5** (algunos reclutas de la Intendencia ya vienen especializados). En una partida guardada nueva **solo está disponible el Soldado**; el resto se consigue alcanzando hitos y **se desbloquea a mano en el Centro de mando al terminar la partida**.

| Especialidad | Rol | Se consigue al… |
|---|---|---|
| 🎖️ **Soldado** | Fuego de supresión: los impactos reducen la precisión y la velocidad del blanco | Desde el principio |
| 🩺 **Doctor** | Cura al aliado más herido y salva una vez a quien iba a caer | Llegar al 1.er Jefe de Sector |
| 📡 **Radioperador** | Su radar descubre dónde están los enemigos, marca objetivos y pide artillería | Llegar al 2.º Jefe de Sector |
| 🔧 **Mecánico** | Da un escudo al aliado más cercano y monta una torreta que acaba siendo un mini tanque teledirigido | Derrotar al 2.º Jefe de Sector |
| 🔭 **Vigía** | Quieto entra *En guardia*: más alcance y disparo de reacción a todo enemigo que entra en su zona; apunta al más peligroso y pega más fuerte a suprimidos o marcados | Llegar al 3.er Jefe de Sector |
| 🧨 **Saboteador** | Estropea el arma del enemigo más peligroso y siembra el camino de cepos y minas | Derrotar al 3.er Jefe de Sector |
| 🗡️ **Infiltrado** | Nadie le apunta al empezar; en su último rango aparece detrás de las filas enemigas | Vencer al Jefe Final |

Cada especialidad es afín a una familia de armas (+15 de daño y +10 de precisión con ellas).

## Progresión entre partidas

- **🏅 Medallas de mando**: se ganan al momento al derrotar a un jefe: Jefe de Sector 3 (+1 por cada sector siguiente) y Jefe Final 8.
- **Árbol de especialidades**: en el terminal del Centro de mando cada especialidad tiene 4 mejoras que se compran en orden con medallas (3, 5, 8 y 12) y afectan solo a tus tropas. Los 28 rangos están activos. [Tabla completa](_dev/docs/GDD.md#6-especialidades-resourcesspecialtiestres-clase-specialtydata-efectos-en-scriptssystemseffectsgd).
- **Blíster de juguete**: cada especialidad se presenta como una figura de colección con cuatro piezas por conseguir. Cada pieza dice qué hace, cuánto cuesta y qué falta. Las especialidades bloqueadas explican cómo se consiguen.

![Blíster del Mecánico](docs/img/especialidades.png)

- **Veteranos**: al vencer al Jefe Final eliges a uno de tus soldados (de todo tu ejército) y queda criogenizado en el Centro de mando con todo su equipo. Hay **6 tubos**; con 5 veteranos se abre el hangar del **Modo Infinito**. Un recluta provisional completa la sexta plaza si hace falta. Un veterano se puede eliminar manteniendo pulsado el botón y confirmando.

## Animaciones y arte

Abre [el laboratorio de animación](_dev/previews/laboratorio.tscn) en Godot y pulsa **F6** para comparar las tropas de ambos bandos. Usa **Espacio** para pausar y **← / →** para recorrer las poses. Activa **Atrás** para revisar el movimiento inverso. Puedes mostrar las articulaciones y probar armas, accesorios, caídas, celebraciones y el paso del jefe.

| [Esqueleto y vestuario](_dev/docs/ANIMACION_RECLUTA.md) | [Ilustraciones y categorías](_dev/docs/ARTE_CODICE.md) |
|---|---|
| ![Fotograma 6 del ciclo en ambos sentidos](docs/img/laboratorio.png) | ![Objetos del Códice](docs/img/objetos.png) |

## Capturas

| Montaje del recluta | Entrada al Centro de mando |
|---|---|
| ![Recluta equipado](docs/img/intro.png) | ![El guía llega al cuartel](docs/img/entrada.png) |

| Códice (libro) | Los siete especialistas |
|---|---|
| ![Códice](docs/img/codice.png) | ![Especialistas](docs/img/especialistas.png) |

| Planificación | Combate |
|---|---|
| ![Planificación](docs/img/planificacion.png) | ![Combate](docs/img/combate.png) |

| Órdenes doradas y duelo de la Ruleta rusa | Minimoto del Mecánico |
|---|---|
| ![Órdenes doradas](docs/img/ordenes.png) | ![Minimoto](docs/img/minimoto.png) |

En un Pixel 8 virtual:

![Planificación e Intendencia en Android](docs/img/movil.png)

| Ficha de un arma en el Códice | Batalla del menú |
|---|---|
| ![Códice: armas](docs/img/codice_armas.png) | ![Menú](docs/img/menu-1440p.png) |

## Cómo abrirlo y ejecutarlo

**Requisitos:** [Godot 4.7](https://godotengine.org/download) (versión estándar, no hace falta .NET).

1. Clona el repositorio:
   ```bash
   git clone https://github.com/adry2342/tropas-en-miniatura.git
   ```
2. Abre Godot → **Importar** → selecciona `project.godot`.
3. Pulsa **F5** (o ▶) para jugar. La escena inicial es `Scenes/UI/intro.tscn`.

**Exportar a Windows:** en Godot, *Proyecto → Exportar…* (hay presets de Windows y Android en `export_presets.cfg`; ajusta la ruta de salida). Necesitas instalar las plantillas de exportación de Godot 4.7.

## Estructura del proyecto

```
Assets/            Sprites, arte del Centro de mando (Assets/CommandCenter) y shaders
Resources/         Contenido en .tres: armas, objetos, habilidades y especialidades
Scenes/            Escenas: batalla, mapa, tropas y UI (menú, Centro de mando, paneles…)
Scripts/
  Autoloads/       GameStateManager (estado de la run), ProfileManager (perfil persistente),
                   SettingsManager (configuración) y EventBus (señales globales)
  Battle/          Batalla, cuadrícula de despliegue, balas, minas, efectos visuales
  Systems/         Reglas: estadísticas (TroopStats), economía, subida de nivel, tienda,
                   fábrica de unidades, efectos de habilidades, progresión de especialidades
  Troops/          Comportamiento e IA de las tropas
  UI/              Interfaz: Centro de mando, ficha de tropa, Códice, árbol, tienda…
docs/img/          Capturas para este README
_dev/              Desarrollo (no forma parte del juego): docs/ (GDD), previews/, checks/, tools/, art/, release/
addons/godot_ai/   Plugin del editor usado durante el desarrollo (MIT)
```

Todo el contenido (armas, objetos, habilidades, especialidades) se registra en `Scripts/Systems/game_content.gd`. Las estadísticas finales de una tropa salen siempre de `TroopStats.compute(card)`.


## Sonido: preparado, sin pistas todavía

**El juego está en silencio por decisión de diseño.** Los controles de volumen y las llamadas de audio siguen conectados. Hay ocho espacios de música independientes para la carga, el menú y Centro de mando, la Intendencia, la batalla, los dos tipos de jefe, la victoria y la derrota.

La [guía de sonido](_dev/docs/AUDIO.md) recoge los nombres exactos de las pistas y los efectos, las pautas de mezcla y las pruebas antes de exportar. Se puede incorporar un solo archivo sin tener que completar el resto.

## Partidas guardadas

- Se guardan en `%APPDATA%\Godot\app_userdata\Tropas en miniatura\`:
  - `profile.json` → juego exportado (.exe)
  - `profile_dev.json` → jugando desde el editor (F5), para no mezclar pruebas con la partida real
  - `settings.cfg` → configuración (vídeo, audio e interfaz)
  - Se guardan de forma segura: un `.tmp` mientras se escribe y la copia anterior en `.bak`
- En **Configuración → Pruebas (provisional)**, solo en builds de desarrollo, hay botones para *desbloquear todo*, *borrar la partida guardada* y *no guardar nada durante la sesión*. Se quitarán antes de publicar el juego.

## Estado y próximos pasos

- [x] Las siete especialidades con sus cuatro rangos.
- [ ] Ajustar el equilibrio con partidas reales.
- [x] **Modo Infinito** en revisión. Tres vidas, formación y refuerzos, guardado independiente y récord de ronda superada. Puedes continuar aunque retires veteranos de las cápsulas o abandonar desde Formación con confirmación.
- [ ] Incorporar pistas de música y efectos.
- [ ] Probar en un teléfono real: rendimiento, batería y tacto.

## Autores

- **adry2342** — desarrollo y diseño ([GitHub](https://github.com/adry2342))
- **mastelky-cloud** — desarrollo y diseño ([GitHub](https://github.com/mastelky-cloud))

Motor: [Godot Engine](https://godotengine.org) (MIT). Plugin de editor [Godot AI](addons/godot_ai/README.md) (MIT, en `addons/godot_ai/LICENSE`). Fuentes Cinzel, EB Garamond y Share Tech Mono (SIL OFL 1.1).

## Licencia

© 2026 adry2342 y Sergio García Figueiras. **Todos los derechos reservados.**

Este proyecto **no es de código abierto**. Su código, arte, diseño y nombre pertenecen a sus autores; no se permite copiarlo, modificarlo, redistribuirlo ni usarlo en otros proyectos sin permiso por escrito. Puedes descargar las versiones publicadas para jugar. Detalles y excepciones en [LICENSE](LICENSE).
