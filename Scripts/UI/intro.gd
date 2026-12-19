extends Control
## El paisaje, la tipografía y el recluta son los del juego. Solo el montaje es de la intro.

const MENU := "res://Scenes/UI/main_menu.tscn"
const SEEN := &"tropas_intro_seen"
const DURATION := 2.0
const CUES := [0.12, 0.37, 0.63, 0.90, 1.17, 1.43, 1.70]

var _recruit: Recruit
var _menu: PackedScene
var _loaded := 0.0
var _age := 0.0
var _time := 0.0
var _cue := 0
var _leaving := false
var _reveal: Tween

@onready var stage: Node2D = $Stage
@onready var figure: Node2D = $Stage/Figure
@onready var logo: Sprite2D = $Logo
@onready var shade: ColorRect = $Shade


func _ready() -> void:
	if get_tree().root.has_meta(SEEN):
		set_process(false)
		get_tree().change_scene_to_file.call_deferred(MENU)
		return
	get_tree().root.set_meta(SEEN, true)
	if ResourceLoader.load_threaded_request(MENU, "PackedScene") != OK:
		_load_directly()
	var field := preload("res://Scripts/UI/frontline.gd").new()
	field.dim_landscape = false
	$Landscape.add_child(field)
	field.set_process(false)
	resized.connect(_layout)
	_layout()
	_make_title()
	_recruit = Recruit.new()
	figure.add_child(_recruit)
	_recruit.prepare()
	stage.draw.connect(_draw_stage)
	_reveal = create_tween().set_parallel()
	_reveal.tween_property(logo, "modulate:a", 0.0, 0.17)
	_reveal.tween_property(logo, "scale", logo.scale * 0.72, 0.19)
	_reveal.tween_property(shade, "modulate:a", 0.28, 0.38)
	_reveal.tween_property(stage, "modulate:a", 1.0, 0.22).set_delay(0.10)
	_reveal.tween_property($Stage/Title, "scale", Vector2.ONE, 0.42).from(
			Vector2.ONE * 0.72).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _layout() -> void:
	stage.position = size / 2
	stage.scale = Vector2.ONE * minf(size.x / 1152.0, size.y / 648.0)
	logo.position = stage.position
	logo.scale = stage.scale


func _make_title() -> void:
	for i in 2:
		var line := UiKit.label("TROPAS" if i == 0 else "EN MINIATURA",
				91 if i == 0 else 52, Color("ffcc35") if i == 0 else Color("fff7db"))
		line.size = Vector2(820, 120)
		line.position = Vector2(-410, 30 if i == 0 else 133)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_constant_override("outline_size", 17 if i == 0 else 13)
		line.add_theme_constant_override("shadow_offset_y", 8)
		line.add_theme_constant_override("shadow_outline_size", 14)
		$Stage/Title.add_child(line)


func _draw_stage() -> void:
	stage.draw_set_transform(Vector2(0, 204), 0.0, Vector2(1, 0.15))
	stage.draw_circle(Vector2.ZERO, 85, Color("10192e66"))
	stage.draw_set_transform(Vector2.ZERO)
	var start := Vector2(-142, 255)
	var end := Vector2(142, 255)
	stage.draw_line(start, end, UiKit.INK, 19, true)
	stage.draw_line(start, end, UiKit.PANEL_2, 11, true)
	for point in [start, end]:
		stage.draw_circle(point, 9.5, UiKit.INK)
		stage.draw_circle(point, 5.5, UiKit.PANEL_2)
	var tip := start.lerp(end, _time / DURATION)
	stage.draw_line(start, tip, UiKit.GOLD, 11, true)
	stage.draw_circle(start, 5.5, UiKit.GOLD)
	stage.draw_circle(tip, 5.5, UiKit.GOLD)
	stage.draw_circle(tip, 3.5, Color("fff7db"))


