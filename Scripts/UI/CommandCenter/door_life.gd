extends CCLife
## Parte viva de hangar_door.png. Las medidas son las de _dev/art/base/puerta.py.

const LEFT := preload("res://Assets/CommandCenter/hangar_door_left.png")
const RIGHT := preload("res://Assets/CommandCenter/hangar_door_right.png")
const BEACON := preload("res://Assets/CommandCenter/hangar_door_beacon.png")
const RING_LOCKED := preload("res://Assets/CommandCenter/hangar_door_ring_locked.png")
const RING_OPEN := preload("res://Assets/CommandCenter/hangar_door_ring_open.png")
const PADLOCK_LOCKED := preload("res://Assets/CommandCenter/hangar_door_padlock_locked.png")
const PADLOCK_OPEN := preload("res://Assets/CommandCenter/hangar_door_padlock_open.png")
const SIGN_LOCKED := preload("res://Assets/CommandCenter/hangar_door_sign_locked.png")
const SIGN_OPEN := preload("res://Assets/CommandCenter/hangar_door_sign_open.png")

const SEAM := 186.0
const LEAF := Vector2(92, 270)
const LEAF_TOP := 146.0
const LOCK := Vector2(186, 276)
const PIN := Vector2(186, 256)
const DOME := Vector2(186, 57)
const RED := Color("cf6250")
const GREEN := Color("88c46b")
const BEAM := Color("e75343")
const WARM := Color("ffe9a0")

var unlocked := false
var _previous_deny := 0.0
var _spin := 0.0
var _remaining := 0.0
var _rise := 0.0
var _fade := 0.0
var _power := 0.0


## Enciende la baliza: al confirmar la entrada (command_center.gd) y, desde aquí, al negarse el acceso.
## Prolonga el aviso sin reiniciar el giro ni perder intensidad.
func alarm(seconds := 2.5) -> void:
	if seconds <= _remaining:
		return
	_remaining = seconds
	_rise = minf(0.14, seconds * 0.35)
	_fade = minf(0.38, seconds * 0.45)


func _process(delta: float) -> void:
	if deny > _previous_deny:
		alarm()
	super(delta)
	_previous_deny = deny
	if _remaining > 0.0:
		_remaining = maxf(0.0, _remaining - delta)
		_power = minf(_power + delta / _rise, minf(_remaining / _fade, 1.0))
		_spin = fposmod(_spin + delta * 5.0, TAU)


func _live() -> void:
	var color := GREEN if unlocked else RED
	var gap := 9.0 * hover + 3.0 * kick if unlocked else 0.0
	_leaves(gap)
	_lock(gap, color)
	_sign()
	_keypad(color)
	_beacon()


## Cada hoja se mete detrás de su lado del marco: se dibuja solo lo que queda dentro del hueco.
func _leaves(gap: float) -> void:
	var s := TEXTURE_SCALE
	var shown := Vector2(LEAF.x - gap, LEAF.y)
	if gap <= 0.0:
		# Cerrada del todo: que la luz de dentro no asome por la junta al cambiar de tamaño
		draw_rect(Rect2(SEAM - 20, LEAF_TOP, 40, LEAF.y), INK)
	draw_texture_rect_region(LEFT, Rect2(Vector2(SEAM - LEAF.x, LEAF_TOP), shown), Rect2(Vector2(gap, 0) * s, shown * s))
	draw_texture_rect_region(RIGHT, Rect2(Vector2(SEAM + gap, LEAF_TOP), shown), Rect2(Vector2.ZERO, shown * s))
	if gap <= 0.0:
		return
	var a := clampf(gap / 9.0, 0.0, 1.0)
	# Luz que se escapa por la rendija y cae por la rampa
	for dir: float in [-1.0, 1.0]:
		var x0 := SEAM + dir * gap
		var x1 := x0 + dir * 20.0
		draw_polygon(PackedVector2Array([Vector2(x0, LEAF_TOP), Vector2(x1, LEAF_TOP), Vector2(x1, LEAF_TOP + LEAF.y), Vector2(x0, LEAF_TOP + LEAF.y)]),
				PackedColorArray([Color(WARM, 0.5 * a), Color(WARM, 0), Color(WARM, 0), Color(WARM, 0.5 * a)]))
	var foot := PackedVector2Array([Vector2(SEAM - gap, 420), Vector2(SEAM + gap, 420), Vector2(SEAM + gap + 34, 446), Vector2(SEAM - gap - 14, 446)])
	draw_polygon(foot, PackedColorArray([Color(WARM, 0.75 * a), Color(WARM, 0.75 * a), Color(WARM, 0.12 * a), Color(WARM, 0.12 * a)]))


