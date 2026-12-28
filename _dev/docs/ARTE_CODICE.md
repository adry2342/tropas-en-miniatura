# Arte del Códice y de las tarjetas

![Ilustraciones de objetos en el Códice](../../docs/img/objetos.png)

## Un dibujo por ID

[GameContent](../../Scripts/Systems/game_content.gd) es el catálogo. Las armas conservan la ilustración que usa el personaje mediante `WeaponData.get_icon()`. Para objetos, especialidades y habilidades, [supply_art.gd](../../Scripts/UI/supply_art.gd) define cada motivo en `_art(id)`. `Art.for_entry(recurso)` dirige ambos casos. Los elementos auxiliares usan `Art.icon(id)`.

El Códice, las fichas, el panel flotante, la Intendencia, el selector de veteranos, las ofertas de ascenso y el terminal comparten estas texturas. En el Códice, la casilla y el detalle deben apuntar a la misma textura. Una entrada bloqueada usa `locked` hasta que se descubre. Los nombres, las descripciones y la accesibilidad siguen a cargo de controles de texto.

### Cómo dibujar una entrada

1. Confirma su ID en el recurso y en el catálogo. En `_art` incorpora un caso para esa clave. Conserva los ID de habilidades antiguas que pueden reaparecer en un veterano.
2. Trabaja sobre **100 × 100** con margen libre alrededor del contorno. El encuadre se extiende de −4 a 104 en ambos ejes. Usa tinta oscura `#211929` de 4,3 unidades, uniones y extremos redondeados, colores de la paleta al inicio del archivo, una sombra y una luz. Prueba la silueta a 16, 24 y 48 píxeles. La lectura a tamaño de inventario manda sobre el detalle.
3. Elige un motivo que explique la función. Por ejemplo, la munición venenosa lleva una calavera, la perforante una punta de flecha y la aturdidora un rayo. Reutiliza primitivas, conserva una silueta distintiva para cada entrada y evita letras pequeñas y pictogramas de la fuente del sistema.
4. Usa `_p` para una forma con relleno y borde, `_fill` para sombras o luces, `_line` para trazos, `_dot` para remaches y `_at` para situar o inclinar un conjunto. `icon()` genera una textura de 256 × 256, corrige el alfa de los bordes, crea mipmaps y la guarda en caché por ID.
5. Presenta la textura con `UiKit.icon_rect`, `UiKit.icon_label` o un botón con filtrado lineal con mipmaps. Mantén la proporción. En botones pequeños limita el ancho de icono y verifica que el texto puede envolver o recortarse con elipsis. Un boceto hecho fuera del proyecto se integra como fuente reproducible en el mismo catálogo.

### Categorías

[CategoryBadge](../../Scripts/UI/category_badge.gd) dibuja el símbolo encima de la ilustración. El disco oscuro separa los trazos tanto del pergamino como de las fichas. El significado debe conservarse al cambiar de tamaño y de pantalla.

| Índice de SkillData | ID | Forma y color | Significado |
|---|---|---|---|
| 0 | `badge_damage` | Triángulo coral | Daño |
| 1 | `badge_tank` | Cuadrado verde | Tanque |
| 2 | `badge_speed` | S celeste | Movilidad |
| 3 | `badge_utility` | Círculo ámbar | Trampas y munición |

Para cambiar el orden de categorías actualiza `SkillData.CATEGORY_NAMES`, `CategoryBadge.SYMBOLS` y las pruebas conjuntamente. La S es una curva vectorial. El tamaño y la legibilidad se mantienen al cambiar la fuente de la interfaz.

## Composición del libro

- Mantén la retícula de 5 × 5 en las páginas densas. Los capítulos de objetos, armas y especialidades usan cuatro columnas con espacio para el distintivo, el marco de selección y la nota inferior. El encuadre incluye las cintas al abrir y centra la cubierta al cerrar. Un giro lee una imagen de la pantalla para recortar las dos hojas.
- El medallón, el título, las etiquetas y la ficha inferior comparten una columna. Verifica las descripciones largas de armas y las sinergias de especialidades desbloqueadas. Reserva el pie para la numeración y los botones. Durante la selección, el realce de la casilla y el medallón termina al asentarse ambos.
- En la tabla de armas usa los datos de `WeaponData` con hasta dos decimales. Presenta precisión base en puntos. Distingue golpes y disparos, y muestra cargador solo en armas de proyectil. El daño de la escopeta se expresa por perdigón y la bonificación es multiplicativa.

## Verificación

```sh
godot --headless --fixed-fps 60 res://_dev/checks/codex_art.tscn
godot --fixed-fps 60 res://_dev/checks/codex_art.tscn -- --capturas
godot --fixed-fps 60 res://_dev/checks/codex_art.tscn -- --capturas --qhd
```

La prueba recorre todos los objetos, las 7 especialidades, las 53 habilidades activas, las 17 heredadas y las imágenes auxiliares, incluidas la medalla y los cuatro distintivos. Son **118 ilustraciones** además de las armas (2026-12-28). Comprueba existencia, transparencia en los bordes, mipmaps, dibujos duplicados y correspondencia entre casilla, detalle y categoría. La prueba pulsa las casillas, mide la ficha respecto a la página y el pie, pasa hojas en ambos sentidos, revisa los datos de escopeta y cuchillo y repite las especialidades con todas disponibles en memoria. También crea tarjetas de recluta y veterano para comprobar el marco del arma.

Revisa `_dev/shots/galeria.png`, las cinco dobles páginas `codice_0` a `codice_4` y los archivos `codice_abierto`, `codice_escopeta`, `codice_cuchillo`, `codice_rifle_francotirador`, `terminal`, `tarjetas`, `ficha` y `ascenso`. Compara los colores y el grosor a 720p y 1440p. En un contenido nuevo comprueba que se distingue de sus vecinos y que el distintivo deja visible el motivo. El detector de duplicados solo reconoce imágenes idénticas.

Consulta la [guía del esqueleto](ANIMACION_RECLUTA.md) si una entrada modifica el uniforme, el arma en mano o la animación.
