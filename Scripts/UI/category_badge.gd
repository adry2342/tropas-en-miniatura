class_name CategoryBadge
extends Control
const Art := preload("res://Scripts/UI/supply_art.gd")

## Símbolo de la categoría de una habilidad, dibujado por código (no depende de la fuente):
##   △ Daño (rojo) · □ Tanque (verde) · S Movilidad (cian) · ○ Trampas y munición (ámbar).
## Trazo de color con contorno oscuro, como el resto del arte del juego.

const SYMBOLS := ["badge_damage", "badge_tank", "badge_speed", "badge_utility"]
const INK := Color(0.06, 0.05, 0.05, 0.95)


var category: int = 0:
	set(v):
		category = v
		queue_redraw()
## Fondo redondo oscuro detrás del símbolo (para ponerlo sobre cualquier celda).
var with_disc: bool = true
## Color del contorno (en el Códice, sobre pergamino, va con tinta marrón).
var ink: Color = INK


static func make(cat: int, px: float = 18.0, disc: bool = true) -> CategoryBadge:
	var b := CategoryBadge.new()
	b.category = cat
	b.with_disc = disc
	b.custom_minimum_size = Vector2(px, px)
	b.size = Vector2(px, px)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = SkillData.CATEGORY_NAMES[clampi(cat, 0, 3)]
	return b


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var side := minf(size.x, size.y)
	var center := size * 0.5
	if with_disc:
		draw_circle(center, side * 0.5, ink, true, -1.0, true)
		draw_circle(center, side * 0.43, Color("202033"), true, -1.0, true)
	var symbol := Art.icon(SYMBOLS[clampi(category, 0, SYMBOLS.size() - 1)])
	var extent := Vector2.ONE * side * (0.86 if with_disc else 1.0)
	draw_texture_rect(symbol, Rect2(center - extent * 0.5, extent), false)
