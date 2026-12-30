extends Node
## El controlador del mapa decide cuándo se pisa una casilla. Este componente lleva el
## tiempo de las exposiciones solo durante el combate, sin temporizadores ni guardado.
const DURATIONS := {"pradera": 2.0, "nieve": 0.25, "desierto": 2.0, "volcan": 3.0,
	"bajamar": 3.0, "laboratorio": 4.0, "vacio": 1.0, "neon": 0.25}
const COLORS := {"pradera": "bcf269", "nieve": "b9f4ff", "desierto": "ffda72",
	"volcan": "ff9442", "bajamar": "75e4ff", "laboratorio": "b9ff60",
	"vacio": "d6adff", "neon": "fff178"}
const LABELS := {"pradera": "¡Zarzas!", "nieve": "¡Resbalón!", "desierto": "¡Atrapado!",
	"volcan": "¡Fuego!", "bajamar": "Arma mojada", "vacio": "¡Gravedad!", "neon": "¡Descarga!"}


class Exposure extends Node2D:
	var biome: String
	var age := 0.0
	var center: Vector2
	var slide: Vector2
	var speed := 1.0
	var cadence := 1.0
	var pulse := 0

	## Se aplica antes del límite de campo y de la colisión, nunca teletransporta.
	func motion(at: Vector2, desired: Vector2) -> Vector2:
		if biome == "nieve" and not slide.is_zero_approx():
			return slide * (1.0 - smoothstep(0.0, 0.25, age))
		if biome == "vacio":
			return ((center - at) * 6.0).limit_length(185.0)
		return desired

	func _draw() -> void:
		var color := Color(COLORS[biome])
		var ink := Color("292035")
		if biome == "volcan":
			for i in 4:
				var p := Vector2(-14 + 9 * i, -3.0 + sin(age * 19.0 + i))
				var h := 13.0 + 5.0 * sin(age * 16.0 + i * 4.0)
				var tip := Vector2(3.0 * cos(age * 13.0 + i), -h)
				for k in [1.0, 0.75, 0.43]:
					var c := ink if k == 1.0 else (Color("ff682e") if k > 0.5 else Color("fff182"))
					draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 0) * k,
						p + Vector2(-4, -7) * k, p + tip * k, p + Vector2(6, 0) * k]), c)
					draw_circle(p, 6.0 * k, c, true, -1.0, true)
			return
		for i in 4:
			var phase := fposmod(age * 1.6 + i * 0.25, 1.0)
			var side := -1.0 if i % 2 == 0 else 1.0
			var pos := Vector2(side * (14.0 + phase * 7.0), -phase * 19.0)
			var r := 3.3 * sin(phase * PI)
			if biome == "vacio":
				pos = Vector2(22 * cos(phase * TAU), 6 * sin(phase * TAU))
			if biome == "neon":
				var path := PackedVector2Array([pos, pos + Vector2(4, -8), pos + Vector2(-2, -7), pos + Vector2(2, -14)])
				draw_polyline(path, ink, 4.0, true)
				draw_polyline(path, color, 2.0, true)
			else:
				draw_circle(pos, r * 1.4, ink, true, -1.0, true)
				draw_circle(pos, r, color, true, -1.0, true)


var _active: Array[Exposure] = []


func apply(unit: Node, biome: String, center: Vector2) -> void:
	if not DURATIONS.has(biome) or not is_instance_valid(unit) or unit.is_dead or unit.celebrating:
		return
	if unit.statuses.has("terrain") or unit.has_meta("summon") or unit.has_meta("decoy_hits"):
		return
	var fx := Exposure.new()
	fx.biome = biome
	fx.center = center
	unit.statuses.terrain = fx
	unit.add_child(fx)
	_active.append(fx)
	_place(fx, unit)
	if LABELS.has(biome):
		unit.show_text(LABELS[biome], Color(COLORS[biome]), 12, -6.0)
	match biome:
		"pradera":
			fx.speed = 0.6
			_hit(unit, 0.03)
		"nieve":
			var direction: Vector2 = unit.velocity.normalized()
			if direction.is_zero_approx():
				direction = Vector2.RIGHT if unit.team == 0 else Vector2.LEFT
			fx.slide = Vector2.ZERO if unit.card.is_boss else direction * 90.0
			if not unit.card.is_boss:
				unit.stun_left = maxf(unit.stun_left, 0.25)
		"desierto":
			fx.speed = 0.4
		"bajamar":
			fx.cadence = 0.65
		"laboratorio":
			unit.show_text("¡Residuos!", Color(COLORS[biome]), 12, -6.0)
		"neon":
			if not unit.card.is_boss:
				unit.stun_left = maxf(unit.stun_left, 0.25)
			_hit(unit, 0.01)


func _hit(unit: Node, fraction: float, pulses := 1, toxic := false) -> void:
	var amount: float = unit.get_max_health() * fraction
	if unit.card.is_boss:
		amount = minf(amount, 12.0)
	amount /= pulses
	if toxic:
		unit.poison_damage_taken += amount
	unit.terrain_damage(amount)


func _place(fx: Exposure, unit: Node) -> void:
	fx.scale = Vector2.ONE * unit._sprite_height / 80.0
	fx.position.y = unit._sprite_height * 0.42 - unit._air_height
	fx.queue_redraw()


func tick(delta: float) -> void:
	for i in range(_active.size() - 1, -1, -1):
		var fx := _active[i]
		if not is_instance_valid(fx):
			_active.remove_at(i)
			continue
		var unit = fx.get_parent()
		if not unit or unit.is_dead or unit.celebrating:
			_remove(i)
			continue
		fx.age += delta
		if fx.biome == "volcan":
			while fx.pulse < 3 and fx.age + 0.00001 >= fx.pulse + 1 and not unit.is_dead:
				fx.pulse += 1
				_hit(unit, 0.03, 3)
		elif fx.biome == "laboratorio":
			while fx.pulse < 8 and fx.age + 0.00001 >= (fx.pulse + 1) * 0.5 and not unit.is_dead:
				fx.pulse += 1
				_hit(unit, 0.08, 8, true)
		if unit.is_dead or fx.age + 0.00001 >= DURATIONS[fx.biome]:
			_remove(i)
		else:
			_place(fx, unit)


func _remove(i: int) -> void:
	var fx := _active[i]
	_active.remove_at(i)
	if is_instance_valid(fx):
		var unit = fx.get_parent()
		if unit:
			unit.statuses.erase("terrain")
		fx.hide()
		fx.queue_free()


func clear() -> void:
	while not _active.is_empty():
		_remove(_active.size() - 1)
