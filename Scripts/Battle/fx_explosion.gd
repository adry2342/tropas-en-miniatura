class_name FxExplosion
extends Node2D
## Explosión de juguete: fogonazo, bola de fuego que se enfría hasta ser humo, onda y polvo a ras de suelo,
## cascotes y una mancha quemada. Las volutas encogen en lugar de volverse transparentes, así no se ven
## unas a través de otras. Es decorativa: el daño lo reparte quien la crea.

const LIFE := 0.95
const SCORCH := 2.6
const HEAT := [[0.0, "fffbe0"], [0.10, "ffe15a"], [0.24, "ff9a2e"], [0.40, "e8502f"], [0.55, "7d4a4c"], [0.72, "6f6875"], [1.0, "a39cab"]]

var radius := 48.0
var age := 0.0
var _lobes: Array = []   # dirección, distancia, radio, retraso y momento en que se apaga
var _dust: Array = []    # dirección, radio
var _bits: Array = []    # velocidad, giro, tamaño
var _fire := Node2D.new()
var _front := Node2D.new()
static var _ramp: Gradient


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# La mancha y el polvo van en el suelo; el fuego, tras las tropas en pie; fogonazo y cascotes, delante.
	z_index = FxArt.GROUND_Z
	_fire.z_index = -1 - z_index
	_front.z_index = 3 - z_index
	_fire.draw.connect(_draw_fire)
	_front.draw.connect(_draw_front)
	add_child(_fire)
	add_child(_front)
	if _ramp == null:
		_ramp = Gradient.new()
		_ramp.offsets = PackedFloat32Array(HEAT.map(func(h): return h[0]))
		_ramp.colors = PackedColorArray(HEAT.map(func(h): return Color(h[1])))


func _ready() -> void:
	# Azar propio: no altera el del combate.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	var turn := rng.randf() * TAU
	for i in 7:
		_lobes.append([Vector2.from_angle(turn + TAU * i / 7.0 + rng.randf_range(-0.2, 0.2)), rng.randf_range(0.46, 0.62), rng.randf_range(0.30, 0.42), rng.randf_range(0.0, 0.10), rng.randf_range(0.72, 0.86)])
	for i in 3:
		_lobes.append([Vector2.from_angle(-PI * 0.5 + (i - 1) * 0.75), rng.randf_range(0.18, 0.34), rng.randf_range(0.42, 0.5), 0.10 + 0.04 * i, 1.0])
	for i in 8:
		_dust.append([Vector2.from_angle(TAU * (i + rng.randf_range(-0.25, 0.25)) / 8.0), rng.randf_range(0.10, 0.17)])
	for i in 9:
		_bits.append([Vector2.from_angle(-PI * rng.randf_range(0.08, 0.92)) * rng.randf_range(2.2, 4.2), rng.randf_range(-14.0, 14.0), rng.randf_range(0.11, 0.2), i % 3 == 0])


func _process(delta: float) -> void:
	age += delta
	if age < LIFE:
		queue_redraw()
		_fire.queue_redraw()
		_front.queue_redraw()
	elif _fire.visible:
		_fire.hide()
		_front.hide()
		queue_redraw() # solo queda la mancha
	else:
		self_modulate.a = 1.0 - smoothstep(SCORCH - 0.9, SCORCH, age)
		if age >= SCORCH:
			queue_free()


func _ground() -> Vector2:
	return Vector2(0, radius * 0.42)


## Suelo: mancha, onda y polvo.
func _draw() -> void:
	FxArt.stamp(self, "quemado", _ground(), radius * 2.1 * minf(1.0, 0.4 + age * 6.0))
	if age >= LIFE:
		return
	var u := clampf(age / 0.34, 0.0, 1.0)
	if u < 1.0:
		var out := 1.0 - pow(1.0 - u, 3.0)
		draw_set_transform(_ground(), 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, radius * (0.4 + 1.05 * out), 0.0, TAU, 48, Color(1.0, 0.95, 0.78, 0.85 * (1.0 - u)), 1.0 + 7.0 * (1.0 - u), true)
		draw_set_transform(Vector2.ZERO)
	var list := []
	var spread := 1.0 - pow(1.0 - clampf(age / 0.5, 0.0, 1.0), 3.0)
	var size := smoothstep(0.02, 0.12, age) * (1.0 - smoothstep(0.32, 0.72, age))
	for d in _dust:
		list.append([_ground() + d[0] * Vector2(1.0, 0.42) * radius * (0.35 + 0.95 * spread) - Vector2(0, 5.0 * spread), radius * d[1] * size, Color("e3c998")])
	FxArt.puffs(self, list, 1.5)


func _draw_fire() -> void:
	var burst := 1.0 - pow(1.0 - clampf(age / 0.17, 0.0, 1.0), 3.0)
	var rise := radius * 0.62 * pow(age / LIFE, 1.4)
	var body := []
	var core := []
	for l in _lobes:
		var t: float = clampf((age - l[3] * 0.35) / (LIFE - l[3]), 0.0, 1.0)
		var size: float = radius * l[2] * burst * (1.0 + 0.16 * sin(age * 9.0 + l[2] * 40.0)) * (1.0 - smoothstep(0.5, l[4], t))
		var at: Vector2 = l[0] * radius * l[1] * burst * (1.0 + 0.12 * t - 0.5 * smoothstep(0.5, 0.95, t)) - Vector2(0, rise * (0.7 + l[2]))
		body.append([at, size, _ramp.sample(clampf(t * 1.05 + 0.10 + l[3] * 0.9, 0.0, 1.0))])
		core.append([at * 0.72, size * 0.74 - radius * 0.42 * smoothstep(0.10, 0.36, t), _ramp.sample(clampf(t * 0.8, 0.0, 1.0))])
	FxArt.puffs(_fire, body, 2.0)
	for c in core:
		if c[1] > 0.6:
			FxArt.stamp(_fire, "disco", c[0], c[1] * 2.0, c[2])


func _draw_front() -> void:
	if age < 0.13:
		var k := age / 0.13
		FxArt.stamp(_front, "brillo", Vector2.ZERO, radius * (2.2 + 1.6 * k), Color(1.0, 0.93, 0.62, 0.95 * (1.0 - k)))
	for b in _bits:
		var t := age * 1.15
		var at: Vector2 = b[0] * radius * 0.10 + b[0] * radius * 0.36 * (1.0 - exp(-4.0 * t)) + Vector2(0, radius * 3.3 * t * t)
		var size: float = radius * b[2] * (1.0 - smoothstep(0.42, 0.72, age))
		if at.y > _ground().y + radius * 0.2 or size < 0.6:
			continue
		if b[3]:
			_front.draw_set_transform(at, b[1] * age)
			FxArt.stamp(_front, "cascote", Vector2.ZERO, size * 1.7)
			_front.draw_set_transform(Vector2.ZERO)
		else: # brasa con cola
			var tail: Vector2 = at - (b[0] * 0.42 * exp(-4.0 * t) * 4.0 + Vector2(0, 6.6 * t)) * radius * 0.05
			var hot := Color("ffd65a") if age < 0.3 else Color("ff7a37")
			_front.draw_line(tail, at, Color(hot, 0.75), size * 0.35, true)
			FxArt.stamp(_front, "disco", at, size * 0.8 + 2.4, FxArt.INK)
			FxArt.stamp(_front, "disco", at, size * 0.8, hot)
