class_name CategoryBadge
extends Control
const Art := preload("res://Scripts/UI/supply_art.gd")

## Símbolo de la categoría de una habilidad, dibujado por código (no depende de la fuente):
##   △ Daño (rojo) · □ Tanque (verde) · S Movilidad (cian) · ○ Trampas y munición (ámbar).
## Trazo de color con contorno oscuro, como el resto del arte del juego.

const SYMBOLS := ["badge_damage", "badge_tank", "badge_speed", "badge_utility"]
const INK := Color(0.06, 0.05, 0.05, 0.95)
const CORE_BG := Color("#161826")
const RIM_BASE := Color("#b8ad96")


var category: int = 0:
	set(v):
		category = v
		queue_redraw()
## Fondo redondo oscuro detrás del símbolo (para ponerlo sobre cualquier celda).
var with_disc: bool = true:
	set(v):
		with_disc = v
		queue_redraw()
## Color del contorno (en el Códice, sobre pergamino, va con tinta marrón).
var ink: Color = INK:
	set(v):
		ink = v
		queue_redraw()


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
	if side <= 0.0:
		return
	var idx := clampi(category, 0, SYMBOLS.size() - 1)
	var center := size * 0.5
	var radius := side * 0.5
	if with_disc:
		var accent := SkillData.category_color(idx)
		var rim_col := RIM_BASE.lerp(accent, 0.24)
		var core_col := CORE_BG.lerp(accent, 0.07)
		var shadow_off := Vector2(0.0, maxf(0.9, side * 0.045))
		draw_circle(center + shadow_off, radius, Color(0.04, 0.03, 0.02, 0.34), true, -1.0, true)
		draw_circle(center, radius, ink, true, -1.0, true)
		draw_circle(center, radius * 0.87, rim_col, true, -1.0, true)
		draw_circle(center, radius * 0.77, core_col, true, -1.0, true)
		if side >= 16.0:
			var hi_w := clampf(side * 0.045, 0.9, 1.4)
			draw_arc(center, radius * 0.73, PI * 1.12, PI * 1.88, 16, Color(1.0, 0.98, 0.92, 0.15), hi_w, true)
	var symbol := Art.icon(SYMBOLS[idx])
	var ratio := (0.78 if side <= 16.0 else 0.75) if with_disc else 1.0
	var extent := Vector2.ONE * side * ratio
	draw_texture_rect(symbol, Rect2(center - extent * 0.5, extent), false)
