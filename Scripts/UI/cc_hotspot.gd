class_name CCHotspot
extends TextureButton
## Objeto clicable del Centro de mando. Solo responde sobre su silueta (máscara por alfa).
## Al pasar el ratón, tener el foco o tocarlo crece un poco y se le enciende el contorno; al pulsarlo se hunde
## y rebota. Lo que se mueve es `art`: la zona de clic se queda quieta y el borde no parpadea.

signal activated

const OUTLINE_SHADER := preload("res://Assets/Shaders/hover_outline.gdshader")
const LIFE_SHADER := preload("res://Assets/Shaders/cc_life_glow.gdshader")
const ALPHA_THRESHOLD := 0.5
const GROW := 0.026
const SINK := 0.035

var glow_color := Color(0.36, 0.95, 1.0)
## Dibujo del objeto: imagen fija, parte viva y lo que se le añada.
var art: Control
var body: TextureRect
var life: CCLife
var _glow := 0.0
var _lift := 0.0
var _sink := 0.0
var _tween: Tween
var _press_tween: Tween
var _shake: Tween
var _t := 0.0
## Pulso suave para llamar la atención (p. ej. especialidades listas para desbloquear en el terminal).
var attention := false:
	set(v):
		attention = v
		if life:
			life.attention = v
		if not v and not _wanted():
			_apply_glow(0.0)


func setup(tex: Texture2D, color: Color, live: CCLife = null) -> void:
	glow_color = color
	size = tex.get_size() / CCLife.TEXTURE_SCALE
	custom_minimum_size = size
	var img := tex.get_image()
	if img:
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.resize(roundi(size.x), roundi(size.y), Image.INTERPOLATE_BILINEAR)
		var bm := BitMap.new()
		bm.create_from_image_alpha(img, ALPHA_THRESHOLD)
		if live:
			for part in live.silhouette():
				bm.set_bit_rect(Rect2i(part).intersection(Rect2i(Vector2i.ZERO, bm.get_size())), true)
		texture_click_mask = bm
	art = Control.new()
	art.name = "Art"
	art.size = size
	art.pivot_offset = Vector2(size.x * 0.5, size.y * 0.86)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	body = picture(tex)
	body.name = "Body"
	var mat := ShaderMaterial.new()
	mat.shader = OUTLINE_SHADER
	mat.set_shader_parameter("glow", 0.0)
	body.material = mat
	life = live
	if life:
		var lit := ShaderMaterial.new()
		lit.shader = LIFE_SHADER
		lit.set_shader_parameter("glow", 0.0)
		life.material = lit
		life.name = "Life"
		life.size = size
		art.add_child(life)
	set_glow_color(color)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_refresh_hover)
	mouse_exited.connect(_refresh_hover)
	focus_entered.connect(_refresh_hover)
	focus_exited.connect(_refresh_hover)
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	pressed.connect(_on_pressed)
	UiKit.bind_button_sfx(self)


## Añade una imagen del tamaño del objeto a su dibujo.
func picture(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(r)
	return r


func set_glow_color(color: Color) -> void:
	glow_color = color
	_shade("glow_color", color)


## La imagen fija y la parte viva se aclaran a la vez.
func _shade(parameter: StringName, value: Variant) -> void:
	(body.material as ShaderMaterial).set_shader_parameter(parameter, value)
	if life:
		(life.material as ShaderMaterial).set_shader_parameter(parameter, value)


## El foco que deja un clic no cuenta: al apartar el ratón, el objeto se apaga. El del teclado, sí.
func _wanted() -> bool:
	return is_hovered() or (has_focus(true) and not UiKit.is_touch())


func _refresh_hover() -> void:
	set_glow(1.0 if _wanted() else 0.0)


func _on_down() -> void:
	set_glow(1.0, 0.05)
	_move_press(1.0, 0.07, Tween.TRANS_QUAD)


func _on_up() -> void:
	_move_press(0.0, 0.42, Tween.TRANS_BACK)


func _on_pressed() -> void:
	if life:
		life.kick = 1.0
	# En táctil no hay ratón encima: un destello confirma el toque.
	if not _wanted():
		set_glow(1.0, 0.05)
		get_tree().create_timer(0.25).timeout.connect(_refresh_hover)
	activated.emit()


## El objeto dice que no: se sacude y su parte viva lo muestra.
func refuse() -> void:
	if life:
		life.deny = 1.0
	if _shake and _shake.is_valid():
		_shake.kill()
	_shake = create_tween()
	for x: float in [-7.0, 6.0, -4.0, 2.0, 0.0]:
		_shake.tween_property(art, "position:x", x, 0.05).set_trans(Tween.TRANS_SINE)


## true si un punto (coordenadas locales) cae sobre la silueta (lo mismo que usa el clic).
func hits(local: Vector2) -> bool:
	var bm := texture_click_mask
	if bm == null:
		return Rect2(Vector2.ZERO, size).has_point(local)
	var p := Vector2i(local)
	var bs := bm.get_size()
	return p.x >= 0 and p.y >= 0 and p.x < bs.x and p.y < bs.y and bm.get_bitv(p)


func _process(delta: float) -> void:
	if not attention or _wanted() or (_tween and _tween.is_running()):
		return
	_t += delta
	_apply_glow(0.25 + 0.35 * (0.5 + 0.5 * sin(_t * 3.5)))


func set_glow(target: float, time: float = 0.16) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_method(_apply_glow, _glow, target, time)
	_tween.tween_method(_apply_lift, _lift, target, time * 1.7).set_trans(Tween.TRANS_BACK if target > 0.0 else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _move_press(target: float, time: float, curve: Tween.TransitionType) -> void:
	if _press_tween and _press_tween.is_valid():
		_press_tween.kill()
	_press_tween = create_tween()
	_press_tween.tween_method(_apply_sink, _sink, target, time).set_trans(curve).set_ease(Tween.EASE_OUT)


func _apply_glow(v: float) -> void:
	_glow = v
	_shade("glow", clampf(v, 0.0, 1.0))


func _apply_lift(v: float) -> void:
	_lift = v
	if life:
		life.hover = clampf(v, 0.0, 1.0)
	_pose()


func _apply_sink(v: float) -> void:
	_sink = v
	_pose()


func _pose() -> void:
	art.scale = Vector2.ONE * (1.0 + GROW * _lift) * Vector2(1.0 - SINK * 0.35 * _sink, 1.0 - SINK * _sink)
