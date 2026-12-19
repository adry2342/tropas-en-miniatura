extends Node2D
# El menú usa tropas reales. La arena es dueña de todas las balas y efectos
# de una sola ronda, sin crear el controlador de campaña ni emitir sus señales.
const TROOP := preload("res://Scenes/Troops/troop.tscn")
var _clouds: Array[Node2D] = []
var showcase := false
var dim_landscape := true
var arena: Node2D
var fighters: Array[CharacterBody2D] = []
var previous: Array[String] = []
var ending := -1.0
var cheers: Array[Dictionary] = []
var round_id := 0
var rng := RandomNumberGenerator.new()

const VALLEY := preload("res://Assets/Frontline/valley.svg")
const CLOUD := preload("res://Assets/Frontline/cloud.svg")

class LandscapeSky extends Node2D:
	func _draw() -> void:
		var top := Color("49bcec")
		var horizon := Color("fff1bb")
		draw_polygon([Vector2.ZERO, Vector2(1152,0), Vector2(1152,320), Vector2(0,320)],
				[top, top, horizon, horizon])
		draw_circle(Vector2(908,114), 78, Color("fff1a733"), true, -1, true)
		draw_circle(Vector2(908,114), 68, Color("fff1a7"), true, -1, true)


class Shadow extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2.ZERO, 36, Color(0.13, 0.14, 0.12, 0.26), true, -1, true)


func _init(live: bool = false) -> void:
	showcase = live

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	get_viewport().size_changed.connect(_fit)
	_fit()
	var sky := LandscapeSky.new()
	sky.show_behind_parent = true
	add_child(sky)
	for i in 8:
		var cloud := Sprite2D.new()
		cloud.texture = CLOUD
		cloud.scale = Vector2.ONE * (0.18 + 0.03 * (i % 3))
		cloud.position = Vector2(177 * i - 78, 40 + (i * 71) % 108)
		sky.add_child(cloud)
		_clouds.append(cloud)
	if not showcase:
		set_process(false)
		return
	add_to_group("deployment_grid")
	_start_match()

func get_player_rect() -> Rect2:
	return Rect2(52,291,524,186)

func get_enemy_rect() -> Rect2:
	return Rect2(576,291,524,186)

const CELL := Vector2i(168, 144)
const INK_SHADER := """
shader_type canvas_item;
render_mode blend_premul_alpha;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(c.rgb * tint.rgb, c.a) * tint.a;
}
"""

func _cache_details() -> void:
	# La textura transparente de Godot ya contiene el color multiplicado por el alfa.
	var atlas := SubViewport.new()
	atlas.size = CELL * Vector2i(4, ceili(fighters.size() / 4.0))
	atlas.transparent_bg = true
	atlas.disable_3d = true
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		atlas.msaa_2d = Viewport.MSAA_4X
	atlas.render_target_update_mode = SubViewport.UPDATE_ONCE
	arena.add_child(atlas)
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = INK_SHADER
	for i in fighters.size():
		@warning_ignore("integer_division")
		var slot := Vector2i(i % 4, i / 4)
		fighters[i].rig.cache_details(atlas, Rect2(slot * CELL, CELL), ink)


func _start_match() -> void:
	round_id += 1
	arena = Node2D.new()
	# Las bajas se dibujan dos capas por detrás de las tropas, sobre el paisaje.
	arena.z_index = 5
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
			var shadow := Shadow.new()
			shadow.position.y = 38.0
			shadow.scale.y = 0.22
			shadow.z_index = -4
			unit.add_child(shadow)
			unit.died.connect(shadow.hide.unbind(1))
			fighters.append(unit)
	previous = lineup
	_cache_details()
	for unit in fighters:
		unit._on_battle_fight_started()
		unit.set_process_input(false)
	arena.modulate.a = 0.0
	arena.create_tween().tween_property(arena,"modulate:a",1.0,0.28)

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
			if child is Control:
				child.hide()
		if unit.rig:
			unit.rig.modulate = Color.WHITE
			unit.rig.start_cheer()
			cheers.append({"unit":unit,"move":rng.randi_range(0,5)})

func _process(dt: float) -> void:
	for cloud in _clouds:
		cloud.position.x += 6.0 * dt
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
	arena.modulate.a = 1.0 - smoothstep(2.2,2.65,ending)
	if ending >= 2.65:
		remove_child(arena)
		arena.queue_free()
		_start_match()

func _fit() -> void:
	scale = get_viewport_rect().size / Vector2(1152,648)

func _draw() -> void:
	# La silueta transparente deja pasar las nubes por detrás de las cumbres.
	draw_texture_rect(VALLEY, Rect2(0,120,1152,528), false)
	if not showcase and dim_landscape:
		draw_rect(Rect2(0,0,1152,648),Color("0f23499c"))
