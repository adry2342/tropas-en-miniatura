extends Node2D
# El menú usa tropas reales. La arena es dueña de todas las balas y efectos
# de una sola ronda, sin crear el controlador de campaña ni emitir sus señales.
const GroundShadow = preload("res://Scripts/Troops/ground_shadow.gd")
const TROOP := preload("res://Scenes/Troops/troop.tscn")
var _clouds: Array[Node2D] = []
var _drift: Array[float] = []
var showcase := false
var dim_landscape := true
var arena: Node2D
var fighters: Array[CharacterBody2D] = []
var previous: Array[String] = []
var ending := -1.0
var cheers: Array[Dictionary] = []
var round_id := 0
var rng := RandomNumberGenerator.new()

const BASE := Vector2(1152,648)
var _sky := LandscapeSky.new()
var _landscape := Transform2D.IDENTITY

const VALLEY := preload("res://Assets/Frontline/valley.svg")
const CLOUD := preload("res://Assets/Frontline/cloud.svg")

class LandscapeSky extends Node2D:
	func _draw() -> void:
		var top := Color("49bcec")
		var horizon := Color("fff1bb")
		var middle := Color("8fd6ea")
		draw_polygon([Vector2.ZERO, Vector2(1152,0), Vector2(1152,190), Vector2(0,190)],
				[top, top, middle, middle])
		draw_polygon([Vector2(0,190), Vector2(1152,190), Vector2(1152,320), Vector2(0,320)],
				[middle, middle, horizon, horizon])
		# Halo escalonado de dibujo animado: se dibuja una vez y no cuesta por fotograma.
		var sun := Vector2(908,114)
		draw_set_transform(sun, 0.0, Vector2.ONE / scale)
		sun = Vector2.ZERO
		for ring in [[132, 0.07], [106, 0.11], [86, 0.2]]:
			draw_circle(sun, ring[0], Color(1, 0.96, 0.72, ring[1]), true, -1, true)
		draw_circle(sun, 68, Color("fff1a7"), true, -1, true)
		draw_circle(sun + Vector2(-14, -16), 44, Color("fff8cf"), true, -1, true)


class Shadow extends Node2D:
	func _draw() -> void:
		GroundShadow.paint(self, Vector2.ZERO, Vector2(38, 8), .45)


func _init(live: bool = false) -> void:
	showcase = live

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	FxArt.warm()
	get_viewport().size_changed.connect(_fit)
	_fit()
	_sky.show_behind_parent = true
	add_child(_sky)
	# Las lejanas se crean primero para quedar detrás de las cercanas.
	for i: int in [1, 3, 5, 7, 0, 2, 4, 6]:
		var cloud := Sprite2D.new()
		cloud.texture = CLOUD
		# Las lejanas son más pequeñas, bajas, pálidas y lentas: paralaje barato.
		var far := i % 2 == 1
		var radius := (0.12 + 0.02 * (i % 3)) if far else (0.19 + 0.03 * (i % 3))
		cloud.set_meta("radius", radius)
		cloud.scale = Vector2.ONE * radius / _sky.scale
		cloud.position = Vector2(177 * i - 78, (96 + (i * 37) % 52) if far else (36 + (i * 71) % 84))
		cloud.self_modulate = Color(0.93, 0.97, 1.0, 0.78) if far else Color.WHITE
		_sky.add_child(cloud)
		_clouds.append(cloud)
		_drift.append(3.2 if far else 7.0)
	if not showcase:
		set_process(false)
		return
	add_to_group("deployment_grid")
	_start_match()

func get_player_rect() -> Rect2:
	return Rect2(52,291,524,186)

func get_enemy_rect() -> Rect2:
	return Rect2(576,291,524,186)

