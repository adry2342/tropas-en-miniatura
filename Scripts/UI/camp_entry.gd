extends CanvasLayer
## La tienda es una ilustración estática. Solo cambian la bandera, las luces,
## las lonas, las sombras y las huellas. Las coordenadas de la escena son las del valle.
const GroundShadow = preload("res://Scripts/Troops/ground_shadow.gd")
const BASE := Vector2(1152, 648)
const DOOR := Vector2(743, 385)
const TENT := preload("res://Assets/Frontline/camp.svg")
const CURTAIN := preload("res://Assets/Frontline/flap.svg")
const TABLE := preload("res://Assets/CommandCenter/war_table.png")
const TABLE_RECT := Rect2(678, 365, 130, 55)
const DURATION := 2.26
const RUN_TIME := 1.83
## El sol del valle queda arriba a la derecha: las sombras caen hacia abajo a la izquierda.
const SUN_SHADOW := Vector2(-0.94, 0.34)
## Línea del umbral de tablón en camp.svg.
const SILL_Y := 468.0
const PRINT_LIFE := 1.25
const PUFF_LIFE := 0.32

var destination: String
var world := Node2D.new()
var soldier := TroopRig.new()
var elapsed := 0.0
var shade := ColorRect.new()
var switching := false

var _valley := preload("res://Scripts/UI/frontline.gd").new()
var _flaps: Array[Sprite2D] = []
var _motion := Node2D.new()
var _projection := ColorRect.new()
var _cast := ShaderMaterial.new()
var _dust := Node2D.new()
var _near := Node2D.new()
var _near_extent := Vector2.ZERO
var _vignette := TextureRect.new()
var _foot := Vector2.ZERO
var _height := 172.0
var _dust_marks: Array[Vector4] = []
var _prints: Array[Vector4] = []
var _opacity := 1.0
var _open := 0.0
var _sun := 1.0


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
	# Las fichas y flechas de la mesa son las mismas que se mueven dentro de la sala.
	var plan := preload("res://Scripts/UI/CommandCenter/table_life.gd").new()
	plan.position = TABLE_RECT.position
	plan.scale = TABLE_RECT.size * plan.TEXTURE_SCALE / TABLE.get_size()
	set_piece.add_child(plan)
	for direction in [1, -1]:
		var flap := Sprite2D.new()
		flap.texture = CURTAIN
		flap.centered = false
		flap.position = Vector2(DOOR.x - direction * 113, 285)
		world.add_child(flap)
		_flaps.append(flap)
	world.add_child(_motion)
	_motion.draw.connect(_ambience)
	_cast.shader = preload("res://Scripts/UI/camp_shadow.gdshader")
	_projection.material = _cast
	_projection.size = Vector2(220, 100)
	_projection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(_projection)
	world.add_child(_dust)
	_dust.draw.connect(_footsteps)
	world.add_child(soldier)
	# El mismo guía de la visita interior.
	soldier.configure(172, false, false, 723, "", false)
	soldier.set_weapon(preload("res://Resources/Weapons/fusil_asalto.tres"))
	# Primer plano con más paralaje que la tienda: vende la profundidad del travelling.
	_near.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_near)
	_near.draw.connect(_foreground)
	_vignette.texture = _vignette_texture()
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vignette)
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("10192e")
	_process(0.0)


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


static func _path(u: float) -> Vector2:
	# La pista gira hacia la puerta y se estrecha en profundidad.
	return Vector2(401 + 342 * (1.125 * u - 0.125 * u * u * u), 547 - 110 * smoothstep(0.52, 1.0, u))


