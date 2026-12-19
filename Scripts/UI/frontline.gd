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

## Godot conserva las órdenes de dibujo. Solo se mueven las nubes y las sombras.
class LandscapeSky extends Node2D:
	func _draw() -> void:
		for y in range(0, 320, 4):
			draw_rect(Rect2(0, y, 1152, 4), Color("49bcec").lerp(Color("fff1bb"), y / 320.0))
		draw_circle(Vector2(908, 114), 68, Color("fff1a7"))


class Cloud extends Node2D:
	func _draw() -> void:
		for j in 5:
			var arc := sin(j * PI / 4)
			draw_circle(Vector2(j * 21, -arc * 12), 16 + arc * 17, Color("fff9e2"))


class Shadow extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2.ZERO, 36, Color(0.13, 0.14, 0.12, 0.32))


func _init(live: bool = false) -> void:
	showcase = live

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()
	var sky := LandscapeSky.new()
	sky.show_behind_parent = true
	add_child(sky)
	for i in 8:
		var cloud := Cloud.new()
		cloud.position = Vector2(177 * i - 120, 54 + (i * 71) % 108)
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

func poly(points: Array, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),col)

func _draw() -> void:
	for layer in 2:
		for i in 10:
			var x := i*162-80+layer*54
			var y := 128+((57*i)%79)+layer*47
			poly([Vector2(x-160,320),Vector2(x,y),Vector2(x+184,320)],Color("73a9af") if layer==0 else Color("52888a"))
			poly([Vector2(x, y),Vector2(x+28,320),Vector2(x+184,320)],Color("6094a4") if layer==0 else Color("417482"))
	for i in 38:
		var x := i*32
		var y := 205+((i*37)%57)
		for j in 3:
			var p := Vector2(x,y+j*21)
			poly([p+Vector2(-30,46),p,p+Vector2(30,46)],Color("275858"))
	draw_rect(Rect2(0,281,1152,367),Color("98bd54"))
	poly([Vector2(0,327),Vector2(1152,298),Vector2(1152,502),Vector2(0,560)],Color("d9b36b"))
	for i in 118:
		var p := Vector2((i*371)%1152,285+(i*137)%354)
		draw_line(p,p+Vector2(6+i%23,-1),Color("302f342b"),3,true)
	for i in 19:
		var p := Vector2(i*68-14,625+sin(i*4.6)*27)
		draw_circle(p,64,Color("284642"))
		draw_circle(p+Vector2(0,7),62,Color("467040"))
		draw_circle(p+Vector2(0,27),54,Color("31533c"))
	if not showcase and dim_landscape:
		draw_rect(Rect2(0,0,1152,648),Color("0f23499c"))