func _process(delta: float) -> void:
	if not _menu:
		var progress := []
		match ResourceLoader.load_threaded_get_status(MENU, progress):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				if not progress.is_empty():
					_loaded = clampf(progress[0], _loaded, 1.0)
			ResourceLoader.THREAD_LOAD_LOADED:
				_menu = ResourceLoader.load_threaded_get(MENU) as PackedScene
			_:
				_load_directly()
	# El cuerpo puede entrar enseguida. Si la carga da un salto, recuperar
	# el tiempo sin hacer que varias piezas aparezcan en el mismo fotograma.
	_age += delta
	var limit := DURATION if _menu else lerpf(0.35, DURATION - 0.02, _loaded)
	_time = minf(minf(_age, limit), _time + minf(delta * 1.65, 0.08))
	if _cue < CUES.size() and _time >= CUES[_cue]:
		_assemble(_cue)
		_cue += 1
	_recruit.animate(delta, false, 0.0, false)
	stage.queue_redraw()
	if _time >= DURATION and _menu:
		_finish()


func _load_directly() -> void:
	_menu = load(MENU) as PackedScene
	if not _menu:
		set_process(false)
		push_error("No se pudo cargar el menú principal.")


func _assemble(step: int) -> void:
	match step:
		0:
			_recruit.show()
			_land(figure, Vector2(0, -68), -0.08)
		1:
			_land(_recruit.boots[0], Vector2(-175, 58), 0.0)
			_land(_recruit.boots[1], Vector2(175, 58), 0.0, 0.04)
			create_tween().tween_callback(_recruit.join_boots).set_delay(0.25)
		2:
			_land(_recruit.vest, Vector2(-335, -60), -0.5)
		3:
			_land(_recruit.helmet, Vector2(-80, -256), 0.0)
			create_tween().tween_callback(_recruit.wear_helmet).set_delay(0.18)
		4:
			_land(_recruit.goggles, Vector2(284, -50), 0.16)
		5:
			_land(_recruit.equip(), Vector2(765, -132), -0.42)
		6:
			_recruit.aim_at(_recruit.to_global(Vector2(1100, -180)))
			var pose := create_tween()
			pose.tween_property(figure, "scale", Vector2(1.08, 0.89), 0.065)
			pose.tween_property(figure, "scale", Vector2(0.96, 1.05), 0.10)
			pose.tween_property(figure, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	var hits := [Vector2(-67, 185), Vector2(70, 193), Vector2(-45, 80),
			Vector2(-84, -28), Vector2(54, 8), Vector2(110, 63), Vector2(-102, 24)]
	for i in 3:
		_spark(hits[step], i, 0.14)


func _land(part: Node2D, offset: Vector2, tilt: float, delay := 0.0) -> void:
	var target := part.position
	var angle := part.rotation
	part.position += offset
	part.rotation += tilt
	part.modulate.a = 0.0
	part.show()
	var tween := create_tween().set_parallel()
	tween.tween_property(part, "modulate:a", 1.0, 0.07).set_delay(delay)
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(part, "position", target, 0.21).set_delay(delay)
	tween.tween_property(part, "rotation", angle, 0.21).set_delay(delay)


func _spark(at: Vector2, index: int, delay: float) -> void:
	var spark := Polygon2D.new()
	spark.polygon = PackedVector2Array([
		Vector2(0, -11), Vector2(2, -2), Vector2(8, 0), Vector2(2, 2),
		Vector2(0, 11), Vector2(-2, 2), Vector2(-8, 0), Vector2(-2, -2)])
	spark.color = UiKit.GOLD if index == 1 else Color("fff7db")
	spark.position = at
	spark.scale = Vector2.ZERO
	stage.add_child(spark)
	var ray := Vector2(signf(at.x), 0).rotated((index - 1) * 0.92)
	var tween := create_tween().set_parallel()
	tween.tween_property(spark, "position", at + ray * 42, 0.27).set_delay(delay)
	tween.tween_property(spark, "scale", Vector2.ONE, 0.08).set_delay(delay)
	tween.tween_property(spark, "scale", Vector2.ZERO, 0.19).set_delay(delay + 0.08)
	tween.chain().tween_callback(spark.queue_free)


func _input(event: InputEvent) -> void:
	if _menu and event.is_pressed() and not event.is_echo() and (event is InputEventKey
			or event is InputEventMouseButton or event is InputEventScreenTouch
			or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _leaving:
		return
	_leaving = true
	_reveal.kill()
	set_process(false)
	Audio.music(&"menu", 0.8)
	# Sin pantallazo negro: se congela el último fotograma de la intro en una capa por encima de todo,
	# se cambia al menú debajo y la capa se desvanece cuando el menú ya ha dibujado su fondo.
	var tree := get_tree()
	var still := ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	var cover := CanvasLayer.new()
	cover.layer = 120
	var rect := TextureRect.new()
	rect.texture = still
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(rect)
	tree.root.add_child(cover)
	tree.change_scene_to_packed(_menu)
	var fade := cover.create_tween()
	fade.tween_interval(0.12)
	fade.tween_property(rect, "modulate:a", 0.0, 0.35)
	fade.tween_callback(cover.queue_free)


class Recruit extends TroopRig:
	const HEIGHT := 319.0
	const HELMETS := ["soldado", "medico", "mecanico", "vigia"]
	var card := UnitFactory.make_recruit(null, false, true)
	var helmet_style: String = HELMETS.pick_random()
	var boots: Array[Sprite2D] = []
	var vest := Sprite2D.new()
	var helmet := Node2D.new()
	var goggles := Goggles.new()

	func prepare() -> void:
		hide()
		configure(HEIGHT, false, false, card.appearance_id(), "", card.is_female)
		position.y = -FEET_Y * scale.y
		_hold = FIST_FRONT
		for leg in [_leg_back, _leg_front]:
			_split_boot(leg)
		# Icono de intendencia enderezado, debajo del pañuelo y de los brazos.
		vest.texture = preload("res://Scripts/UI/supply_art.gd").icon("chaleco_tactico")
		vest.rotation_degrees = -13
		vest.position = Vector2(14, 43)
		vest.scale = Vector2(0.93, 0.80)
		vest.hide()
		_body.add_child(vest)
		_body.move_child(vest, 0)
		# El vestuario dibuja casco y cara juntos. Recortar el mismo dibujo
		# durante la caída y dejar el casco normal del rig al encajar.
		var clip := Control.new()
		clip.size = Vector2(543, 221)
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cap := Wardrobe.new()
		cap.style = helmet_style
		cap.base = _outfit.base
		cap.trim = _outfit.trim
		clip.add_child(cap)
		helmet.add_child(clip)
		helmet.hide()
		_outfit.add_child(helmet)
		goggles.hide()
		_outfit.add_child(goggles)

	func _split_boot(leg: Sprite2D) -> void:
		# La pernera y la bota comparten textura, material y pivote de cadera.
		var dims := leg.texture.get_size()
		var cut := 609.0
		var boot := Sprite2D.new()
		boot.texture = leg.texture
		boot.material = leg.material
		boot.centered = false
		boot.region_enabled = true
		boot.region_rect = Rect2(0, cut, dims.x, dims.y - cut)
		boot.position = leg.offset - dims / 2 + Vector2(0, cut)
		boot.hide()
		leg.add_child(boot)
		boots.append(boot)
		leg.region_enabled = true
		leg.region_rect = Rect2(0, 0, dims.x, cut)
		leg.offset.y -= (dims.y - cut) / 2

	func join_boots() -> void:
		# Volver a la textura entera para evitar una costura al escalar la figura.
		for leg: Sprite2D in [_leg_back, _leg_front]:
			leg.region_enabled = false
			leg.offset = -leg.position * DOWN
		for boot in boots:
			boot.queue_free()
		boots.clear()

	func wear_helmet() -> void:
		helmet.hide()
		configure(HEIGHT, false, false, card.appearance_id(), helmet_style, card.is_female)

	func equip() -> Sprite2D:
		set_weapon(card.get_weapon())
		return _weapon


class Goggles extends Node2D:
	func _draw() -> void:
		var ink := UiKit.INK
		draw_line(Vector2(239, 251), Vector2(320, 260), ink, 26, true)
		draw_line(Vector2(244, 249), Vector2(320, 258), UiKit.PANEL_2, 10, true)
		var lens := PackedVector2Array([Vector2(291, 230), Vector2(392, 238),
				Vector2(398, 258), Vector2(383, 291), Vector2(318, 296),
				Vector2(293, 281), Vector2(285, 248)])
		draw_colored_polygon(lens, Color("24cde981"))
		lens.append(lens[0])
		draw_polyline(lens, ink, 11.0, true)
		draw_line(Vector2(304, 267), Vector2(320, 245), Color.WHITE, 8, true)
		draw_line(Vector2(367, 279), Vector2(383, 254), Color("baf9ff"), 5, true)
