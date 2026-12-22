class_name SandbagWall
extends Node2D
## Barricada de la habilidad Trinchera. Va delante del soldado y del lado al que mira. Cada nivel coloca
## una hilera; al avanzar o recibir una onda expansiva se desmonta en el sitio donde estaba. Solo dibuja: la protección se calcula en
## SkillEffects con `sandbags`.

const ROWS := [ # por nivel: [x hacia delante, y desde los pies, giro, saco]
	[[17.0, 4.5, 0.02, "saco"], [38.0, 5.5, -0.03, "saco_verde"], [59.0, 4.5, 0.03, "saco"]],
	[[27.0, -8.5, -0.04, "saco"], [48.5, -8.0, 0.04, "saco"]],
	[[37.5, -21.5, 0.02, "saco_verde"]],
]
const SACK := 23.5
const DROP := 0.24    # caída de un saco
const STAGGER := 0.08
const FALL := 0.3     # al desmontarse

var troop: Node2D
var _bags: Array[Dictionary] = []
var _level := 0
var _anchor := Vector2.ZERO
var _side := 1.0
var _turned := 0.0
var _bump := 0.0
var _last_health := 0.0


func _init(owner_troop: Node2D) -> void:
	troop = owner_troop
	name = "Sandbags"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	if troop.is_dead and _bags.is_empty():
		set_process(false)
		return
	var want: int = troop.effects.sk.sandbags if troop.effects and not troop.is_dead and not troop.celebrating and troop._blast_time <= 0.0 else 0
	var side := _facing()
	_turned = _turned + delta if side != _side else 0.0
	if want > 0 and _level > 0 and (_turned > 0.25 or troop.global_position.distance_to(_anchor) > 8.0):
		_dismantle() # ha cambiado de lado o lo han desplazado: la vuelve a montar
	if want == 0 and _level > 0:
		_dismantle()
	if want > _level:
		if _level == 0:
			_anchor = troop.global_position
			_side = side
		for row in range(_level, mini(want, ROWS.size())):
			for i in ROWS[row].size():
				_bags.append({"at": ROWS[row][i], "t": -STAGGER * (i + 2 * (row - _level)), "out": -1.0, "origin": _anchor, "side": _side})
		_level = want
	if troop.health < _last_health - 0.5 and _level > 0:
		_bump = 1.0
	_last_health = troop.health
	if _bags.is_empty():
		return
	var moving := _bump > 0.0 or troop.global_position != _anchor
	_bump = maxf(0.0, _bump - delta * 6.0)
	for b in _bags:
		if b.out >= 0.0:
			b.out += delta
			moving = true
		elif b.t < DROP + 0.25:
			b.t += delta
			moving = true
	_bags = _bags.filter(func(b): return b.out < FALL)
	if moving or _bags.is_empty():
		queue_redraw()


func _facing() -> float:
	return -1.0 if troop.rig and troop.rig.scale.x < 0.0 else 1.0


func _dismantle() -> void:
	for b in _bags:
		if b.out < 0.0:
			b.out = 0.0
	_level = 0


func _draw() -> void:
	var k: float = troop._sprite_height / 80.0
	var dust := []
	var sacks := []
	for b in _bags:
		if b.t < 0.0:
			continue
		var foot: Vector2 = to_local(b.origin) + Vector2(0, troop._sprite_height * 0.42)
		var at := foot + Vector2(b.at[0] * b.side, b.at[1]) * k
		var fall := clampf(b.t / DROP, 0.0, 1.0)
		var settle := clampf((b.t - DROP) / 0.2, 0.0, 1.0)
		var squash := 1.0 - 0.28 * sin(PI * settle) * float(fall >= 1.0)
		var size := SACK * k * smoothstep(0.0, 0.35, fall)
		var angle: float = b.at[2] + 0.5 * b.side * (1.0 - fall)
		at.y -= 20.0 * k * (1.0 - fall * fall)
		at.x += sin(_bump * 18.0) * 1.1 * _bump * k
		if b.out >= 0.0: # cae hacia fuera y se deshace
			var u: float = b.out / FALL
			at += Vector2(b.side * (6.0 + b.at[0] * 0.12) * u, (7.0 - b.at[1]) * u * u) * k
			angle += b.side * 0.7 * u
			size *= 1.0 - u * u
			if b.at[1] > 0.0:
				dust.append([foot + Vector2((b.at[0] + 9.0 * u) * b.side, 11.0 - 5.0 * u) * k, 3.0 * k * sin(PI * u), Color("e3c998")])
		sacks.append([at, angle, Vector2(2.0 - squash, squash), b.at[3], size])
		if fall >= 1.0 and settle < 1.0 and b.out < 0.0:
			for s in [-1.0, 1.0]:
				dust.append([at + Vector2(s * (10.0 + 7.0 * settle), 5.0 - 3.0 * settle) * k, 3.4 * k * (1.0 - settle), Color("e3c998")])
	FxArt.puffs(self, dust, 1.2) # el polvo asoma por detrás de los sacos
	for s in sacks:
		draw_set_transform(s[0], s[1], s[2])
		FxArt.stamp(self, s[3], Vector2.ZERO, s[4])
	draw_set_transform(Vector2.ZERO)
