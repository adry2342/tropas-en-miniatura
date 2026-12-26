class_name CCLife
extends Control
## Parte viva de un objeto del Centro de mando: luces, agujas, pantallas y piezas que se mueven.
## Se dibuja encima de la imagen fija del objeto, en las medidas de la sala (1920 × 1080).
## Cada objeto tiene su guion en esta carpeta y solo rellena `_live()`.

const INK := Color("1b2536")
const ART := "res://Assets/CommandCenter/"
## Las imágenes se guardan a 1,5 veces la medida con la que se ven.
const TEXTURE_SCALE := 1.5

## Tiempo de la animación, en segundos.
var t := 0.0
## De 0 a 1 con suavidad: 1 = el ratón está encima (o tiene el foco del teclado).
var hover := 0.0
## 1 en el instante de la pulsación; baja a 0 en medio segundo.
var kick := 0.0
## 1 cuando el objeto dice que no (puerta cerrada, cápsula vacía); baja a 0.
var deny := 0.0
## Hay algo que atender en este objeto.
var attention := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	t += delta
	kick = move_toward(kick, 0.0, delta * 2.0)
	deny = move_toward(deny, 0.0, delta * 1.6)
	queue_redraw()


func _draw() -> void:
	_live()


func _live() -> void:
	pass


## Zonas que también responden al ratón y no están en la imagen fija del objeto.
func silhouette() -> Array[Rect2]:
	return []


## Onda de 0 a 1, para latidos y parpadeos suaves.
func wave(speed: float, phase := 0.0) -> float:
	return 0.5 + 0.5 * sin(t * speed + phase)


## Dibuja una capa con su punto `anchor` (medidas de la capa) en `at`, girada alrededor de ese punto.
func layer(tex: Texture2D, at: Vector2, anchor := Vector2.ZERO, angle := 0.0, zoom := Vector2.ONE, tint := Color.WHITE) -> void:
	draw_set_transform(at, angle, zoom)
	draw_texture_rect(tex, Rect2(-anchor, tex.get_size() / TEXTURE_SCALE), false, tint)
	draw_set_transform(Vector2.ZERO)


## Piloto redondo con contorno, brillo y halo. `power` de 0 (apagado) a 1.
func led(at: Vector2, radius: float, color: Color, power: float) -> void:
	draw_circle(at, radius * 2.3, Color(color, 0.26 * power), true, -1.0, true)
	draw_circle(at, radius + 2.6, INK, true, -1.0, true)
	draw_circle(at, radius, color.darkened(0.62).lerp(color, power), true, -1.0, true)
	draw_circle(at - Vector2(radius, radius) * 0.32, radius * 0.3, Color(1, 1, 1, 0.35 + 0.55 * power), true, -1.0, true)


func stroke(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() > 1:
		draw_polyline(points, color, width, true)