static func _lane(u: float) -> Vector2:
	# Antes del primer paso el camino sigue recto hacia fuera del encuadre.
	return _path(u) if u >= 0.0 else Vector2(401 + 384.75 * u, 547)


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
	var fit := minf(size.x / BASE.x, size.y / BASE.y)
	world.scale = Vector2.ONE * fit * zoom
	world.position = size * 0.5 - focus * world.scale
	# El primer plano crece más deprisa que la tienda y sale por las esquinas.
	_near.scale = world.scale * (1.0 + 0.3 * (zoom - 1.0))
	_near.position = size * 0.5 - focus * _near.scale
	var extent := size / maxf(.001, 2.0 * fit)
	if extent != _near_extent:
		_near_extent = extent
		_near.queue_redraw()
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

	_height = lerpf(172, 92, enter)
	_foot = _path(progress)
	var k := _height / 172.0
	soldier.scale = Vector2.ONE * _height / TroopRig.SRC_H
	# Paso alto al cruzar el tablón del umbral; la sombra se queda en el suelo.
	var lift := 7.0 * k * sin(PI * clampf((progress - 0.76) / 0.1, 0.0, 1.0))
	soldier.position = _foot - Vector2.DOWN * (TroopRig.FEET_Y * soldier.scale.y + lift)
	soldier.aim_at(soldier.to_global(Vector2(1400, 280 - 255 * enter)))
	var previous_step := floori(soldier._walk_phase / PI)
	var speed := 342.0 * (1.125 - 0.375 * progress * progress) / RUN_TIME
	soldier.animate(dt, progress < 1.0, speed, false)
	var step := floori(soldier._walk_phase / PI)
	if step != previous_step and progress < 0.91:
		var shoe := soldier._leg_front.boot if step == 0 else soldier._leg_back.boot
		var point := world.to_local(shoe.global_position)
		_dust_marks.append(Vector4(point.x - 6 * k, _foot.y, elapsed, k))
		# Dentro de la tienda no quedan huellas visibles en el suelo oscuro.
		if _foot.y > SILL_Y + 4:
			var lane := 1.0 if step == 0 else -1.0
			_prints.append(Vector4(point.x, _foot.y + lane * 3.5 * k, elapsed, lane * k))
	while not _dust_marks.is_empty() and elapsed - _dust_marks[0].z >= PUFF_LIFE:
		_dust_marks.pop_front()
	while not _prints.is_empty() and (elapsed - _prints[0].z >= PRINT_LIFE or _prints.size() > 14):
		_prints.pop_front()

	# Luz: sol al aire libre, sombra fría bajo el alero, el resplandor de la puerta y la penumbra interior.
	_sun = smoothstep(466.0, 500.0, _foot.y)
	var spill := _open * smoothstep(0.62, 0.8, progress) * (1.0 - smoothstep(0.86, 0.96, progress))
	var tint := Color(0.8, 0.85, 0.92).lerp(Color.WHITE, _sun)
	tint = tint.lerp(Color(0.86, 1.0, 0.98), 0.45 * spill)
	soldier.modulate = tint.lerp(Color("396073"), smoothstep(0.85, 0.99, progress))
	_opacity = 1.0 - smoothstep(0.91, 1.0, progress)
	soldier.set_opacity(_opacity)
	_project_shadow(k)
	_motion.queue_redraw()
	_dust.queue_redraw()
	_vignette.modulate.a = 0.35 + 0.35 * approach + 0.3 * inside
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
	_near.hide()
	_vignette.hide()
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


static func _vignette_texture() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.set_offset(0, 0.62)
	ramp.set_color(0, Color(0.06, 0.09, 0.18, 0.0))
	ramp.set_offset(1, 1.0)
	ramp.set_color(1, Color(0.06, 0.09, 0.18, 0.5))
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.18, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


