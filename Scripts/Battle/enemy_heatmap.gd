class_name EnemyHeatmap
extends Node2D
## Radar de planificación del Radioperador.
## - El campo de calor lo calcula un shader en la GPU (hijo `_field`, un Sprite2D 1x1 escalado al área):
##   al redimensionar solo se actualizan uniforms, nunca se generan imágenes.
## - Este nodo (sin shader) dibuja en _draw los ecos del barrido y las pistas según el nivel.
const SHADER = preload("res://Assets/Shaders/radar_heatmap.gdshader")
const PERIOD: float = 2.6
var _points: Array[Vector2] = []
var _enemies: Array = []
var _area: Rect2
## Zona que recorre el barrido (la enemiga, algo ampliada), en coordenadas globales.
var _scan: Rect2
var _level: int = -1
var _phase: float = 0.0
var _ages: Array[float] = []
var _offsets: Array[Vector2] = []
var _elite: bool = false
var _pulse: Tween
var _material: ShaderMaterial
var _field: Sprite2D

func _ready() -> void:
	z_index = -1
	var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	_field = Sprite2D.new()
	_field.name = "Field"
	_field.centered = false
	_field.show_behind_parent = true
	_field.texture = ImageTexture.create_from_image(image)
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_field.material = _material
	add_child(_field)
	set_process(false)
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		bus.battle_fight_started.connect(dissolve)

func build(points: Array[Vector2], area: Rect2, enemies: Array = [], elite: bool = false) -> void:
	_points = points.slice(0, 16)
	_enemies = enemies.slice(0, 16)
	_elite = elite
	_scan = area.grow(50.0)
	_area = area.grow(400.0)
	global_position = _area.position
	_field.scale = _area.size
	_ages.clear()
	_offsets.clear()
	var packed := PackedVector2Array()
	var mean := Vector2.ZERO
	for p in _points:
		packed.append(p - _area.position)
		mean += p - _area.position
		_ages.append(2.0)
		_offsets.append(Vector2.ZERO)
	var n := _points.size()
	if n > 0:
		mean /= float(n)
	var xx := 9025.0
	var yy := 9025.0
	var xy := 0.0
	for p in packed:
		var d := p - mean
		xx += d.x * d.x / float(n)
		yy += d.y * d.y / float(n)
		xy += d.x * d.y / float(n)
	var det := xx * yy - xy * xy
	while packed.size() < 16:
		packed.append(Vector2.ZERO)
	_material.set_shader_parameter("points", packed)
	_material.set_shader_parameter("point_count", n)
	_material.set_shader_parameter("area_size", _area.size)
	var rel := Rect2((_scan.position - _area.position) / _area.size, _scan.size / _area.size)
	_material.set_shader_parameter("scan_rect", Vector4(rel.position.x, rel.end.x, rel.position.y, rel.end.y))
	_material.set_shader_parameter("group_mean", mean)
	_material.set_shader_parameter("inv_cov", Vector3(yy / det, -xy / det, xx / det))
	if not _pulse:
		_pulse = create_tween().set_loops()
		_pulse.tween_property(self, "modulate:a", 0.78, 1.2).set_trans(Tween.TRANS_SINE)
		_pulse.tween_property(self, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)

func set_radio_level(level: int) -> void:
	if _level == level:
		return
	var was_off := _level <= 0
	_level = level
	visible = level > 0
	set_process(visible)
	if was_off and visible and is_inside_tree():
		Audio.sfx(&"radar_ping")
	## Nv. 5-6: nube vaga; Nv. 7-8: manchas por enemigo; Nv. 9-10: manchas ajustadas.
	var tier: int = 0 if level < 7 else (1 if level < 9 else 2)
	_material.set_shader_parameter("sigma", [100.0, 75.0, 55.0][tier])
	_material.set_shader_parameter("fusion", [0.6, 0.35, 0.15][tier])
	_material.set_shader_parameter("gain", [0.8, 0.9, 1.0][tier])
	queue_redraw()

func _process(delta: float) -> void:
	var previous := _phase
	_phase = fposmod(_phase + delta / PERIOD, 1.0)
	if _phase < previous and _level > 0 and visible:
		Audio.sfx(&"radar_ping")
	_material.set_shader_parameter("phase", _phase)
	for i in range(_points.size()):
		_ages[i] += delta
		var target := clampf((_points[i].x - _scan.position.x) / _scan.size.x, 0.0, 1.0)
		if (previous <= target and target < _phase) or (_phase < previous and (target >= previous or target < _phase)):
			_ages[i] = 0.0
			var error := 45.0 if _level < 7 else (22.0 if _level < 9 else 8.0)
			_offsets[i] = Vector2(randf_range(-error, error), randf_range(-error, error))
	queue_redraw()

## Ecos y pistas (coordenadas en píxeles relativas a la esquina del área).
func _draw() -> void:
	if _level <= 0:
		return
	var font := ThemeDB.fallback_font
	for i in range(_points.size()):
		var alpha := clampf(1.0 - _ages[i] / 1.2, 0.0, 1.0)
		if alpha <= 0.0:
			continue
		var pos := _points[i] - _area.position + _offsets[i]
		## Eco: punto que se apaga + anillo que se expande (como un sónar).
		var grow: float = 1.0 - alpha
		draw_arc(pos, 6.0 + 22.0 * grow, 0.0, TAU, 32, Color(0.6, 1.0, 0.75, alpha * 0.8), 2.0, true)
		draw_circle(pos, 9.0, Color(0.55, 1.0, 0.7, alpha * 0.3))
		draw_circle(pos, 4.5, Color(0.85, 1.0, 0.9, alpha))
		if _level >= 7 and i < _enemies.size() and is_instance_valid(_enemies[i]):
			var card: TroopCard = _enemies[i].card
			var weapon: WeaponData = card.get_weapon()
			var label := "CORTO"
			if weapon:
				if weapon.family == WeaponData.Family.PRECISION or weapon.id.contains("bazuca"):
					label = "LARGO"
				elif weapon.family == WeaponData.Family.PESADA or (weapon.family == WeaponData.Family.AUTOMATICA and weapon.attack_range >= 300.0):
					label = "MEDIO"
			if _level >= 9:
				label += " ☠" if card.is_boss else (" ★" if _elite else "")
			draw_string_outline(font, pos + Vector2(10, -8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.0, 0.08, 0.04, alpha * 0.85))
			draw_string(font, pos + Vector2(10, -8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.85, 1.0, 0.85, alpha))

func dissolve() -> void:
	set_process(false)
	if _pulse:
		_pulse.kill()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)
