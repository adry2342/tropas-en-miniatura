class_name SpecialtyTreePanel
extends Control
## Expositor de especialidades (meta-progresión entre runs): un blíster de juguete colgado de un tablero de tienda.
##  - El cartón impreso cuelga de su percha. A la izquierda, la figura en su burbuja; sin conseguir, solo su silueta
##    y una pegatina que dice cómo se consigue.
##  - A la derecha, los rangos I–IV: cuatro piezas en burbujas unidas por una línea troquelada, cada una con su nombre,
##    lo que hace, su precio y su estado. Debajo, la pasiva que tiene ahora la especialidad.
##  - Abajo, la colección: una tira de siete cromos.
## El reparto se calcula con el tamaño de la ventana y el texto se ajusta a su hueco (`_arrange`).
## Comprobación: _dev/checks/specialty_panel.tscn. Esc o ✕ → emite `closed` y se libera.

signal closed

const Art := preload("res://Scripts/UI/supply_art.gd")
const GroundShadow := preload("res://Scripts/Troops/ground_shadow.gd")
const RANKS := SpecialtyProgression.MAX_RANK
const ROMAN: Array[String] = ["", "I", "II", "III", "IV"]

const NAVY := Color("2e3947")
const CREAM := Color("eae0c8")
const INK := Color("271a20")
const INK_SOFT := Color("6b5a52")
const STICKER := Color("f6c63f")
const LEAF := Color("4f8a4a")
const GREY := Color("77808c")

const MIN_FRAME := Vector2(1124, 628)
const MAX_FRAME := Vector2(1380, 820)
const TOP := 44.0            # borde superior del cartón; encima asoma la percha
const PAD := 14.0            # margen de la burbuja para su sombra y su pestaña
const FOOT := 48.0

## Tablero perforado de tienda, con la luz cayendo desde arriba.
const WALL_SHADER := """shader_type canvas_item;
uniform vec2 px;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.0)) * px;
	float aa = length(dFdx(p));
	vec2 c = mod(p + 19.0, 38.0) - 19.0;
	float light = 1.0 - smoothstep(0.1, 1.15, length((UV - vec2(0.5, 0.22)) * vec2(1.25, 1.0)));
	vec3 col = mix(vec3(0.070, 0.082, 0.105), vec3(0.165, 0.190, 0.232), light);
	float hole = 1.0 - smoothstep(3.2 - aa, 3.2 + aa, length(c));
	float lip = 1.0 - smoothstep(3.2 - aa, 3.2 + aa, length(c - vec2(0.0, 1.4)));
	col += 0.05 * light * max(0.0, lip - hole);
	COLOR = vec4(mix(col, col * 0.42, hole), 1.0);
}"""

## Cartón troquelado: percha con agujero, canto, margen sin tinta e impresión algo desplazada.
const CARD_SHADER := """shader_type canvas_item;
uniform vec2 px;
uniform vec2 origin;
uniform float w;
uniform float top;
uniform float bottom;
uniform float edge;
uniform vec2 burst;
uniform float floor_y;
uniform vec4 tint : source_color;
uniform vec4 navy : source_color;
uniform vec4 cream : source_color;
float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float card(vec2 p) {
	float a = box(p - vec2(w * 0.5, (top + bottom) * 0.5), vec2(w * 0.5, (bottom - top) * 0.5), 24.0);
	float b = box(p - vec2(w * 0.5, 34.0), vec2(104.0, 32.0), 16.0);
	float h = clamp(0.5 + 0.5 * (b - a) / 16.0, 0.0, 1.0);
	return mix(b, a, h) - 16.0 * h * (1.0 - h);
}
float slot(vec2 p) {
	p -= vec2(w * 0.5, 25.0);
	return min(length(p) - 10.0, length(vec2(max(abs(p.x) - 27.0, 0.0), p.y)) - 5.5);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * px - origin;
	float aa = max(0.001, length(dFdx(p)));
	float d = max(card(p), -slot(p));
	vec2 low = p - vec2(0.0, 5.0);
	float side = max(card(low), -slot(low));
	vec2 far = p - vec2(4.0, 15.0);
	float shade = 0.55 * (1.0 - smoothstep(-14.0, 20.0, max(card(far), -slot(far))));
	// Impresión: azul, abanico del oficio y trama de puntos en la frontera
	float t = p.x - edge + (p.y - top) * 0.09;
	vec2 b = p - burst;
	float a = atan(b.y, b.x) * 13.0;
	float ray = smoothstep(-0.5, 0.5, sin(a) / max(0.001, 13.0 * aa / max(1.0, length(b))));
	vec3 color = mix(tint.rgb * 0.80, tint.rgb, ray);
	color = mix(color, mix(tint.rgb, vec3(1.0, 0.97, 0.88), 0.55), 0.55 * (1.0 - smoothstep(20.0, 210.0, length(b))));
	vec2 g = mat2(vec2(0.7071, -0.7071), vec2(0.7071, 0.7071)) * p / 9.0;
	float grid = length(fract(g) - 0.5) * 9.0;
	color = mix(color, tint.rgb * 0.38, 1.0 - smoothstep(-aa, aa, grid - 7.0 * clamp((p.y - floor_y + 34.0) / 46.0, 0.0, 1.0)));
	float dots = grid - 7.0 * (1.0 - clamp((t + 10.0) / 74.0, 0.0, 1.0));
	vec3 ink = mix(navy.rgb, tint.rgb * mix(0.86, 0.38, clamp((p.y - floor_y + 34.0) / 46.0, 0.0, 1.0)), (1.0 - smoothstep(-aa, aa, dots)) * step(t, 64.0));
	ink = mix(color, ink, smoothstep(-aa, aa, t));
	ink = mix(ink, ink * 0.86, smoothstep(bottom - 150.0, bottom, p.y));
	vec2 off = p - vec2(1.6, 1.2);
	float print = max(card(off), -slot(p) + 1.0) + 6.5;
	vec3 face = mix(ink, cream.rgb, smoothstep(-aa, aa, print));
	face *= 0.965 + 0.05 * hash(floor(p * 1.6)) + 0.035 * soft(p * vec2(0.035, 0.05));
	face += 0.10 * smoothstep(-2.4, -0.4, d) * step(p.y, bottom - 20.0);
	vec4 res = vec4(0.03, 0.035, 0.05, shade);
	float s = 1.0 - smoothstep(-aa, aa, side);
	res = mix(res, vec4(cream.rgb * 0.56, 1.0), s);
	COLOR = mix(res, vec4(face, 1.0), 1.0 - smoothstep(-aa, aa, d));
}"""