## El cierre va atornillado a la hoja izquierda y el candado cuelga de su clavija.
func _lock(gap: float, color: Color) -> void:
	var shake := Vector2(sin(t * 52.0) * 3.0 * deny, 0)
	var at := LOCK + Vector2(-gap, 0) + shake
	var glow := 0.10 + 0.08 * wave(2.0) + 0.14 * hover + 0.35 * deny * wave(26.0)
	draw_circle(at, 47.0, Color(color, glow), true, -1.0, true)
	layer(RING_OPEN if unlocked else RING_LOCKED, at, Vector2(44, 44), 0.0, Vector2.ONE)
	draw_arc(at, 24.5, 0.0, TAU, 48, Color(1, 1, 1, 0.12 + 0.22 * hover * wave(5.0) + 0.5 * deny * wave(26.0)), 3.0, true)
	var swing := 0.0
	if not unlocked:
		# Con el ratón encima, dos tirones y una pausa
		var tug := pow(wave(2.6), 3.0)
		swing = sin(t * 15.0) * 0.13 * hover * tug + sin(t * 40.0) * 0.34 * deny
	else:
		swing = sin(t * 2.4) * 0.05 * hover
	layer(PADLOCK_OPEN if unlocked else PADLOCK_LOCKED, PIN + at - LOCK, Vector2(20, 8), swing, Vector2.ONE)


func _sign() -> void:
	var power := lerpf(0.86 + 0.08 * wave(1.7), 1.0, hover)
	if deny > 0.0 and not unlocked:
		var on := smoothstep(0.35, 0.65, wave(24.0))
		power = lerpf(power, lerpf(0.15, 1.0, on), minf(deny * 3.0, 1.0))
		draw_rect(Rect2(76, 104, 220, 26), Color(RED, 0.45 * on * deny))
	layer(SIGN_OPEN if unlocked else SIGN_LOCKED, Vector2(74, 102), Vector2.ZERO, 0.0, Vector2.ONE, Color(1, 1, 1, power))


## Pantallita con renglones, teclas que se encienden y piloto.
func _keypad(color: Color) -> void:
	draw_rect(Rect2(340, 195, 22, 12), Color(color, 0.30 + 0.25 * hover + 0.45 * deny * wave(26.0)))
	var step := floori(fposmod(t * 1.6, 5.0))
	for i in 4:
		if i < step:
			draw_circle(Vector2(344 + i * 4.7, 201), 1.5, color.lightened(0.35), true, -1.0, true)
	if hover > 0.0:
		var n := posmod(floori(t * 6.0) * 4, 9)
		draw_rect(Rect2(338.5 + (n % 3) * 9, 216 + floori(n / 3.0) * 10, 7, 7), Color(color, 0.85 * hover))
	led(Vector2(351, 253), 4.0, color, maxf(lerpf(0.35 + 0.65 * smoothstep(0.35, 0.6, wave(3.2)), 1.0, hover), deny))


## El foco da vueltas dentro de la campana: el haz barre a los lados y destella al mirar de frente.
func _beacon() -> void:
	if _power <= 0.0:
		return
	var power := smoothstep(0.0, 1.0, _power)
	var side := cos(_spin)
	var front := maxf(0.0, sin(_spin))
	var reach := 114.0 * absf(side)
	var dir := signf(side)
	if reach > 4.0:
		var a := 0.52 * power * smoothstep(0.05, 0.6, absf(side))
		var x0 := DOME.x + dir * 13.5
		for k: float in [1.0, 0.5]:
			var wide := (9.0 + reach * 0.2) * k
			draw_polygon(PackedVector2Array([Vector2(x0, DOME.y - 8 * k), Vector2(x0 + dir * reach, DOME.y - 1 - wide), Vector2(x0 + dir * reach, DOME.y - 1 + wide), Vector2(x0, DOME.y + 8 * k)]),
					PackedColorArray([Color(BEAM, a), Color(BEAM, 0), Color(BEAM, 0), Color(BEAM, a)]))
	var glow := 0.32 * power * (0.35 + 0.65 * front)
	for i in 12:
		draw_circle(DOME, 13.0 + 2.5 * i, Color(BEAM, glow * (0.22 - 0.016 * i)), true, -1.0, true)
	layer(BEACON, Vector2(170, 36), Vector2.ZERO, 0.0, Vector2.ONE, Color(1, 1, 1, power * (0.55 + 0.45 * front)))
	# Destello del foco, visible también por detrás de la campana
	draw_circle(DOME + Vector2(side * 6.5, 2), 3.4, Color(1, 0.88, 0.78, power * (0.35 + 0.65 * front)), true, -1.0, true)
