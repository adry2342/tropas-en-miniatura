extends CanvasLayer
## La tienda es una ilustración estática. Solo cambian la bandera, las luces,
## las lonas y las huellas. Las coordenadas de la escena son las del valle.
const BASE := Vector2(1152, 648)
const DOOR := Vector2(743, 385)
const TENT := preload("res://Assets/Frontline/camp.svg")
const CURTAIN := preload("res://Assets/Frontline/flap.svg")
const TABLE := preload("res://Assets/CommandCenter/war_table.png")
const DURATION := 2.26
const RUN_TIME := 1.83

var destination: String
var world := Node2D.new()
var soldier := TroopRig.new()
var elapsed := 0.0
var shade := ColorRect.new()
var switching := false

var _valley := preload("res://Scripts/UI/frontline.gd").new()
var _flaps: Array[Sprite2D] = []
var _motion := Node2D.new()
var _dust := Node2D.new()
var _foot := Vector2.ZERO
var _dust_marks: Array[Vector3] = []
var _opacity := 1.0
var _open := 0.0


func _ready() -> void:
	layer = 90
	# El soldado y la cámara avanzan juntos en tiempo de dibujo.
	world.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_valley.dim_landscape = false
	add_child(_valley)
	add_child(world)
	var set_piece := Node2D.new()
	world.add_child(set_piece)
	set_piece.draw.connect(_camp.bind(set_piece))
	for direction in [1, -1]:
		var flap := Sprite2D.new()
		flap.texture = CURTAIN
		flap.centered = false
		flap.position = Vector2(DOOR.x - direction * 113, 285)
		world.add_child(flap)
		_flaps.append(flap)
	world.add_child(_motion)
	_motion.draw.connect(_ambience)
	world.add_child(_dust)
	_dust.draw.connect(_footsteps)
	world.add_child(soldier)
	# El mismo guía de la visita interior.
	soldier.configure(172, false, false, 723, "", false)
	soldier.set_weapon(preload("res://Resources/Weapons/fusil_asalto.tres"))
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("10192e")
	_process(0.0)


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


static func _path(u: float) -> Vector2:
	# La pista gira hacia la puerta y se estrecha en profundidad.
	return Vector2(401 + 342 * (1.125 * u - 0.125 * u * u * u), 547 - 110 * smoothstep(0.52, 1.0, u))


func _process(dt: float) -> void:
	if switching:
		return
	elapsed += dt
	var t := elapsed
	var size := get_viewport().get_visible_rect().size
	var progress := clampf(t / RUN_TIME, 0.0, 1.0)
	var enter := smoothstep(0.55, 1.0, progress)
	var approach := smoothstep(0.13, 1.77, t)
	var inside := smoothstep(1.48, DURATION, t)
	var zoom := 1.00 + 0.32 * approach + 5.2 * inside * inside
	var focus := Vector2(548, 312).lerp(DOOR, approach)
	world.scale = Vector2.ONE * minf(size.x / BASE.x, size.y / BASE.y) * zoom
	world.position = size * 0.5 - focus * world.scale
	# El fondo se desplaza más despacio. Mantener el horizonte a la misma altura.
	var horizon := world.position.y + 281 * world.scale.y
	_valley.scale = size / BASE * (1.1 + 0.18 * approach)
	_valley.scale.y = maxf(horizon / 281.0, _valley.scale.y)
	_valley.position = Vector2((size.x - BASE.x * _valley.scale.x) * (0.25 + 0.54 * approach),
			horizon - 281 * _valley.scale.y)

	_open = smoothstep(0.93, 1.53, t)
	for i in 2:
		var side := 1 - 2 * i
		var sway := sin(PI * _open)
		_flaps[i].scale = Vector2(side * (1 - 0.76 * _open), 1.0) / 3.0
		_flaps[i].rotation = side * (0.08 * sway + 0.025 * _open)

	var height := lerpf(172, 92, enter)
	_foot = _path(progress)
	soldier.scale = Vector2.ONE * height / TroopRig.SRC_H
	soldier.position = _foot - Vector2.DOWN * TroopRig.FEET_Y * soldier.scale.y
	soldier.aim_at(soldier.to_global(Vector2(1400, 280 - 255 * enter)))
	var previous_step := floori(soldier._walk_phase / PI)
	var speed := 342.0 * (1.125 - 0.375 * progress * progress) / RUN_TIME
	soldier.animate(dt, progress < 1.0, speed, false)
	var step := floori(soldier._walk_phase / PI)
	if step != previous_step and progress < 0.91:
		var shoe := soldier._leg_front.boot if step == 0 else soldier._leg_back.boot
		var point := world.to_local(shoe.global_position)
		_dust_marks.append(Vector3(point.x - 6, _foot.y, elapsed))
	while not _dust_marks.is_empty() and elapsed - _dust_marks[0].z >= 0.32:
		_dust_marks.pop_front()
	soldier.modulate = Color.WHITE.lerp(Color("396073"), smoothstep(0.85, 0.99, progress))
	_opacity = 1.0 - smoothstep(0.91, 1.0, progress)
	soldier.set_opacity(_opacity)
	_motion.queue_redraw()
	_dust.queue_redraw()
	shade.modulate.a = 1.0 - smoothstep(0.0, 0.18, t) + smoothstep(1.99, DURATION, t)
	if t >= DURATION:
		_enter_room()