## Burbuja de plástico. Detrás de la pieza (front = false): sombra, pestaña sellada y hueco. Delante: película,
## borde fino y dos brillos; `sweep` es el reflejo que la cruza al comprar.
const BUBBLE_SHADER := """shader_type canvas_item;
uniform vec2 px;
uniform float r;
uniform bool front;
uniform bool hollow;
uniform float sweep = -1.0;
uniform vec4 fill : source_color = vec4(1.0);
uniform vec4 rim : source_color = vec4(1.0, 1.0, 1.0, 0.5);
float box(vec2 p, vec2 b, float k) {
	vec2 q = abs(p) - b + k;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - k;
}
void fragment() {
	vec2 p = (UV - 0.5) * px;
	vec2 b = px * 0.5 - 14.0;
	float aa = max(0.001, length(dFdx(p)));
	float d = box(p, b, r);
	float inside = 1.0 - smoothstep(-aa, aa, d);
	vec2 u = p / b;
	if (!front) {
		vec4 c = vec4(0.03, 0.035, 0.05, 0.5 * (1.0 - smoothstep(-6.0, 9.0, box(p - vec2(1.0, 4.0), b, r))));
		float lip = 1.0 - smoothstep(6.0 - aa, 6.0 + aa, d);
		c = mix(c, vec4(mix(c.rgb, vec3(1.0), 0.45), max(c.a, 0.30)), lip);
		vec3 f = fill.rgb;
		if (hollow) {
			f *= 1.0 - 0.55 * (1.0 - smoothstep(0.0, 15.0, -box(p - vec2(0.0, 7.0), b, r)));
			f += 0.07 * smoothstep(0.2, 1.0, u.y);
		} else {
			f = mix(f * 1.14, f * 0.74, smoothstep(0.1, 1.25, length(u - vec2(-0.1, -0.2))));
		}
		COLOR = mix(c, vec4(f, 1.0), inside);
	} else {
		float line = 1.0 - smoothstep(0.8 - aa * 0.5, 0.8 + aa, abs(d + 0.8));
		float one = smoothstep(-aa, aa, -d - 6.0) * smoothstep(-aa, aa, box(p - vec2(8.0, 9.0), b - 6.0, r - 6.0)) * smoothstep(0.35, -0.45, u.x + u.y * 0.8);
		float two = smoothstep(-aa, aa, -d - 6.0) * smoothstep(-aa, aa, box(p + vec2(5.0, 6.0), b - 6.0, r - 6.0)) * smoothstep(0.75, 1.25, u.x + u.y);
		float band = p.x + p.y * 0.55 - mix(-b.x - b.y, b.x + b.y, sweep);
		float flash = step(0.0, sweep) * (1.0 - smoothstep(9.0, 17.0, abs(band))) + step(0.0, sweep) * (1.0 - smoothstep(2.0, 5.0, abs(band - 27.0)));
		float a = inside * (0.025 + 0.14 * one + 0.11 * two + 0.5 * flash);
		COLOR = mix(vec4(1.0, 1.0, 1.0, a), rim, line * rim.a);
		COLOR.a = max(a, line * rim.a);
	}
}"""

static var _pieces_cache := {}
static var _shaders := {}

## Especialidad mostrada.
var selected_id := ""

var _frame: Control
var _dims := Vector2.ZERO            # tamaño del expositor antes de escalar
var _card: Control
var _print: ColorRect
var _path: Control
var _sheet: Panel
var _misprint: Panel
var _figure: Control
var _rig: TroopRig
var _sticker: Panel
var _claim_button: Button
var _name: Label
var _number: Label
var _about: Label
var _weapons: HBoxContainer
var _passive_title: Label
var _passive: Label
var _medals: Label
var _cromos := {}
var _slots: Array[Dictionary] = []   # por rango: bubble, art, back, front, title, text, foot, icon, line, note
var _time := 0.0
var _cheer_t := -1.0
var _drop_rank := -1                 # pieza que está cayendo en su hueco (0 = la figura)
var _drop_t := 1.0
var _sway_t := 9.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var specs := GameContent.specialties()
	selected_id = specs[0].id if not specs.is_empty() else ""
	_build()
	var pm := _pm()
	if pm and pm.has_signal("progress_changed"):
		pm.progress_changed.connect(refresh)
	get_viewport().size_changed.connect(_build)
	_sway_t = 0.0
	Audio.sfx(&"ui_open")


func _pm() -> Node:
	return get_node_or_null("/root/ProfileManager")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.sfx(&"ui_close")
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	_time += delta
	# El blíster se balancea en su gancho al colgarlo
	_sway_t += delta
	_card.rotation = 0.014 * exp(-_sway_t * 4.2) * cos(_sway_t * 11.0) if _sway_t < 1.6 else 0.0
	if _drop_t < 1.0:
		_drop_t = minf(1.0, _drop_t + delta * 1.35)
		_pose_drop()
	for i in _slots.size():
		if _slots[i].state == "next" and not _slots[i].foot.disabled:
			_rim(_slots[i].front, Color(STICKER, 0.75 + 0.25 * sin(_time * 3.4)))
	if _cheer_t < 0.0:
		_rig.animate(delta, false, 0.0, false)
		return
	_cheer_t += delta
	_rig.cheer(1, _cheer_t, delta, false)
	if _cheer_t > 1.8:
		_cheer_t = -1.0
		_place_troop()


# ================================================================ API

func select_specialty(id: String) -> void:
	var sp := GameContent.find_specialty(id)
	if sp == null:
		return
	if id != selected_id:
		_sway_t = 0.0
	selected_id = id
	_cheer_t = -1.0
	_drop_t = 1.0
	_pose_drop()
	_place_troop()
	refresh()


## Compra el siguiente rango de la especialidad elegida. Devuelve true si se desbloqueó.
func unlock_selected() -> bool:
	var pm := _pm()
	if pm == null or get_unlock_button() == null:
		return false
	return _finish(pm.unlock_next(selected_id), _rank(selected_id))


## Activa la especialidad elegida si su hito ya se alcanzó.
func claim_selected() -> bool:
	var pm := _pm()
	if pm == null or not pm.has_method("claim_specialty"):
		return false
	return _finish(pm.claim_specialty(selected_id), 0)


## La pieza nueva cae en su hueco y la figura lo celebra.
func _finish(ok: bool, rank: int) -> bool:
	Audio.sfx(&"level_up" if ok else &"ui_error")
	if ok:
		_place_troop()
		_cheer_t = 0.0
		_rig.start_cheer()
		_drop_rank = rank
		_drop_t = 0.0
		_pose_drop()
	refresh()
	return ok


## Botón de la mejora que toca comprar (deshabilitado si faltan medallas); null si no hay ninguna a la venta.
func get_unlock_button() -> Button:
	for slot in _slots:
		if slot.state == "next":
			return slot.foot
	return null


# ================================================================ estado

func _rank(id: String) -> int:
	var pm := _pm()
	return int(pm.get_rank(id)) if pm else 0


func _claimable(id: String) -> bool:
	var pm := _pm()
	return pm != null and pm.has_method("is_specialty_claimable") and pm.is_specialty_claimable(id)


## Rango 0: "base", "claimable" o "sealed". Mejoras: "unlocked", "next", "locked" o "pending" (aún sin contenido:
## nunca se vende).
func node_state(id: String, r: int) -> String:
	var open := SpecialtyProgression.is_unlocked(id)
	if r == 0:
		return "base" if open else ("claimable" if _claimable(id) else "sealed")
	if not SpecialtyProgression.has_upgrade(id, r):
		return "pending"
	var rank := _rank(id) if open else -1
	return "unlocked" if r <= rank else ("next" if r == rank + 1 else "locked")


## Tinta impresa del oficio y su versión oscura para escribir sobre el cartón claro.
static func _tone(c: Color, dark := false) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * 1.15 + 0.1, 0.25, 0.8), 0.36) if dark \
			else Color.from_hsv(c.h, clampf(c.s * 1.1, 0.2, 0.74), 0.80)