func _start_match() -> void:
	round_id += 1
	arena = Node2D.new()
	# Las bajas se dibujan dos capas por detrás de las tropas, sobre el paisaje.
	arena.z_index = 5
	arena.y_sort_enabled = true
	arena.name = "Skirmish%d" % round_id
	arena.set_meta("silent", true)
	add_child(arena)
	ending = -1.0
	cheers.clear()
	fighters.clear()
	var lineup: Array[String] = []
	for side in 2:
		var pool := GameContent.weapons().duplicate()
		pool.shuffle()
		for j in 6:
			var slot := side*6+j
			if not previous.is_empty() and pool[0].id == previous[slot]:
				pool.push_back(pool.pop_front())
			var weapon: WeaponData = pool.pop_front()
			lineup.append(weapon.id)
			var card := UnitFactory.make_recruit(rng,false,true)
			card.is_enemy = side == 1
			card.weapons.assign([weapon])
			var unit = TROOP.instantiate()
			unit.name = "Fighter%d_%s" % [slot,weapon.id]
			unit.team = unit.Team.ENEMY if card.is_enemy else unit.Team.PLAYER
			unit.set_meta("no_snap",true)
			unit.set_meta("silent", true)
			unit.setup(card)
			var x := 85.0 + 157*(j%2) + rng.randf_range(-21,21)
			@warning_ignore("integer_division")
			unit.position = Vector2(1152-x if card.is_enemy else x,289+91*(j/2)+rng.randf_range(-8,8))
			arena.add_child(unit)
			unit.reset_physics_interpolation()
			var shadow := Shadow.new()
			shadow.position.y = 38.0
			shadow.z_index = -4
			unit.add_child(shadow)
			unit.died.connect(shadow.hide.unbind(1))
			fighters.append(unit)
	previous = lineup
	for unit in fighters:
		unit._on_battle_fight_started()
		unit.set_process_input(false)
	_fade_arena(0.0)
	arena.create_tween().tween_method(_fade_arena,0.0,1.0,0.28)

## Cada figura se funde como una sola silueta; las balas y los efectos, por su cuenta.
func _fade_arena(alpha: float) -> void:
	for child in arena.get_children():
		if child.has_method("fade_to"):
			child.fade_to(alpha)
		elif child is CanvasItem:
			child.modulate.a = alpha

func _finish_match() -> void:
	ending = 0.0
	for unit in fighters:
		if not is_instance_valid(unit) or unit.is_dead:
			continue
		unit.celebrating = true
		unit.set_physics_process(false)
		unit.velocity = Vector2.ZERO
		unit.modulate = Color.WHITE
		unit.queue_redraw()
		for child in unit.get_children():
			if child is Control or child is Shadow:
				child.hide()
		if unit.rig:
			unit.rig.modulate = Color.WHITE
			unit.rig.start_cheer()
			cheers.append({"unit":unit,"move":rng.randi_range(0,5)})

func _process(dt: float) -> void:
	for i in _clouds.size():
		var cloud := _clouds[i]
		cloud.position.x += _drift[i] * dt
		if cloud.position.x >= 1280.0:
			cloud.position.x -= 1400.0
	if ending < 0:
		var teams := 0
		for unit in fighters:
			if is_instance_valid(unit) and not unit.is_dead:
				teams |= 1 << unit.team
		if teams != 3:
			_finish_match()
		return
	ending += dt
	for entry in cheers:
		entry.unit.rig.cheer(entry.move,ending,dt,false,0,0.0)
	if ending > 2.2:
		_fade_arena(1.0 - smoothstep(2.2,2.65,ending))
	if ending >= 2.65:
		remove_child(arena)
		arena.queue_free()
		_start_match()

func _fit() -> void:
	var size := get_viewport_rect().size
	if size.x <= 0 or size.y <= 0:
		return
	if not showcase or not (get_parent() is CanvasLayer):
		scale = size / BASE
		return
	# El lienzo cambia de encuadre, pero no cambia global_position, la IA,
	# los límites de la arena, los alcances ni la proporción de las tropas.
	var camera := get_parent() as CanvasLayer
	var zoom := minf(size.x / BASE.x, size.y / BASE.y)
	var origin := (size - BASE * zoom) * Vector2(.5,.58)
	camera.transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, origin)
	_landscape = camera.transform.affine_inverse() * Transform2D(0.0, size / BASE, 0, Vector2.ZERO)
	_sky.transform = _landscape
	_sky.queue_redraw()
	for cloud in _clouds:
		cloud.scale = Vector2.ONE * float(cloud.get_meta("radius")) / _sky.scale
	queue_redraw()

func _draw() -> void:
	# La silueta transparente deja pasar las nubes por detrás de las cumbres.
	draw_set_transform_matrix(_landscape)
	draw_texture_rect(VALLEY, Rect2(0,120,1152,528), false)
	if not showcase and dim_landscape:
		draw_rect(Rect2(0,0,1152,648),Color("0f23499c"))