## Se graba una sola vez: el travelling solo cambia la transformación.
func _camp(c: Node2D) -> void:
	# El prado se aclara en la distancia, como el valle del menú.
	c.draw_polygon([Vector2(-4096, 281), Vector2(4096, 281), Vector2(4096, 560), Vector2(-4096, 560)],
			[Color("a8ca60"), Color("a8ca60"), Color("93ba53"), Color("93ba53")])
	c.draw_rect(Rect2(-4096, 559, 8192, 4096), Color("88b04e"))
	c.draw_rect(Rect2(-4096, 281, 8192, 10), Color("b4d36c"))
	c.draw_polygon([Vector2(-4096, 291), Vector2(4096, 291), Vector2(4096, 304), Vector2(-4096, 304)],
			[Color(0.11, 0.29, 0.23, 0.2), Color(0.11, 0.29, 0.23, 0.2), Color(0.11, 0.29, 0.23, 0), Color(0.11, 0.29, 0.23, 0)])
	# Calzada que sigue la misma pista que el guía y muere en el umbral.
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in 17:
		var u := -12.0 if i == 0 else 0.72 * (i - 1) / 15.0
		var at := _lane(u)
		# Tangente amplia: los bordes giran sin muescas donde la pista empieza a subir.
		var normal := (_lane(u + 0.12) - _lane(u - 0.12)).orthogonal().normalized()
		var half := lerpf(96, 56, smoothstep(0.0, 0.72, u))
		upper.append(at + normal * half)
		lower.append(at - normal * half)
	# Explanada que se abre hasta el tablón; su cierre queda tapado por el umbral.
	upper.append(Vector2(646, 473))
	lower.append_array([Vector2(735, 522), Vector2(790, 494), Vector2(842, 474)])
	var road := upper.duplicate()
	for i in range(lower.size() - 1, -1, -1):
		road.append(lower[i])
	c.draw_colored_polygon(road, Color("d4a462"))
	# Arcén oscuro y firme claro, como el camino del menú.
	for inner: PackedVector2Array in Geometry2D.offset_polygon(road, -7.0):
		c.draw_colored_polygon(inner, Color("e8bb77"))
	c.draw_polyline(upper, Color("bd904d"), 4, true)
	c.draw_polyline(lower, Color("bd904d"), 4, true)
	for i in 92:
		var at := Vector2((i * 197) % 1612 - 200, 307 + (i * 109) % 342)
		# Los detalles lejanos son menores: perspectiva sin texturas nuevas.
		var depth := 0.55 + 0.75 * clampf((at.y - 281.0) / 368.0, 0.0, 1.0)
		if Geometry2D.is_point_in_polygon(at, road):
			c.draw_line(at, at + Vector2(11 + (i % 16), -1) * depth, Color("ca9959"), 3 * depth, true)
			c.draw_line(at - Vector2(0, 3) * depth, at + Vector2(9, -4) * depth, Color("f5d992"), 2 * depth, true)
		elif i % 3 != 0:
			_tuft(c, at, depth, i)
	c.draw_texture_rect(TENT, Rect2(200, 18, 900, 480), false)
	# Etiqueta dibujada a triple escala para el acercamiento a la puerta.
	c.draw_set_transform(Vector2(636, 265), 0, Vector2.ONE / 3.0)
	c.draw_string(UiKit.face(true), Vector2.ZERO, "CUARTEL", HORIZONTAL_ALIGNMENT_CENTER, 642, 95, UiKit.GOLD)
	c.draw_set_transform(Vector2.ZERO)
	# La mesa de la propia sala se distingue al levantarse las dos lonas.
	c.draw_line(Vector2(715, 310), Vector2(771, 310), Color("82fff4"), 3, true)
	c.draw_polygon([Vector2(713, 313), Vector2(773, 313), Vector2(818, 451), Vector2(668, 451)],
			[Color("61e4df60"), Color("61e4df60"), Color("61e4df05"), Color("61e4df05")])
	c.draw_texture_rect(TABLE, TABLE_RECT, false)


static func _tuft(c: Node2D, at: Vector2, depth: float, variant: int) -> void:
	# Tres hojas rellenas y afiladas: se leen como hierba y no como flechas.
	var lean := 0.6 * (variant % 3 - 1)
	for blade: float in [-1.0, 1.0, 0.0]:
		var base := at + Vector2(blade * 3.2, 0) * depth
		var tip := at + Vector2(blade * 5.5 + lean * 2, -10.0 + absf(blade) * 3.5) * depth
		var color := Color("a7cf66") if blade == 0 else Color("6f9c48")
		c.draw_colored_polygon([base - Vector2(2.2, 0) * depth, tip, base + Vector2(2.2, 0) * depth], color)