# ================================================================ construcción

## Monta el expositor a la medida de la ventana: en pantallas altas o anchas crece en vez de dejar márgenes vacíos.
func _build() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport_rect().size
	var s := minf(1.0, minf(vp.x / (MIN_FRAME.x + 24.0), vp.y / (MIN_FRAME.y + 16.0)))
	var dims := (vp / s - Vector2(28, 18)).clamp(MIN_FRAME, MAX_FRAME).floor()
	if _frame and dims == _dims:
		_frame.scale = Vector2(s, s)
		_frame.position = ((vp - dims * s) * 0.5).round()
		get_node("Wall").material.set_shader_parameter("px", vp / s)
		return
	_dims = dims
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_slots.clear()
	_cromos.clear()
	_rig = null
	var wall := _shaded(self, WALL_SHADER, Rect2(), {"px": vp / s})
	wall.name = "Wall"
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame = _box(self, "Display", Rect2(((vp - dims * s) * 0.5).round(), dims))
	_frame.scale = Vector2(s, s)
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_build_header()
	_build_card()
	_build_collection()
	_place_troop()
	refresh()


## Cuerpo de letra de partida: en pantallas altas sobra sitio para escribir más grande.
func _max_px() -> int:
	return 19 if _dims.y > 720.0 else 17


func _strip_h() -> float:
	return clampf(_dims.y * 0.125, 78.0, 104.0)


func _bottom() -> float:
	return _dims.y - _strip_h() - 19.0


func _fig_rect() -> Rect2:
	var w := clampf(_dims.x * 0.232 + (_dims.y - MIN_FRAME.y) * 0.13, 256.0, 310.0)
	return Rect2(22, TOP + 22, w, (_bottom() - TOP) * 0.66)


func _troop_h() -> float:
	return minf(_fig_rect().size.y * 0.74, _fig_rect().size.x * 0.9)


## Altura de la peana; en burbujas muy altas sube para centrar la figura.
func _stand_y() -> float:
	return _fig_rect().size.y - 40.0 - (_fig_rect().size.y * 0.74 - _troop_h()) * 0.45


func _build_header() -> void:
	var title := _ink(_frame, "Title", "Especialidades", 26, CREAM, Rect2(6, 0, 330, 38))
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var purse := Panel.new() # etiqueta de precio
	purse.name = "Medals"
	purse.position = Vector2(_dims.x - 178, 0)
	purse.size = Vector2(118, 38)
	purse.add_theme_stylebox_override("panel", _flat(CREAM, 10, 3))
	purse.mouse_filter = Control.MOUSE_FILTER_STOP
	UiKit.bind_tap_tip(purse, "Medallas de mando\n" + SpecialtyProgression.medals_hint())
	_frame.add_child(purse)
	_icon(purse, Art.icon("medal"), Rect2(12, 4, 30, 30))
	_medals = _ink(purse, "MedalsLabel", "0", 21, INK, Rect2(44, 0, 64, 38))
	_medals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_medals.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var off := _button(_frame, "CloseButton", Rect2(_dims.x - 48, -5, 48, 48), CREAM, 24)
	off.text = "✕"
	off.tooltip_text = "Volver al cuartel (Esc)"
	off.add_theme_font_size_override("font_size", 19)
	off.pressed.connect(close)
	UiKit.bind_button_sfx(off, -4.0, &"")


func _build_card() -> void:
	_card = _box(_frame, "Card", Rect2(Vector2.ZERO, _dims))
	_card.pivot_offset = Vector2(_dims.x * 0.5, 20)
	var fig := _fig_rect()
	var room := Rect2(-24, -8, _dims.x + 56, _bottom() + 44)
	_print = _shaded(_card, CARD_SHADER, room, {"px": room.size, "origin": -room.position, "w": _dims.x, "top": TOP,
		"bottom": _bottom(), "edge": fig.end.x + 50.0, "burst": fig.get_center(), "floor_y": fig.end.y, "navy": NAVY, "cream": CREAM})
	# Gancho del tablero, dentro del agujero de colgar
	var peg := _box(_frame, "Peg", Rect2(_dims.x * 0.5, 20, 0, 0))
	peg.draw.connect(func():
		peg.draw_circle(Vector2(2, 7), 9, Color(0, 0, 0, 0.35), true, -1, true)
		peg.draw_circle(Vector2.ZERO, 8.5, Color("5d6673"), true, -1, true)
		peg.draw_circle(Vector2(-0.6, -0.8), 7, Color("aeb8c4"), true, -1, true)
		peg.draw_circle(Vector2(-2.4, -2.8), 2.6, Color("eef3f7"), true, -1, true))

	_figure = _box(_card, "Figure", fig)
	var area := Rect2(-PAD * Vector2.ONE, fig.size + PAD * 2.0 * Vector2.ONE)
	_shaded(_figure, BUBBLE_SHADER, area, {"px": area.size, "r": 74.0, "front": false}).name = "Back"
	var stand := _box(_figure, "Stand", Rect2(fig.size.x * 0.5, _stand_y(), 0, 0))
	stand.draw.connect(_draw_stand.bind(stand))
	_shaded(_figure, BUBBLE_SHADER, area, {"px": area.size, "r": 74.0, "front": true}).name = "Front"
	_number = _ink(_figure, "Number", "", 15, INK, Rect2(-10, -8, 96, 30))
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.add_theme_stylebox_override("normal", _flat(CREAM, 6, 2))
	_number.rotation_degrees = -5.0
	_about = _ink(_card, "Description", "", 15, CREAM, Rect2(fig.position.x, fig.end.y + 14, fig.size.x, _bottom() - fig.end.y - 28), true)
	_sticker = Panel.new()
	_sticker.name = "HowTo"
	_sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sticker.add_theme_stylebox_override("panel", _flat(STICKER, 10, 5))
	_sticker.rotation_degrees = -2.0
	_figure.add_child(_sticker)
	_ink(_sticker, "Title", "", 14, Color("8a2f1d"), Rect2(14, 9, fig.size.x - 20, 20))
	_ink(_sticker, "Text", "", 18, INK, Rect2(14, 29, fig.size.x - 20, 48), true)
	_claim_button = _button(_sticker, "ClaimButton", Rect2(12, 80, fig.size.x - 16, FOOT), LEAF, 10)
	_claim_button.text = "Activar"
	_claim_button.add_theme_font_size_override("font_size", 19)
	_claim_button.pressed.connect(claim_selected)
	UiKit.bind_button_sfx(_claim_button)

	var x := fig.end.x + 58.0
	var w := _dims.x - x - 24.0
	_name = _ink(_card, "SpecialtyName", "", 38, CREAM, Rect2(x, TOP + 13, w - 230, 46))
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_weapons = HBoxContainer.new()
	_weapons.name = "Weapons"
	_weapons.alignment = BoxContainer.ALIGNMENT_END
	_weapons.position = Vector2(x + w - 230, TOP + 16)
	_weapons.size = Vector2(230, 36)
	_weapons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_weapons)
	_misprint = Panel.new()
	_sheet = Panel.new()
	for p in [_misprint, _sheet]:
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card.add_child(p)
	_sheet.name = "Sheet"
	_sheet.add_theme_stylebox_override("panel", _flat(CREAM, 14))
	_sheet.draw.connect(_draw_folds)
	_path = _box(_card, "Path", Rect2())
	_path.draw.connect(_draw_path)
	for r in range(1, RANKS + 1):
		_build_slot(r)
	_passive_title = _ink(_card, "PassiveTitle", "", 16, CREAM, Rect2(x, 0, w, 22))
	_passive = _ink(_card, "PassiveText", "", 15, CREAM, Rect2(x, 0, w, 40), true)


