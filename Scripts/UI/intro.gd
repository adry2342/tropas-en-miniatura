extends Control
## El paisaje, la tipografía y el recluta son los del juego. Solo el montaje es de la intro.

const MENU := "res://Scenes/UI/main_menu.tscn"
const SEEN := &"tropas_intro_seen"
const DURATION := 2.55
const CUES := [0.12, 0.45, 0.78, 1.11, 1.44, 1.77, 2.10]

var _recruit: Recruit
var _menu: PackedScene
var _loaded := 0.0
var _time := 0.0
var _cue := 0
var _reveal: Tween
var _light := ShaderMaterial.new()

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
	Audio.music(&"intro", 0.25)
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
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_make_light()
	stage.draw.connect(_draw_stage)
	_reveal = create_tween().set_parallel()
	_reveal.tween_property(logo, "modulate:a", 0.0, 0.17)
	_reveal.tween_property(logo, "scale", logo.scale * 0.72, 0.19)
	_reveal.tween_property(shade, "modulate:a", 0.28, 0.38)
	_reveal.tween_property(stage, "modulate:a", 1.0, 0.22).set_delay(0.10)
	_reveal.tween_property($Stage/Title, "scale", Vector2.ONE, 0.42).from(
			Vector2.ONE * 0.72).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _exit_tree() -> void:
	# Al cerrar la ventana en mitad del montaje aún puede haber un hilo leyendo
	# la escena del menú. Recogerlo antes de que Godot desmonte las cachés.
	if not _menu and ResourceLoader.load_threaded_get_status(MENU) in [
			ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
		_menu = ResourceLoader.load_threaded_get(MENU) as PackedScene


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


func _make_light() -> void:
	var rays := ColorRect.new()
	rays.size = Vector2(747,580)
	rays.position = Vector2(-380,-236)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.show_behind_parent = true
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float time = 0.0;
void fragment() {
	vec2 p = (UV - vec2(.5,.5)) * vec2(1.29,1.);
	float d = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	float spokes = smoothstep(.62, .68, sin(15. * angle + time * 1.24));
	float halo = 1. - smoothstep(.07, .50, d);
	float gather = smoothstep(.09,.6,time) + .72 * smoothstep(2.07,2.38,time);
	float rim = 1. - smoothstep(.002,.006,abs(d - .32));
	COLOR = vec4(1.,.88,.54, (.29 + spokes*.23 + .20*rim) * halo * gather);
}
"""
	_light.shader = shader
	rays.material = _light
	stage.add_child(rays)
	stage.move_child(rays,0)


func _draw_stage() -> void:
	# La peana usa el mismo lenguaje visual que el equipamiento de la tropa.
	var plate := preload("res://Scripts/Troops/figurine_art.gd").texture(
			"introBase", Rect2i(-330, -69, 660, 192), """
<ellipse rx="323" ry="64" cy="50" fill="#12172d" opacity=".34" stroke="none"/>
<path d="M-279 0V37C-279 122 279 122 279 37V0Z" fill="#253b50"/>
<path d="M-251 32L-251 54M-212 45L-212 70M-170 57V81M170 57V81M212 45V70M251 32V54" stroke="#548ba0"/>
<ellipse rx="279" ry="61" fill="#6a9dae"/>
<ellipse rx="245" ry="46" fill="#345168" stroke="#9be5e1" stroke-width="8"/>
<path fill="none" stroke="#83afba" stroke-width="5" d="M-225 3Q-224 -28 -52 -35M-220 14L-180 25M176 26L220 12"/>
<ellipse rx="177" ry="28" fill="#183044" stroke="none" opacity=".66"/>
<path fill="#fff3b1" stroke="none" d="M-147 47L-132 49L-137 57L-152 55ZM147 47L132 49L137 57L152 55Z"/>
<path fill="#d09c4d" d="M-81 53H81L67 93H-67Z"/>
<path fill="#ffdb6a" d="M0 39L10 60L34 64L17 80L20 102L0 92L-20 102L-17 80L-34 64L-10 60Z" stroke-width="7"/>
<path stroke="#64f8db" d="M94 77L127 73M-94 77L-127 73" stroke-width="10"/>
""")
	stage.draw_texture_rect(plate, Rect2(-165, 177, 330, 96), false)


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
	## Cada tramo de carga permite colocar una pieza. La pose final espera al menú.
	## Limitar el avance evita encadenar varias piezas de golpe tras un tirón.
	var limit := DURATION if _menu else lerpf(CUES[0], CUES[-1] - 0.01, _loaded)
	_time = minf(limit, _time + minf(delta, 0.08))
	if _cue < CUES.size() and _time >= CUES[_cue]:
		_assemble(_cue)
		_cue += 1
	_light.set_shader_parameter("time", _time)
	_recruit.animate(delta, false, 0.0, false)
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
			_land(figure, Vector2(0, -42), -0.035)
		1:
			_land(_recruit.boots[0], Vector2(-175, 20), -0.14)
			var pair := _land(_recruit.boots[1], Vector2(175, 20), 0.14, 0.04)
			pair.chain().tween_callback(_recruit.join_boots)
		2:
			_land(_recruit.vest, Vector2(-330, -90), -0.32)
		3:
			_recruit._outfit.tuck_hair(.165)
			_land(_recruit.helmet, Vector2(25, -183), 0.08)
		4:
			_land(_recruit.goggles, Vector2(295, -24), 0.13)
		5:
			# Toda el arma, incluidas las dos manos, sigue la pose de desenfunde.
			_recruit.swap_weapon(_recruit.card.get_weapon())
		6:
			_recruit.aim_at(_recruit.to_global(Vector2(1600, -80)))
			var pose := create_tween()
			pose.tween_property(figure, "scale", Vector2(1.04, 0.95), 0.07)
			pose.tween_property(figure, "scale", Vector2(0.98, 1.03), 0.09)
			pose.tween_property(figure, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)
	if step in [0,1,3]:
		# La peana se queda fija. El peso de la pieza se absorbe sobre las suelas.
		var settle := create_tween()
		settle.tween_interval(.16)
		settle.tween_property(figure, "scale", Vector2(1.019,.972), .046)
		settle.tween_property(figure, "scale", Vector2.ONE, .12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if step == 6:
		_recruit.polish()
		for i in 3:
			_spark(Vector2(102,-24), i, .24)
	var hits := [Vector2(-67, 195), Vector2(70, 193), Vector2(-50, 80),
			Vector2(-100, -43), Vector2(65, 12), Vector2(91, 74), Vector2(-108, -52)]
	for i in 3:
		_spark(hits[step], i, 0.17)


func _land(part: Node2D, offset: Vector2, tilt: float, delay := 0.0) -> Tween:
	var target := part.position
	var angle := part.rotation
	part.position += offset
	part.rotation += tilt
	part.modulate.a = 0.0
	part.show()
	var tween := create_tween().set_parallel()
	tween.tween_property(part, "modulate:a", 1.0, 0.07).set_delay(delay)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(part, "position", target, 0.21).set_delay(delay)
	tween.tween_property(part, "rotation", angle, 0.21).set_delay(delay)
	return tween


func _spark(at: Vector2, index: int, delay: float) -> void:
	var spark := Polygon2D.new()
	spark.polygon = PackedVector2Array([
		Vector2(0, -11), Vector2(2, -2), Vector2(8, 0), Vector2(2, 2),
		Vector2(0, 11), Vector2(-2, 2), Vector2(-8, 0), Vector2(-2, -2)])
	spark.antialiased = true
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


func _finish() -> void:
	_reveal.kill()
	set_process(false)
	Audio.music(&"menu", 0.8)
	# Sin pantallazo negro: se congela el último fotograma de la intro en una capa por encima de todo,
	# se cambia al menú debajo y la capa se desvanece cuando el menú ya ha dibujado su fondo.
	var tree := get_tree()
	if DisplayServer.get_name() == "headless":
		tree.change_scene_to_packed(_menu)
		return
	var frame := get_viewport().get_texture().get_image()
	frame.convert(Image.FORMAT_RGBA8)
	var still := ImageTexture.create_from_image(frame)
	var cover := CanvasLayer.new()
	cover.layer = 120
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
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
	const Art := preload("res://Scripts/Troops/figurine_art.gd")
	const HEIGHT := 340.0
	const HELMETS := ["soldado", "medico", "mecanico", "vigia"]
	var card := UnitFactory.make_recruit(null, false, true)
	var helmet_style: String = HELMETS.pick_random()
	var boots: Array[Sprite2D] = []
	var shoes: Array[Sprite2D] = []
	var vest: Sprite2D
	var helmet: Sprite2D
	var goggles: Sprite2D

	func prepare() -> void:
		hide()
		configure(HEIGHT, false, false, card.appearance_id(), "", card.is_female)
		position.y = -FEET_Y * scale.y
		_hold = FIST_FRONT
		for leg in [_leg_back, _leg_front]:
			_prepare_boot(leg.boot)
		# La hebilla y el cuello quedan fuera del chaleco. El chaleco sigue al
		# torso, las gafas y el casco siguen la cabeza, también al respirar.
		vest = Art.layer("introVest", Rect2i(177, 332, 209, 137), """
<path d="M202 357L235 343L298 392L342 349L363 360L352 388L374 408L370 453Q275 467 199 452L193 407L215 387Z" fill="#3c5956"/>
<path d="M219 354L264 388M347 363L326 390" stroke="#82a677" stroke-width="10"/>
<path d="M299 397V456" fill="none" stroke="#27383b"/>
<path d="M241 397H282V444H241ZM312 399H357V443H312Z" fill="#658963" stroke-width="7"/>
<path d="M244 407L260 416L280 407M315 409L334 418L355 409" fill="none" stroke-width="5"/>
<path d="M254 417H267M327 417H340" stroke="#ffd574" stroke-width="8"/>
""")
		vest.position -= Vector2(271.5, 362)
		vest.hide()
		_body.add_child(vest)
		_body.move_child(vest, 0)
		helmet = _outfit.headgear(helmet_style)
		helmet.hide()
		_outfit.add_child(helmet)
		goggles = Art.layer("introGoggles", Rect2i(225, 210, 192, 106), """
<path d="M237 254L309 260" stroke-width="22"/>
<path d="M237 253L309 259" stroke="#577799" stroke-width="9"/>
<path d="M292 234Q336 219 395 233Q413 244 391 286Q371 308 314 297Q283 290 292 234Z" fill="#28c4e6" fill-opacity=".29" stroke-width="10"/>
<path d="M301 245Q340 232 389 241M306 278L319 259M368 287L389 256" stroke="#daffff" stroke-width="6" fill="none"/>
<rect x="270" y="243" width="23" height="27" rx="5" fill="#e1ae48" stroke-width="6"/>
""")
		goggles.hide()
		_outfit.add_child(goggles)

	func _prepare_boot(boot: Sprite2D) -> void:
		# Se anima un hijo en el espacio del tobillo. La cinemática mantiene el
		# control del pie sin que un tween le sobrescriba la posición.
		boot.self_modulate.a = 0
		var shoe := Art.layer("introShoe", Rect2i(-52, -32, 123, 94), """
<path d="M-33 -15H27L35 11Q62 20 60 49H-39Z" fill="#a68864"/>
<path d="M-39 36H58" stroke="#594438" stroke-width="7"/>
""")
		boot.add_child(shoe)
		shoes.append(shoe)
		var incoming := Sprite2D.new()
		incoming.texture = boot.texture
		incoming.centered = false
		incoming.offset = boot.offset
		incoming.hide()
		boot.add_child(incoming)
		boots.append(incoming)

	func join_boots() -> void:
		for i in boots.size():
			boots[i].get_parent().self_modulate.a = 1.0
			boots[i].queue_free()
			shoes[i].queue_free()
		boots.clear()
		shoes.clear()

	func polish() -> void:
		var glint := Art.layer("lensGlint", Rect2i(-35,-35,70,70), """
<path stroke="none" fill="#ffffec" d="M0 -33L5 -7L30 0L6 5L0 33L-5 5L-29 0L-5 -7Z"/>
""")
		glint.position = Vector2(376,244)
		glint.centered = true
		glint.scale = Vector2.ZERO
		goggles.add_child(glint)
		var sheen := create_tween().set_parallel()
		sheen.tween_property(glint, "scale", Vector2.ONE, .12)
		sheen.tween_property(glint, "rotation", PI / 2, .27)
		sheen.chain().tween_property(glint, "scale", Vector2.ZERO, .08)