func _enter_room() -> void:
	switching = true
	var tree := get_tree()
	var result := tree.change_scene_to_file(destination)
	if result != OK:
		push_error("No se pudo abrir " + destination)
		queue_free()
		return
	await tree.scene_changed
	world.hide()
	_valley.hide()
	var scene := tree.current_scene
	if not is_instance_valid(scene):
		queue_free()
		return
	var room := scene.get_node_or_null("Room") as Control
	var reveal := create_tween().set_parallel()
	reveal.tween_property(shade, "modulate:a", 0.0, 0.32)
	reveal.tween_callback(set_process_input.bind(false)).set_delay(0.32)
	if room and scene.has_method("_fit_room"):
		reveal.tween_method(_zoom_room.bind(scene, room), 1.22, 1.0, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await reveal.finished
	if is_instance_valid(scene) and tree.current_scene == scene and scene.has_method("offer_tour"):
		scene.offer_tour()
	queue_free()


func _zoom_room(factor: float, scene: Node, room: Control) -> void:
	if not is_instance_valid(scene) or not is_instance_valid(room) or get_tree().current_scene != scene:
		return
	# La ventana puede cambiar de tamaño durante el acercamiento.
	scene._fit_room()
	room.position -= room.size * room.scale * ((factor - 1.0) * 0.5)
	room.scale *= factor


func _camp(c: Node2D) -> void:
	c.draw_rect(Rect2(-4096, 281, 8192, 4096), Color("95bc55"))
	c.draw_rect(Rect2(-4096, 281, 8192, 12), Color("a6c85e"))
	var road := PackedVector2Array([Vector2(-4096, 440), Vector2(0, 440), Vector2(743, 434)])
	for i in range(24, -1, -1):
		var u := i / 24.0
		road.append(Vector2(880 * u, 659 - 217 * smoothstep(0.38, 1.0, u)))
	road.append(Vector2(-4096, 659))
	c.draw_colored_polygon(road, Color("e6b874"))
	c.draw_polyline(road, Color("bd904d"), 4, true)
	for i in 92:
		var at := Vector2((i * 197) % 1612 - 200, 307 + (i * 109) % 342)
		if Geometry2D.is_point_in_polygon(at, road):
			c.draw_line(at, at + Vector2(11 + (i % 16), -1), Color("ca9959"), 3, true)
			c.draw_line(at - Vector2(0, 3), at + Vector2(9, -4), Color("f5d992"), 2, true)
		else:
			c.draw_multiline([at, at - Vector2(6, 6), at, at + Vector2(0, -9), at,
					at + Vector2(5, -4)], Color("719948"), 3, true)
	c.draw_texture_rect(TENT, Rect2(200, 18, 900, 480), false)
	# Etiqueta dibujada a triple escala para el acercamiento a la puerta.
	c.draw_set_transform(Vector2(636, 265), 0, Vector2.ONE / 3.0)
	c.draw_string(UiKit.face(true), Vector2.ZERO, "CUARTEL", HORIZONTAL_ALIGNMENT_CENTER, 642, 95, UiKit.GOLD)
	c.draw_set_transform(Vector2.ZERO)
	# La mesa de la propia sala se distingue al levantarse las dos lonas.
	c.draw_line(Vector2(715, 310), Vector2(771, 310), Color("82fff4"), 3, true)
	c.draw_polygon([Vector2(713, 313), Vector2(773, 313), Vector2(818, 451), Vector2(668, 451)],
			[Color("61e4df60"), Color("61e4df60"), Color("61e4df05"), Color("61e4df05")])
	c.draw_texture_rect(TABLE, Rect2(678, 365, 130, 55), false)


func _ambience() -> void:
	var flag := PackedVector2Array()
	var phase := elapsed * 8.0
	for j in 2:
		for i in 19:
			var u := (i if j == 0 else 18 - i) / 18.0
			flag.append(Vector2(745 + 119 * u, 40 + 57 * j + u * 9 * sin(phase - u * 7)))
		if j == 0:
			flag.append(Vector2(840, 68 + 7 * sin(phase - 5.6)))
	_motion.draw_colored_polygon(flag, Color("e34635"))
	flag.append(flag[0])
	_motion.draw_polyline(flag, Color("392839"), 4, true)
	var emblem := PackedVector2Array()
	for i in 10:
		var ray := Vector2.UP.rotated(i * PI / 5.0)
		emblem.append(Vector2(786, 68 + 3 * sin(phase - 2.4)) + ray * (21 if i % 2 == 0 else 10))
	_motion.draw_colored_polygon(emblem, Color("ffdf73"))
	_motion.draw_circle(Vector2(456, 61), 11, Color(1, 0.38, 0.14, 0.25 + 0.23 * sin(phase)), true, -1, true)
	for x in [621, 865]:
		var center := Vector2(x, 325)
		_motion.draw_circle(center, 20, Color(1, 0.84, 0.21, 0.26 * _open), true, -1, true)
		_motion.draw_circle(center, 33, Color(1, 0.84, 0.21, 0.13 * _open), true, -1, true)


func _footsteps() -> void:
	_dust.draw_set_transform(_foot, 0.0, Vector2(1, 0.18) * soldier.scale.y * 8.5)
	_dust.draw_circle(Vector2.ZERO, 59, Color(0.1, 0.09, 0.15, 0.34 * _opacity), true, -1, true)
	_dust.draw_set_transform(Vector2.ZERO)
	# Los remolinos se quedan en la pista cuando la cámara avanza.
	for mark in _dust_marks:
		var age := (elapsed - mark.z) / 0.32
		var at := Vector2(mark.x, mark.y) - Vector2(age * 32, 3 + age * 15)
		for j in 3:
			var shift := Vector2(-j * 10, j * 3 - age * (9 if j == 1 else 0))
			var radius := (4 + 8 * age) * (1.32 if j == 1 else 1.0)
			_dust.draw_circle(at + shift, radius, Color(1, 0.91, 0.68, (1.0 - age) * 0.82), true, -1, true)