func _build_slot(r: int) -> void:
	var x := _fig_rect().end.x + 58.0
	var w := (_dims.x - x - 24.0) / RANKS
	var d := clampf(105.0 + (_dims.y - MIN_FRAME.y) * 0.3, 105.0, w * 0.74)
	var bubble := _box(_card, "Piece%d" % r, Rect2(x + w * (r - 0.5) - d * 0.5, TOP + 60, d, d))
	bubble.pivot_offset = bubble.size * 0.5
	var area := Rect2(-PAD * Vector2.ONE, (d + PAD * 2.0) * Vector2.ONE)
	var back := _shaded(bubble, BUBBLE_SHADER, area, {"px": area.size, "r": d * 0.5, "front": false})
	var art := _box(bubble, "Art", Rect2(Vector2.ONE * d * 0.16, Vector2.ONE * d * 0.68))
	art.pivot_offset = art.size * 0.5
	art.draw.connect(_draw_piece.bind(art, r))
	var front := _shaded(bubble, BUBBLE_SHADER, area, {"px": area.size, "r": d * 0.5, "front": true})
	var tag := _ink(bubble, "Roman", ROMAN[r], 15, CREAM, Rect2(-4, -2, 32, 26))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var left := x + w * (r - 1) + 11.0
	var title := _ink(_card, "Title%d" % r, "", 17, INK, Rect2(left, bubble.position.y + d + 6.0, w - 22.0, 23))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var text := _ink(_card, "Text%d" % r, "", 15, INK, Rect2(left, title.position.y + 25.0, w - 22.0, 60), true)
	var foot := _button(_card, "Foot%d" % r, Rect2(left - 2.0, 0, w - 18.0, FOOT), STICKER, 10)
	foot.pressed.connect(unlock_selected)
	UiKit.bind_button_sfx(foot)
	UiKit.bind_disabled_error_sfx(foot)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(col)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	var line := _ink(row, "Line", "", 17, INK)
	var icon := UiKit.icon_rect(Art.icon("medal"), 26)
	row.add_child(icon)
	var price := _ink(row, "Price", "", 18, INK)
	var note := _ink(col, "Note", "", 13, INK_SOFT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slots.append({"state": "", "bubble": bubble, "back": back, "art": art, "front": front, "tag": tag, "title": title,
		"text": text, "foot": foot, "line": line, "icon": icon, "price": price, "note": note})


## Tira de cromos: los siete siguen unidos por el troquel; el elegido se levanta.
func _build_collection() -> void:
	var specs := GameContent.specialties()
	var h := _strip_h()
	var w := _dims.x / maxi(1, specs.size())
	var strip := _box(_frame, "Collection", Rect2(0, _dims.y - h, _dims.x, h))
	for i in specs.size():
		var sp := specs[i]
		var b := _button(strip, "Spec_%s" % sp.id, Rect2(i * w, 0, w, h), CREAM, 0)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(select_specialty.bind(sp.id))
		UiKit.bind_button_sfx(b)
		b.draw.connect(_draw_cromo.bind(b, i))
		var photo := _box(b, "Photo", Rect2(8, 8, 52, h - 16))
		photo.clip_contents = true
		var bust := TroopRig.new()
		bust.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		photo.add_child(bust)
		bust.configure(h * 1.62, false, false, 0, sp.id)
		bust.animate(0.0, false, 0.0, false)
		bust.position = Vector2(26, h * 0.80)
		var n := _ink(b, "NameLabel", sp.display_name, 15, INK, Rect2(66, h * 0.5 - 25, w - 72, 24))
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_fit_line(n, 16)
		_ink(b, "StatusLabel", "", 13, INK, Rect2(66, h * 0.5 + 2, w - 72, 18))
		_cromos[sp.id] = b


# ================================================================ refresco

func refresh() -> void:
	var sp := GameContent.find_specialty(selected_id)
	if _frame == null or sp == null:
		return
	var pm := _pm()
	var medals := int(pm.medals) if pm else 0
	_medals.text = str(medals)
	for id in _cromos:
		_refresh_cromo(_cromos[id], id)
	var st := node_state(sp.id, 0)
	var tone := _tone(sp.color) if st != "sealed" else GREY
	_print.material.set_shader_parameter("tint", tone)
	var back: ShaderMaterial = _figure.get_node("Back").material
	back.set_shader_parameter("fill", tone.lightened(0.42) if st == "base" else tone.darkened(0.12))
	back.set_shader_parameter("hollow", st != "base")
	var specs := GameContent.specialties()
	_number.text = "Nº %d de %d" % [specs.find(sp) + 1, specs.size()]
	_name.text = sp.display_name
	_name.add_theme_color_override("font_shadow_color", tone) # segunda tinta, desplazada
	_name.add_theme_constant_override("shadow_offset_x", 3)
	_name.add_theme_constant_override("shadow_offset_y", 3)
	_misprint.add_theme_stylebox_override("panel", _flat(tone, 14))
	_about.text = _tidy(sp.description)
	_fit_text([_about], _max_px())
	_refresh_weapons(sp)
	_refresh_sticker(sp, st)
	_passive_title.text = ("Ahora hace: " if st == "base" else "Lo que hará: ") + sp.passive_name
	_passive_title.add_theme_color_override("font_color", tone.lightened(0.35))
	_passive.text = _tidy(SpecialtyProgression.passive_text(sp))
	for r in range(1, RANKS + 1):
		_refresh_slot(sp, r, medals, tone)
	_arrange(sp)


func _refresh_slot(sp: SpecialtyData, r: int, medals: int, tone: Color) -> void:
	var slot := _slots[r - 1]
	var st := node_state(sp.id, r)
	var node := SpecialtyProgression.node(sp.id, r)
	var cost := SpecialtyProgression.cost(sp.id, r)
	var kept := st == "pending" and SpecialtyProgression.is_unlocked(sp.id) and r <= _rank(sp.id)
	slot.state = st
	slot.title.text = str(node.get("name", "Mejora %s" % ROMAN[r]))
	slot.text.text = "Esta pieza todavía se está preparando." if st == "pending" else _tidy(str(node.get("description", "")))
	var missing := maxi(0, cost - medals)
	slot.line.text = ""
	slot.note.text = ""
	slot.price.text = str(cost)
	slot.icon.texture = Art.icon("medal")
	var body := Color(INK, 0.07)
	match st:
		"unlocked":
			slot.line.text = "Conseguida"
			slot.price.text = ""
			slot.icon.texture = _piece_art("check", 0)
			body = LEAF
		"next":
			body = STICKER if missing == 0 else Color("d9cba8")
			slot.line.text = "Conseguir" if missing == 0 else ""
			if missing:
				slot.note.text = "Te falta 1 medalla" if missing == 1 else "Te faltan %d medallas" % missing
		"locked":
			slot.note.text = "Antes, la pieza %s" % ROMAN[r - 1] if SpecialtyProgression.is_unlocked(sp.id) else "Primero, la figura"
		"pending":
			slot.price.text = ""
			slot.line.text = "En preparación"
			slot.note.text = "Conservas el rango" if kept else ""
	slot.icon.visible = st != "pending"
	slot.note.visible = slot.note.text != ""
	slot.foot.disabled = st != "next" or missing > 0
	_paint(slot.foot, body, 10, st == "next")
	var ink := CREAM if st == "unlocked" else (INK if st == "next" else INK_SOFT)
	slot.line.add_theme_color_override("font_color", ink)
	slot.price.add_theme_color_override("font_color", ink)
	slot.icon.modulate.a = 1.0 if st in ["next", "unlocked"] else 0.65
	var got := st == "unlocked"
	var back: ShaderMaterial = slot.back.material
	back.set_shader_parameter("hollow", not (got or st == "next"))
	back.set_shader_parameter("fill", tone if got else (CREAM.darkened(0.06) if st == "next" else NAVY.lightened(0.07)))
	_rim(slot.front, Color(STICKER, 0.9) if st == "next" else Color(1, 1, 1, 0.55 if got else 0.32))
	var tag := _flat(_tone(tone, true) if got else (INK if st == "next" else NAVY.darkened(0.25)), 8)
	tag.border_color = Color(CREAM, 0.75 if got or st == "next" else 0.25)
	tag.set_border_width_all(1)
	slot.tag.add_theme_stylebox_override("normal", tag)
	slot.art.queue_redraw()


## Reparte la altura de la derecha: el mismo cuerpo de letra para las cuatro piezas y la pasiva, el mayor que quepa.
## Mide la pasiva más larga de todos los rangos para que nada se mueva al comprar.
func _arrange(sp: SpecialtyData) -> void:
	var first: Control = _slots[0].text
	var room := _bottom() - 14.0 - first.position.y
	var fixed := 6.0 + FOOT + 9.0 + 9.0 + 22.0 # pie, margen de la hoja, separación y título de la pasiva
	var passives := [_passive.text, sp.passive_description]
	for r in range(1, RANKS + 1):
		passives.append(SpecialtyProgression.node(sp.id, r).get("passive", ""))
	var px := _max_px()
	var low := 0.0
	while true:
		low = 0.0
		for t in passives:
			low = maxf(low, _text_h(t, px, _passive.size.x))
		var high := 0.0
		for slot in _slots:
			high = maxf(high, _text_h(slot.text.text, px, first.size.x))
		if high + low + fixed <= room or px <= 12:
			break
		px -= 1
	var h := room - fixed - low
	for slot in _slots:
		slot.text.add_theme_font_size_override("font_size", px)
		slot.text.size.y = h
		slot.foot.position.y = first.position.y + h + 6.0
		_fit_line(slot.title, 18)
	_passive.add_theme_font_size_override("font_size", px)
	var bubble: Control = _slots[0].bubble
	_sheet.position = Vector2(_passive.position.x - 6.0, bubble.position.y + bubble.size.y * 0.62)
	_sheet.size = Vector2(_passive.size.x + 12.0, first.position.y + h + 6.0 + FOOT + 9.0 - _sheet.position.y)
	_misprint.position = _sheet.position + Vector2(4, 4)
	_misprint.size = _sheet.size
	_passive_title.position.y = _sheet.position.y + _sheet.size.y + 9.0
	_passive.position.y = _passive_title.position.y + 22.0
	_passive.size.y = low
	_sheet.queue_redraw()
	_path.queue_redraw()


func _refresh_cromo(b: Button, id: String) -> void:
	var st := node_state(id, 0)
	var on := id == selected_id
	var ink := INK if st != "sealed" or on else Color("b9c0ca")
	b.position.y = -7.0 if on else 0.0
	b.z_index = int(on)
	b.get_node("NameLabel").add_theme_color_override("font_color", ink)
	var s: Label = b.get_node("StatusLabel")
	s.text = {"claimable": "¡Lista!", "sealed": "Por conseguir"}.get(st, "")
	_fit_line(s, 14)
	s.add_theme_color_override("font_color", Color("a5331c") if st == "claimable" else ink)
	b.get_node("Photo").get_child(0).modulate = Color.WHITE if st != "sealed" else Color(0.07, 0.09, 0.12)
	b.queue_redraw()


## Un arma de muestra por cada familia afín.
func _refresh_weapons(sp: SpecialtyData) -> void:
	for c in _weapons.get_children():
		_weapons.remove_child(c)
		c.queue_free()
	var l := _ink(_weapons, "Hint", "Armas afines", 13, Color(CREAM, 0.8))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for family in sp.affine_families:
		for w in GameContent.weapons():
			if w.family == family:
				var icon := UiKit.icon_rect(w.get_icon(), 34)
				icon.custom_minimum_size.x = 58
				icon.mouse_filter = Control.MOUSE_FILTER_STOP
				UiKit.bind_tap_tip(icon, "Arma afín: %s" % w.get_family_name())
				_weapons.add_child(icon)
				break


## Pegatina sobre la burbuja vacía: cómo se consigue la figura o el botón para activarla.
func _refresh_sticker(sp: SpecialtyData, st: String) -> void:
	_sticker.visible = st != "base"
	var ready_now := st == "claimable"
	var text: Label = _sticker.get_node("Text")
	_sticker.get_node("Title").text = "¡OBJETIVO CUMPLIDO!" if ready_now else "CÓMO CONSEGUIRLO"
	text.text = SpecialtyProgression.unlock_text(sp.id)
	_fit_text([text], 19)
	_claim_button.visible = ready_now
	var h := 29.0 + _text_h(text.text, text.get_theme_font_size("font_size"), text.size.x) + 12.0
	_claim_button.position.y = h - 4.0
	_sticker.size = Vector2(_figure.size.x + 8.0, h + (FOOT + 8.0 if ready_now else 0.0))
	_sticker.position = Vector2(-4.0, _figure.size.y - _sticker.size.y - 10.0)


# ================================================================ figura

## La misma figura que en combate, con un arma afín. Sin conseguir, solo su silueta en el hueco.
func _place_troop() -> void:
	if _rig:
		_rig.queue_free()
	var sp := GameContent.find_specialty(selected_id)
	var open := SpecialtyProgression.is_unlocked(sp.id)
	_rig = TroopRig.new()
	_rig.name = "Troop"
	_rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var stand: Control = _figure.get_node("Stand")
	stand.add_child(_rig)
	stand.queue_redraw()
	var h := _troop_h()
	_rig.configure(h, false, false, 0, sp.id)
	_rig.position = Vector2(-4, -h * TroopRig.FEET_Y / TroopRig.SRC_H - (0.0 if open else 26.0))
	for w in GameContent.weapons():
		if sp.is_affine(w):
			_rig.set_weapon(w)
			break
	_rig.modulate = Color.WHITE if open else Color(0.09, 0.11, 0.14)
	_rig.animate(0.0, false, 0.0, false)


## Peana de juguete del color del oficio.
func _draw_stand(at: Control) -> void:
	if not SpecialtyProgression.is_unlocked(selected_id):
		return
	var tone := _tone(GameContent.find_specialty(selected_id).color)
	var wide := _figure.size.x * 0.33
	for layer in [[Vector2(2, 15), 1.12, Color(INK, 0.28)], [Vector2(0, 9), 1.03, INK], [Vector2(0, 8), 1.0, tone.darkened(0.42)],
			[Vector2.ZERO, 1.03, INK], [Vector2.ZERO, 1.0, tone.darkened(0.12)], [Vector2(0, -1), 0.86, tone]]:
		at.draw_set_transform(layer[0], 0.0, Vector2(1.0, 0.22))
		at.draw_circle(Vector2.ZERO, wide * layer[1], layer[2], true, -1.0, true)
	at.draw_set_transform(Vector2.ZERO)
	GroundShadow.paint(at, Vector2(0, -1), Vector2(wide * 0.6, 9), 0.55)


## La burbuja se hunde, la cruza un reflejo y la pieza cae y rebota en su hueco.
func _pose_drop() -> void:
	var u := _drop_t
	var piece: Control = _figure.get_node("Stand") if _drop_rank == 0 else (_slots[_drop_rank - 1].art if _drop_rank > 0 else null)
	if piece == null:
		return
	var bubble: Control = _figure if _drop_rank == 0 else _slots[_drop_rank - 1].bubble
	var front: ColorRect = bubble.get_node("Front") if _drop_rank == 0 else _slots[_drop_rank - 1].front
	var fall := clampf(u / 0.42, 0.0, 1.0)
	var land := clampf((u - 0.42) / 0.4, 0.0, 1.0)
	var lift := (1.0 - fall * fall) * 46.0 + absf(sin(land * PI * 2.0)) * 9.0 * (1.0 - land)
	var rest: float = _stand_y() if _drop_rank == 0 else bubble.size.y * 0.16
	piece.position.y = rest - lift
	piece.scale = Vector2.ONE * (1.0 + 0.35 * (1.0 - fall)) if _drop_rank > 0 else Vector2.ONE
	piece.rotation = 0.35 * (1.0 - fall) if _drop_rank > 0 else 0.0
	bubble.pivot_offset = bubble.size * 0.5
	bubble.scale = Vector2.ONE * (1.0 - (0.09 if _drop_rank > 0 else 0.025) * sin(clampf((u - 0.36) / 0.4, 0.0, 1.0) * PI))
	front.material.set_shader_parameter("sweep", (u - 0.4) / 0.6 if u > 0.4 and u < 1.0 else -1.0)
	if u >= 1.0:
		_drop_rank = -1


# ================================================================ dibujo

## Troquel que une la figura con las cuatro piezas; el tramo conseguido va relleno de tinta.
func _draw_path() -> void:
	var y: float = _slots[0].bubble.position.y + _slots[0].bubble.size.y * 0.36
	var x := _fig_rect().end.x + 10.0
	for slot in _slots:
		var to: float = slot.bubble.position.x - 8.0
		var got: bool = slot.state == "unlocked"
		while x + 9.0 < to:
			_path.draw_line(Vector2(x, y + 1.5), Vector2(x + 8.0, y + 1.5), Color(1, 1, 1, 0.16), 4.0, true)
			_path.draw_line(Vector2(x, y), Vector2(x + 8.0, y), STICKER if got else Color(0.08, 0.1, 0.13), 4.0, true)
			x += 15.0
		x = slot.bubble.get_rect().end.x + 9.0


## Pliegues punteados entre las cuatro fichas.
func _draw_folds() -> void:
	for i in range(1, RANKS):
		var x := 6.0 + (_sheet.size.x - 12.0) * i / RANKS
		_sheet.draw_dashed_line(Vector2(x, 14), Vector2(x, _sheet.size.y - 12), Color(INK, 0.28), 1.5, 5.0, true, true)


## Lo que falta es un hueco termoformado con la forma de la pieza.
func _draw_piece(at: Control, r: int) -> void:
	var area := Rect2(Vector2.ZERO, at.size)
	if _slots.size() < r:
		return
	if _slots[r - 1].state in ["unlocked", "next"]:
		at.draw_texture_rect(_piece_art(selected_id, r, true), Rect2(area.position + Vector2(2, 5), area.size), false, Color(INK, 0.28))
		at.draw_texture_rect(_piece_art(selected_id, r), area, false)
		return
	at.draw_texture_rect(_piece_art(selected_id, r, true), Rect2(area.position + Vector2(0, 2), area.size), false, Color(1, 1, 1, 0.16))
	at.draw_texture_rect(_piece_art(selected_id, r, true), area, false, NAVY.darkened(0.30))


func _draw_cromo(b: Button, i: int) -> void:
	var sp := GameContent.specialties()[i]
	var st := node_state(sp.id, 0)
	var on := sp.id == selected_id
	var tone := _tone(sp.color) if st != "sealed" else GREY
	var paper: Color = {"base": CREAM, "claimable": STICKER}.get(st, NAVY.lightened(0.06))
	if on:
		paper = tone.lightened(0.38)
	elif b.is_hovered():
		paper = paper.lightened(0.12)
	var area := Rect2(Vector2(2, 0), b.size - Vector2(4, 0))
	b.draw_style_box(_flat(paper, 8, 6 if on else 3), area)
	b.draw_style_box(_flat(tone.darkened(0.3 if st == "sealed" else (0.15 if on else 0.0)), 5), Rect2(7, 7, 54, b.size.y - 14))
	if i > 0 and not on and GameContent.specialties()[i - 1].id != selected_id: # puntos de unión del troquel
		for k in 4:
			b.draw_rect(Rect2(-2.5, 12 + k * (b.size.y - 30) / 3.0, 5, 6), paper.darkened(0.12))
	if on:
		b.draw_style_box(_outline(CREAM, 8, 3), area)
	var y := b.size.y * 0.5 + 6.0
	if st == "base":
		for r in RANKS: # una muesca por pieza conseguida
			var pip := Rect2(67 + r * 18, y, 14, 9)
			b.draw_style_box(_flat(_tone(sp.color, true) if r < _rank(sp.id) else Color(INK, 0.2), 3), pip)


## Piezas de juguete: una por oficio y rango (`mold` = su molde sin color, para teñirlo).
static func _piece_art(id: String, r: int, mold := false) -> Texture2D:
	var key := "%s%d%s" % [id, r, mold]
	if not _pieces_cache.has(key):
		var body := _piece_svg(id, r).replace("#" + Art.INK, "#271a20")
		if body == "":
			body = Art._star()
		if mold:
			body = RegEx.create_from_string("#(?!271a20)[0-9a-f]{6}").sub(body, "#ffffff", true).replace("#271a20", "#8c8c8c")
		var img := Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" viewBox="-4 -4 108 108"><g stroke="#%s" stroke-width="4.6" stroke-linecap="round" stroke-linejoin="round" fill="none">%s</g></svg>' % ["8c8c8c" if mold else "271a20", body], 3.0)
		img.fix_alpha_edges()
		img.generate_mipmaps()
		_pieces_cache[key] = ImageTexture.create_from_image(img)
	return _pieces_cache[key]


static func _turret(plate := "94c951") -> String:
	return Art._p("596787", "M22 74L34 54H66L78 74V88H22Z") + Art._line("M31 80H69", Art.PALE, 4) \
		+ Art._p("596787", "M58 27H95V41H58Z") + Art._p("3e4a66", "M88 23H97V45H88Z") \
		+ Art._p(plate, "M18 56Q16 18 46 18Q76 18 74 56Z") + Art._line("M28 42Q30 29 42 27", Art.LIGHT, 5) + Art._dot(52, 42, 6, Art.RED, 3)


static func _piece_svg(id: String, r: int) -> String:
	match "%s%d" % [id, r]:
		"check0":
			return Art._line("M18 54L41 77L84 26", Art.INK, 24) + Art._line("M18 54L41 77L84 26", "fff6da", 12)
		"soldado1": # cargador lleno
			return Art._at(Art._mag(), 38, 47, 0.9, -12) + Art._at(Art._bullet(Art.FLAME), 74, 60, 0.66, 14)
		"soldado2": # casco enemigo abollado
			return Art._at(Art._helmet("b7a58c"), 46, 40, 0.92, -9) + Art._line("M44 14L51 27L41 34L49 45") + Art._at(Art._arrow(Art.RED), 68, 72, 0.54, 90)
		"soldado3": # corneta
			return Art._line("M30 52Q30 82 50 82Q68 82 68 54", Art.INK, 15) + Art._line("M30 52Q30 82 50 82Q68 82 68 54", "d99624", 7) \
				+ Art._p(Art.SUN, "M8 40H54Q76 38 90 16V78Q76 56 54 54H8Z") + Art._line("M16 45H55Q68 44 78 36", Art.LIGHT, 4) + Art._p("ed4751", "M3 36H13V58H3Z")
		"soldado4":
			return Art._shield(Art.LEAF) + Art._at(Art._star(), 50, 48, 0.5)
		"medico1":
			return Art._art("botiquin")
		"medico2": # frasco de antídoto
			return Art._p(Art.PALE, "M37 16H63V36L86 76Q91 93 74 93H26Q9 93 14 76L37 36Z") + Art._fill(Art.LEAF, "M30 54H70L83 78Q86 90 74 90H26Q14 90 17 78Z") \
				+ Art._p("ad5f3b", "M34 5H66V19H34Z") + Art._at(Art._cross(), 50, 72, 0.32) + Art._line("M44 27V38L35 53", Art.WHITE, 5)
		"medico3": # dos curas a la vez
			return Art._at(Art._heart(), 35, 38, 0.66, -12) + Art._at(Art._heart("ff7a9a"), 66, 63, 0.66, 10) + Art._at(Art._cross(), 73, 24, 0.34)
		"medico4": # desfibrilador
			return Art._shield("9ec2d5") + Art._at(Art._heart(), 50, 48, 0.7) + Art._line("M24 48H39L46 34L54 61L60 48H76", Art.WHITE, 5)
		"comunicaciones1": # radar
			return Art._dot(50, 50, 44, Art.STEEL) + Art._dot(50, 50, 33, "17606c") + Art._fill("3bd3df", "M50 50V18A32 32 0 0 1 80 40Z") \
				+ Art._line("M50 20V80M20 50H80", "2c8b97", 3) + Art._dot(36, 38, 5, Art.RED, 2) + Art._dot(62, 66, 5, Art.RED, 2) + Art._dot(33, 63, 5, Art.RED, 2)
		"comunicaciones2": # plano con cuadrícula
			return Art._p(Art.WHITE, "M6 26L34 16L66 28L94 18V80L66 90L34 78L6 88Z") + Art._fill("a9d68a", "M9 58L34 48L66 60L91 52V78L66 87L34 75L9 84Z") \
				+ Art._line("M34 17V77M66 29V89M7 56L34 47L66 59L93 49", "8d8a72", 3) + Art._at(Art._pin(), 58, 38, 0.6)
		"comunicaciones3": # expediente
			return Art._p("d99624", "M8 18H38L46 28H92V88H8Z") + Art._p(Art.WHITE, "M17 24H84V78H17Z") + Art._p(Art.SUN, "M8 40H92V90H8Z") \
				+ Art._at(Art._helmet(), 34, 62, 0.42) + Art._line("M56 56H82M56 66H82M56 76H72", Art.INK, 4) + Art._at(Art._eye(), 72, 24, 0.36)
		"comunicaciones4": # proyectil de artillería en camino
			return Art._line("M10 40Q14 18 34 12M20 50Q24 32 40 26", Art.SEA, 6) + Art._at(Art._bullet(Art.RED), 58, 48, 0.98, 38) + Art._at(Art._blast(), 27, 78, 0.44)
		"vigia1":
			return Art._clock()
		"vigia2": # trípode
			return Art._line("M50 48L22 92M50 48L78 92M50 48V90", Art.INK, 12) + Art._line("M50 48L22 92M50 48L78 92M50 48V90", "ad7a4a", 5) + Art._at(Art._art("mira_telescopica"), 50, 34, 0.86)
		"vigia3": # bola y grillete
			return Art._line("M22 34L36 44M38 42L50 54", Art.INK, 13) + Art._line("M22 34L36 44M38 42L50 54", "a9b7c9", 5) \
				+ '<circle cx="20" cy="26" r="14" stroke="#211929" stroke-width="12"/><circle cx="20" cy="26" r="14" stroke="#a9b7c9" stroke-width="5"/>' \
				+ Art._dot(64, 64, 29, Art.STEEL) + Art._fill("3f4b69", "M84 45A28 28 0 0 1 44 84A31 31 0 0 0 84 45Z") + Art._line("M46 58Q50 47 60 44", Art.PALE, 6)
		"vigia4":
			return Art._at(Art._target(), 45, 52, 0.96) + Art._at(Art._bullet("55b4ff"), 71, 32, 0.66, 44)
		"infiltrado1": # daga
			return Art._at(Art._p(Art.PALE, "M50 0L64 20V60H36V20Z") + Art._fill("8fb3c4", "M50 6L61 21V58H50Z") + Art._p(Art.SUN, "M22 57H78V69H22Z") \
				+ Art._p("554473", "M41 69H59V95H41Z") + Art._line("M43 78H57M43 87H57", Art.VIOLET, 4), 50, 50, 1.0, 38)
		"infiltrado2":
			return Art._speed() + Art._at(Art._boot(), 58, 50, 0.86, -12)
		"infiltrado3": # bote de humo
			return Art._p("c9bdf0", "M8 70Q-2 48 20 44Q18 22 42 24Q56 4 74 22Q98 22 92 46Q104 66 82 72Z") + Art._fill("a392d6", "M14 66Q40 58 60 62Q84 62 92 52Q96 66 82 69L12 68Z") \
				+ Art._p("554473", "M34 50H66V94H34Z") + Art._p(Art.STEEL, "M38 40H62V52H38Z") + Art._line("M35 66H65M35 80H65", Art.VIOLET, 5)
		"infiltrado4": # paracaídas nocturno
			return Art._line("M10 44L47 80M36 46L49 80M64 46L51 80M90 44L53 80", Art.INK, 4) + Art._p("554473", "M6 46Q8 6 50 6Q92 6 94 46Q82 36 72 46Q60 36 50 46Q40 36 28 46Q18 36 6 46Z") \
				+ Art._fill(Art.VIOLET, "M30 38Q30 14 48 9V38Q40 34 30 38ZM12 36Q16 18 32 12Q22 24 22 36Z") + Art._p("282738", "M36 76H64V96H36Z") + Art._line("M41 85H59", "98efff", 5)
		"saboteador1": # alicates cortacables
			return Art._line("M42 50Q14 66 20 94M58 50Q86 66 80 94", Art.INK, 19) + Art._line("M42 50Q14 66 20 94M58 50Q86 66 80 94", Art.FLAME, 10) \
				+ Art._p("a3c4db", "M50 54L30 40Q26 18 44 4L49 30ZM50 54L70 40Q74 18 56 4L51 30Z") + Art._dot(50, 50, 9, Art.STEEL)
		"saboteador2":
			return Art._art("trampas")
		"saboteador3": # mina
			return Art._line("M22 40L14 28M50 32V16M78 40L86 28", Art.INK, 13) + Art._line("M22 40L14 28M50 32V16M78 40L86 28", "a9b7c9", 5) \
				+ Art._p("7c9f51", "M10 66Q10 32 50 32Q90 32 90 66Z") + Art._p("56763a", "M4 64H96V82Q50 94 4 82Z") + Art._line("M24 54Q28 43 42 41", Art.LIGHT, 5) + Art._dot(50, 52, 8, Art.RED)
		"saboteador4": # dinamita con reloj
			return Art._line("M50 14Q52 2 70 6", Art.INK, 5) + Art._p(Art.RED, "M12 16H36V92H12ZM64 16H88V92H64Z") + Art._p("ff6a5c", "M38 12H62V94H38Z") \
				+ Art._p(Art.INK, "M8 34H92V44H8ZM8 74H92V84H8Z") + Art._at(Art._clock(), 50, 58, 0.62) + Art._at(Art._spark(), 76, 9, 0.28)
		"mecanico1": # torreta y su llave
			return Art._at(_turret(), 47, 44, 0.9) + Art._at(Art._art("mecanico"), 72, 74, 0.52)
		"mecanico2": # torreta blindada
			return Art._at(Art._blast(), 30, 34, 0.62) + Art._at(_turret("9ec2d5"), 50, 48, 0.94) + Art._at(Art._shield("6386ac"), 34, 74, 0.46)
		"mecanico3": # mini tanque
			return Art._p(Art.STEEL, "M50 28H97V39H50Z") + Art._p(Art.LEAF, "M26 48Q26 20 48 20Q68 20 68 48Z") + Art._p("6f9a3f", "M8 46H88L96 66H4Z") + Art._line("M16 52H50", Art.LIGHT, 4) \
				+ Art._p("3e4a66", "M14 62H86Q98 62 98 75Q98 88 86 88H14Q2 88 2 75Q2 62 14 62Z") + Art._dot(18, 75, 7, Art.PALE, 3) + Art._dot(39, 75, 7, Art.PALE, 3) + Art._dot(61, 75, 7, Art.PALE, 3) + Art._dot(82, 75, 7, Art.PALE, 3)
		"mecanico4": # mando a distancia
			return Art._line("M72 42V8", Art.INK, 7) + Art._dot(72, 9, 7, Art.RED) + Art._p(Art.SUN, "M12 40H88Q96 40 96 50L90 86Q88 92 80 92H20Q12 92 10 86L4 50Q4 40 12 40Z") \
				+ Art._dot(30, 64, 13, Art.STEEL) + Art._dot(30, 60, 7, Art.RED, 3) + Art._dot(70, 64, 13, Art.STEEL) + Art._dot(70, 60, 7, Art.SEA, 3) + Art._line("M46 80H54", Art.INK, 5) + Art._line("M14 47H50", Art.LIGHT, 4)
	return ""


# ================================================================ utilidades

func _box(parent: Node, id: String, area: Rect2) -> Control:
	var c := Control.new()
	c.name = id
	c.position = area.position
	c.size = area.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _shaded(parent: Node, code: String, area: Rect2, params: Dictionary) -> ColorRect:
	if not _shaders.has(code):
		_shaders[code] = Shader.new()
		_shaders[code].code = code
	var rect := ColorRect.new()
	rect.position = area.position
	rect.size = area.size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = _shaders[code]
	for k in params:
		m.set_shader_parameter(k, params[k])
	rect.material = m
	parent.add_child(rect)
	return rect


func _rim(front: ColorRect, color: Color) -> void:
	front.material.set_shader_parameter("rim", color)


func _icon(parent: Node, tex: Texture2D, area: Rect2) -> void:
	var t := UiKit.icon_rect(tex, area.size.x)
	t.position = area.position
	t.size = area.size
	parent.add_child(t)


## Etiqueta con la fuente de UiKit, sin contorno: tinta sobre cartón.
@warning_ignore("shadowed_variable_base_class")
func _ink(parent: Node, id: String, text: String, size: int, color: Color, area := Rect2(), wrap := false) -> Label:
	var l := UiKit.label(text, size, color)
	l.name = id
	l.remove_theme_color_override("font_shadow_color")
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_constant_override("line_spacing", 0)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.clip_text = area.has_area() # manda el hueco: sin esto el texto anterior lo dejaría agrandado
	l.position = area.position
	l.size = area.size
	parent.add_child(l)
	return l


## La cifra y su unidad («1,5 s», «220 px») nunca se separan al cambiar de línea.
static func _tidy(text: String) -> String:
	if not _shaders.has("units"):
		_shaders["units"] = RegEx.create_from_string("(\\d) (%|(?:s|px|PV)\\b)")
	return _shaders["units"].sub(text, "$1\u00a0$2", true)


func _text_h(text: String, px: int, width: float) -> float:
	var h := UiKit.face().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, px).y if text else 0.0
	return ceilf(h * 1.02) # Label redondea hacia arriba el alto de cada línea