## Arbustos cercanos en las esquinas; quedan fuera del recorrido y de la puerta.
func _foreground() -> void:
	var lumps: Array[Vector3] = [Vector3(-60, 660, 80), Vector3(40, 642, 62), Vector3(128, 676, 54), Vector3(196, 708, 44)]
	for side: float in [-1.0, 1.0]:
		var center := 548.0 + side * (_near_extent.x + 24.0)
		for coat in 3:
			for lump in lumps:
				var at := Vector2(center - side * lump.x, _near_extent.y + lump.y - 336.0)
				match coat:
					0: _near.draw_circle(at, lump.z + 6, Color("1d4236"), true, -1, true)
					1: _near.draw_circle(at, lump.z, Color("3f7143"), true, -1, true)
					2: _near.draw_circle(at + Vector2(side * 10, -12), lump.z * 0.62, Color("57894a"), true, -1, true)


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
	if _open > 0.0:
		# La luz de la sala se derrama por el umbral y se abre hacia la cámara.
		# Bandas laterales a cero para que el haz no tenga aristas duras.
		var cyan := Color(0.45, 0.95, 0.9, 0.24 * _open)
		var clear := Color(0.45, 0.95, 0.9, 0.0)
		var top := [Vector2(646, 466), Vector2(684, 466), Vector2(802, 466), Vector2(840, 466)]
		var low := [Vector2(560, 528), Vector2(640, 528), Vector2(846, 528), Vector2(926, 528)]
		for i in 3:
			var left := clear if i == 0 else cyan
			var right := clear if i == 2 else cyan
			_motion.draw_polygon([top[i], top[i + 1], low[i + 1], low[i]], [left, right, clear, clear])
		_motion.draw_line(Vector2(634, 462), Vector2(852, 462), Color(0.7, 1.0, 0.95, 0.35 * _open), 2, true)


# El sol proyecta cada articulación según su altura real sobre el camino.
func _project_point(point: Vector2, k: float) -> Vector2:
	var offset := (world.to_local(point) - _foot) / k
	return Vector2(offset.x, 0) + SUN_SHADOW * maxf(0, -offset.y) * .63


func _project_shadow(k: float) -> void:
	_projection.visible = _sun * _opacity > .01
	if not _projection.visible:
		return
	_projection.scale = Vector2.ONE * k
	_projection.position = _foot - Vector2(157, 21) * k
	_cast.set_shader_parameter("strength", _sun * _opacity)
	_cast.set_shader_parameter("hip", _project_point(soldier._hips.to_global(TroopRig.WAIST), k))
	_cast.set_shader_parameter("head", _project_point(soldier._upper.to_global(Vector2(36, -362)), k))
	_cast.set_shader_parameter("gun", _project_point(soldier._wpivot.global_position, k))
	for leg in [soldier._leg_front, soldier._leg_back]:
		var knee := _project_point(leg.to_global(leg.knee), k)
		var toe := _project_point(leg.boot.to_global(Vector2(0, TroopRig.Leg.SOLE)), k)
		_cast.set_shader_parameter("near_leg" if leg == soldier._leg_front else "far_leg",
				Vector4(knee.x, knee.y, toe.x, toe.y))


func _footsteps() -> void:
	# Huellas de bota en perspectiva: suela y tacón que se desvanecen tras el guía.
	for mark in _prints:
		var fade := 1.0 - (elapsed - mark.z) / PRINT_LIFE
		var size := absf(mark.w)
		_dust.draw_set_transform(Vector2(mark.x, mark.y), -0.12, Vector2(1.0, 0.42) * size)
		var color := Color(0.62, 0.43, 0.22, 0.5 * fade * fade)
		_dust.draw_circle(Vector2(5, 0), 6.0, color, true, -1, true)
		_dust.draw_circle(Vector2(-7, 0), 4.6, color, true, -1, true)
	_dust.draw_set_transform(Vector2.ZERO)
	var k := _height / 172.0
	GroundShadow.paint(_dust, _foot, Vector2(65, 13) * k, (.26 + .1 * (1.0 - _sun)) * _opacity)
	for leg in [soldier._leg_front, soldier._leg_back]:
		var sole := world.to_local(leg.boot.to_global(Vector2(0, TroopRig.Leg.SOLE)))
		var contact := 1.0 - smoothstep(0.0, 15.0 * k, _foot.y - sole.y)
		GroundShadow.paint(_dust, Vector2(sole.x, _foot.y), Vector2(24, 5) * k, .38 * contact * _opacity)
	# Los remolinos se quedan en la pista cuando la cámara avanza.
	for mark in _dust_marks:
		var age := (elapsed - mark.z) / PUFF_LIFE
		var at := Vector2(mark.x, mark.y) - Vector2(age * 32, 3 + age * 15) * mark.w
		for j in 3:
			var shift := Vector2(-j * 10, j * 3 - age * (9 if j == 1 else 0)) * mark.w
			var radius := (4 + 8 * age) * (1.32 if j == 1 else 1.0) * mark.w
			_dust.draw_circle(at + shift, radius, Color(1, 0.91, 0.68, (1.0 - age) * 0.72), true, -1, true)