## El mayor cuerpo con el que caben todos los textos en su caja.
func _fit_text(labels: Array, px: int) -> void:
	while px > 11 and labels.any(func(l): return _text_h(l.text, px, l.size.x) > l.size.y):
		px -= 1
	for l in labels:
		l.add_theme_font_size_override("font_size", px)


func _fit_line(l: Label, px: int) -> void:
	while px > 11 and UiKit.face().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > l.size.x:
		px -= 1
	l.add_theme_font_size_override("font_size", px)


static func _flat(color: Color, radius: int, shadow := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.03, 0.035, 0.05, 0.45)
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(0, shadow * 0.7)
	return sb


static func _outline(color: Color, radius: int, width: int) -> StyleBoxFlat:
	var sb := _flat(color, radius)
	sb.draw_center = false
	sb.border_color = color
	sb.set_border_width_all(width)
	return sb


func _button(parent: Node, id: String, area: Rect2, color: Color, radius: int) -> Button:
	var b := Button.new()
	b.name = id
	b.position = area.position
	b.size = area.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UiKit.face())
	var ink := INK if color.get_luminance() > 0.55 else CREAM
	for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(cn, ink)
	_paint(b, color, radius, true)
	parent.add_child(b)
	return b


## Lengüeta de cartón: con relieve si se puede pulsar, plana si no.
func _paint(b: Button, color: Color, radius: int, raised: bool) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := _flat(color.lightened(0.18) if st == "hover" else color, radius)
		sb.border_color = color.darkened(0.32)
		if raised and st in ["normal", "hover"]:
			sb.border_width_bottom = 4
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
