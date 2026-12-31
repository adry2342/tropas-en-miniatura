class_name UiKit
extends RefCounted
## Utilidades visuales comunes de la interfaz (colores, estilos y fichas de tropa).

const DEFAULT_SPRITE: Texture2D = preload("res://Assets/Sprites/sprite-personaje-basico.png")

const RARITY_COLORS: Array[Color] = [
	Color(0.82, 0.85, 0.9),  # Común
	Color(0.35, 0.65, 1.0),  # Rara
	Color(0.75, 0.45, 1.0),  # Épica
	Color(1.0, 0.78, 0.2),   # Legendaria
]
const RARITY_NAMES: Array[String] = ["Común", "Rara", "Épica", "Legendaria"]

const TOUCH_MIN_PX := 46.0
const TOUCH_MIN_FONT := 12
const TOUCH_TAP_TOLERANCE := 14.0

## Paleta de la interfaz
const BG := Color("16243d")
const PANEL := Color("233b59")
const PANEL_2 := Color("345476")
const BORDER := Color("648cb0")
const INK := Color("10192e")
static var faces := {}
static var _icons := {}

static func face(display := false) -> Font:
	if not faces.has(display):
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["Showcard Gothic","Berlin Sans FB Demi","Arial Black","DejaVu Sans"] if display else ["Arial Rounded MT Bold","Trebuchet MS","DejaVu Sans"])
		font.font_weight = 900 if display else 700
		var thick := FontVariation.new()
		thick.base_font = font
		thick.variation_embolden = 0.45 if display else 0.12
		faces[display] = thick
	return faces[display]


static func pop(node: Control) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	await node.get_tree().process_frame
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2.ONE * 0.78
	node.create_tween().tween_property(node,"scale",Vector2.ONE,0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

const TEXT := Color(0.93, 0.94, 0.96)
const MUTED := Color(0.62, 0.66, 0.74)
const GOLD := Color(1.0, 0.82, 0.25)
const HEALTH := Color(0.42, 0.9, 0.5)
const DAMAGE := Color(1.0, 0.5, 0.35)
const RECRUIT := Color(0.82, 0.84, 0.88)
const UP := Color(0.45, 0.95, 0.5)
const DOWN := Color(1.0, 0.45, 0.4)

## Tipos de oferta de subida de nivel: etiqueta, color y aclaración.
const OFFER_TYPES := {
	"specialty": {"label": "ESPECIALIDAD", "color": Color(0.66, 0.4, 1.0), "hint": "Define su rol"},
	"skill": {"label": "HABILIDAD", "color": Color(0.3, 0.6, 1.0), "hint": "No ocupa hueco"},
	"item": {"label": "OBJETO", "color": Color(1.0, 0.58, 0.18), "hint": "Ocupa 1 hueco"},
	"weapon": {"label": "ARMA", "color": Color(0.95, 0.28, 0.28), "hint": "Se añade al arsenal"},
	"training": {"label": "ENTRENAMIENTO", "color": Color(0.2, 0.78, 0.62), "hint": "Acumulable"},
}


## Emojis que la fuente actual no dibuja (salen como "caja") → equivalente que sí se ve.
const EMOJI_FALLBACK := {"🪖": "🎖️", "⛓️": "🔗", "⛓": "🔗", "🥷": "🗡️"}


static func emo(e: String) -> String:
	return EMOJI_FALLBACK.get(e, e)


static func rarity_color(r: int) -> Color:
	return RARITY_COLORS[clampi(r, 0, RARITY_COLORS.size() - 1)]


static func rarity_name(r: int) -> String:
	return RARITY_NAMES[clampi(r, 0, RARITY_NAMES.size() - 1)]


static func style(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 8, border_w: int = 0, pad: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	if border_w > 0 and radius >= 6 and bg.a > 0.5:
		sb.set_corner_radius_all(radius + 4)
		sb.shadow_color = Color(INK, 0.8)
		sb.shadow_offset = Vector2(0, 3)
		sb.shadow_size = 1
		sb.border_width_bottom = border_w + 2
	sb.anti_aliasing = true
	return sb


static func panel(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 8, border_w: int = 0, pad: float = 10.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(bg, border, radius, border_w, pad))
	return p


static func label(text: String, size: int = 14, color: Color = TEXT) -> Label:
	size = min_font(size)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", face(size >= 24))
	if size >= 17:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", 6 if size >= 24 else 3)
		l.add_theme_color_override("font_shadow_color", INK)
		l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Rótulos que salen al dejar el ratón quieto: tarjeta azul con borde dorado, en todo el juego.
static func style_tooltips() -> void:
	var theme := ThemeDB.get_default_theme()
	var card := style(BG, GOLD, 8, 2, 9)
	card.content_margin_left = 13
	card.content_margin_right = 13
	theme.set_stylebox("panel", "TooltipPanel", card)
	theme.set_font("font", "TooltipLabel", face())
	theme.set_font_size("font_size", "TooltipLabel", 14)
	theme.set_color("font_color", "TooltipLabel", TEXT)


## Icono (textura) de tamaño fijo, centrado y sin recibir ratón.
static func icon_rect(tex: Texture2D, px: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Fila "icono + texto" (para el nombre de un arma). La etiqueta queda en meta "label".
static func icon_label(tex: Texture2D, text: String, size: int = 14, color: Color = TEXT, center: bool = false) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		h.alignment = BoxContainer.ALIGNMENT_CENTER
	if tex:
		h.add_child(icon_rect(tex, size * 1.7))
	var l := label(text, size, color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	h.set_meta("label", l)
	return h


static func wrap_label(text: String, size: int = 13, color: Color = MUTED, min_w: float = 0.0) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if min_w > 0.0:
		l.custom_minimum_size.x = min_w
	return l


## Aplica estilos normal/hover/pressed/disabled a un botón.
static func style_button(btn: Button, bg: Color, border: Color, font_color: Color = TEXT, radius: int = 6, pad: float = 6.0) -> void:
	btn.add_theme_font_override("font", face(btn.get_theme_font_size("font_size") >= 20))
	btn.add_theme_color_override("font_outline_color", INK)
	btn.add_theme_constant_override("outline_size", 4)
	bg = bg.lerp(border, 0.27)
	bg.a = 1
	var normal := style(bg, border, radius, 2, pad)
	var hover := style(bg.lightened(0.12), border.lightened(0.25), radius, 2, pad)
	var pressed := style(bg.darkened(0.15), border, radius, 2, pad)
	var disabled := style(Color(bg.r, bg.g, bg.b, bg.a * 0.45).darkened(0.3), Color(border, 0.3), radius, 1, pad)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color(GOLD, 0.95)
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(radius + 4 if radius >= 6 else radius + 2)
	focus.set_expand_margin_all(2.0)
	focus.anti_aliasing = true
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_color_override("font_color", font_color)
	btn.add_theme_color_override("font_hover_color", font_color.lightened(0.2))
	btn.add_theme_color_override("font_pressed_color", font_color)
	btn.add_theme_color_override("font_disabled_color", Color(font_color, 0.4))
	bind_button_sfx(btn)


## Engancha sonidos de clic y hover suave a cualquier botón (idempotente).
static func bind_button_sfx(btn: BaseButton, hover_db: float = -4.0, click_sfx: StringName = &"ui_click") -> void:
	if btn == null or btn.has_meta(&"_ui_sfx_bound"):
		return
	btn.set_meta(&"_ui_sfx_bound", true)
	if click_sfx != &"":
		btn.pressed.connect(func() -> void:
			if btn.disabled:
				return
			_play(click_sfx))
	if not is_touch():
		btn.mouse_entered.connect(func() -> void:
			if btn.disabled:
				return
			_play(&"ui_hover", hover_db))


## Desde la raíz y no desde el botón: si acaba de cambiar de pantalla, el botón ya no está en ella.
static func _play(sound: StringName, volume_db: float = 0.0) -> void:
	var audio: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Audio")
	if audio:
		audio.sfx(sound, volume_db)


## Reproduce ui_error si el jugador pulsa un botón deshabilitado (p. ej. sin monedas o sin PM).
static func bind_disabled_error_sfx(btn: BaseButton) -> void:
	if btn == null or btn.has_meta(&"_ui_err_sfx_bound"):
		return
	btn.set_meta(&"_ui_err_sfx_bound", true)
	btn.gui_input.connect(func(event: InputEvent) -> void:
		if not btn.disabled:
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_play(&"ui_error"))


## true en móvil o cuando el dispositivo tiene pantalla táctil.
static func is_touch() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


## Tamaño de fuente mínimo legible en móvil (sin cambios en PC).
static func min_font(size: int) -> int:
	return maxi(size, TOUCH_MIN_FONT) if is_touch() else size


## Garantiza un tamaño mínimo pulsable en pantalla táctil (sin cambios en PC).
static func touch_size(ctrl: Control, min_w: float = TOUCH_MIN_PX, min_h: float = TOUCH_MIN_PX) -> void:
	if not is_touch() or ctrl == null:
		return
	if min_w > 0.0:
		ctrl.custom_minimum_size.x = maxf(ctrl.custom_minimum_size.x, min_w)
	if min_h > 0.0:
		ctrl.custom_minimum_size.y = maxf(ctrl.custom_minimum_size.y, min_h)


## Lista desplegable con los colores del panel: fondo azul, opción resaltada y marca dorada en la elegida.
static func style_dropdown(opt: OptionButton) -> void:
	var popup := opt.get_popup()
	popup.transparent_bg = true # deja ver las esquinas redondeadas
	var box := style(PANEL, BORDER, 10, 2, 8)
	box.shadow_color = Color(INK, 0.7)
	box.shadow_size = 6
	popup.add_theme_stylebox_override("panel", box)
	var hover := style(PANEL_2.lerp(BORDER, 0.35), GOLD, 7, 0, 0)
	hover.border_width_left = 4
	hover.corner_radius_top_left = 2
	hover.corner_radius_bottom_left = 2
	popup.add_theme_stylebox_override("hover", hover)
	popup.add_theme_font_override("font", face())
	popup.add_theme_font_size_override("font_size", 16)
	popup.add_theme_color_override("font_color", TEXT)
	popup.add_theme_color_override("font_hover_color", Color.WHITE)
	popup.add_theme_color_override("font_disabled_color", Color(MUTED, 0.6))
	popup.add_theme_constant_override("v_separation", 8)
	popup.add_theme_constant_override("item_start_padding", 10)
	popup.add_theme_constant_override("item_end_padding", 12)
	popup.add_theme_constant_override("h_separation", 10)
	for state in ["radio_checked", "radio_checked_disabled"]:
		popup.add_theme_icon_override(state, _svg("check", '<path d="M3 9.5L7.5 14L15 4.5" fill="none" stroke="#ffd140" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>'))
	for state in ["radio_unchecked", "radio_unchecked_disabled"]:
		popup.add_theme_icon_override(state, _svg("empty", ""))
	opt.add_theme_icon_override("arrow", _svg("arrow", '<path d="M3.5 6.5L9 12L14.5 6.5" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'))
	opt.add_theme_constant_override("arrow_margin", 12)
	opt.add_theme_constant_override("modulate_arrow", 1) # se atenúa con el texto si está bloqueada
	for state in ["normal", "hover", "pressed", "disabled"]:
		opt.get_theme_stylebox(state).content_margin_left = 12


## Icono de 18 px dibujado por código (en caché).
static func _svg(id: String, body: String) -> Texture2D:
	if not _icons.has(id):
		var img := Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18">%s</svg>' % body)
		_icons[id] = ImageTexture.create_from_image(img)
	return _icons[id]


## Amplía las opciones desplegables de un OptionButton para tocarlas con comodidad en móvil.
static func touch_option(opt: OptionButton) -> void:
	if not is_touch() or opt == null:
		return
	touch_size(opt, 0.0, TOUCH_MIN_PX)
	var popup := opt.get_popup()
	if popup:
		popup.add_theme_font_size_override("font_size", 16)
		popup.add_theme_constant_override("v_separation", 10)


## En táctil, al tocar `ctrl` muestra su `tooltip_text` en una tarjeta flotante (sustituye al hover).
## Si `only_when_disabled` es true, solo se abre cuando `ctrl` es un botón deshabilitado.
static func bind_tap_tip(ctrl: Control, tip: String = "", only_when_disabled: bool = false) -> void:
	if ctrl == null:
		return
	if tip != "":
		ctrl.tooltip_text = tip
	if not is_touch():
		return
	if not (ctrl is BaseButton) and ctrl.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	ctrl.gui_input.connect(func(event: InputEvent) -> void:
		if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
			return
		if only_when_disabled and (not (ctrl is BaseButton) or not (ctrl as BaseButton).disabled):
			return
		if event.pressed:
			ctrl.set_meta("_tip_press_pos", event.global_position)
		elif ctrl.has_meta("_tip_press_pos"):
			var start: Vector2 = ctrl.get_meta("_tip_press_pos")
			ctrl.remove_meta("_tip_press_pos")
			if event.global_position.distance_to(start) <= TOUCH_TAP_TOLERANCE:
				var txt := ctrl.tooltip_text.strip_edges()
				if txt != "":
					show_tip_popup(ctrl, txt)
					ctrl.accept_event())


## Muestra una tarjeta flotante con `text` junto a `anchor`; tocar fuera o pulsar Esc la cierra.
static func show_tip_popup(anchor: Control, text: String) -> void:
	if anchor == null or not is_instance_valid(anchor) or not anchor.is_inside_tree():
		return
	var clean := text.strip_edges()
	if clean == "":
		return
	var tree := anchor.get_tree()
	if tree == null or tree.root == null:
		return
	var old := tree.root.get_node_or_null("UiKitTapTipLayer")
	if old:
		old.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "UiKitTapTipLayer"
	layer.layer = 60
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(layer)

	var dismiss := Control.new()
	dismiss.set_anchors_preset(Control.PRESET_FULL_RECT)
	dismiss.mouse_filter = Control.MOUSE_FILTER_STOP
	dismiss.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			layer.queue_free())
	layer.add_child(dismiss)

	var box := panel(Color(0.06, 0.08, 0.12, 0.97), Color(GOLD, 0.9), 10, 2, 12)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			layer.queue_free())
	var lbl := wrap_label(clean, 14, TEXT, 260.0)
	lbl.custom_minimum_size.x = minf(340.0, maxf(240.0, anchor.get_viewport_rect().size.x * 0.42))
	box.add_child(lbl)
	dismiss.add_child(box)

	# Al cerrar la ficha primero, Godot desconecta el receptor automáticamente.
	anchor.tree_exiting.connect(layer.queue_free, CONNECT_ONE_SHOT)

	var place := func() -> void:
		if not is_instance_valid(layer) or not is_instance_valid(box) or not is_instance_valid(anchor):
			return
		box.reset_size()
		var vp := anchor.get_viewport_rect().size
		var rect: Rect2 = anchor.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, anchor.size)
		var sz := box.get_combined_minimum_size()
		var x := clampf(rect.get_center().x - sz.x * 0.5, 10.0, maxf(10.0, vp.x - sz.x - 10.0))
		var y := rect.position.y - sz.y - 8.0
		if y < 10.0:
			y = rect.end.y + 8.0
		y = clampf(y, 10.0, maxf(10.0, vp.y - sz.y - 10.0))
		box.position = Vector2(x, y)
	place.call_deferred()


## Márgenes del área segura en coordenadas del viewport (notch y esquinas en móvil; 0 en PC).
static func safe_margins(vp: Viewport) -> Dictionary:
	var zero := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if vp == null or not OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
		return zero
	var win_size := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win_size.x <= 0 or win_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return zero
	var vp_size := vp.get_visible_rect().size
	# El combate va en 16:9 con franjas negras: lo que la cámara del móvil tapa de una franja no quita sitio al juego.
	var k := minf(float(win_size.x) / vp_size.x, float(win_size.y) / vp_size.y)
	var bars := (Vector2(win_size) - vp_size * k) / 2.0
	return {
		"left": maxf(0.0, (float(safe.position.x) - bars.x) / k),
		"top": maxf(0.0, (float(safe.position.y) - bars.y) / k),
		"right": maxf(0.0, (float(win_size.x - safe.end.x) - bars.x) / k),
		"bottom": maxf(0.0, (float(win_size.y - safe.end.y) - bars.y) / k),
	}


# Miniatura estática del mismo muñeco que se dibuja en el tablero.
static func mount_portrait(slot: TextureRect, card: TroopCard, height: float) -> void:
	var model := slot.get_node_or_null("PortraitRig") as TroopRig
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.clip_contents = true
	if not card or (card.specialty and card.specialty.texture):
		if model:
			model.hide()
		slot.texture = troop_texture(card) if card else null
		return
	slot.texture = null
	if model == null:
		model = TroopRig.new()
		model.name = "PortraitRig"
		model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		slot.add_child(model)
		slot.resized.connect(func(): model.position = slot.size * 0.5)
	model.show()
	model.position = slot.size * 0.5
	model.configure(height,card.is_enemy,card.is_boss,card.appearance_id(),
		card.specialty.id if card.specialty else "",card.is_female)
	model.set_equipment(card)
	model.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	model.animate(0.0,false,0.0,false)


static func troop_texture(card: TroopCard) -> Texture2D:
	if card and card.specialty and card.specialty.texture:
		return card.specialty.texture
	return DEFAULT_SPRITE


static func specialty_color(card: TroopCard) -> Color:
	return card.specialty.color if card and card.specialty else RECRUIT


static func specialty_text(card: TroopCard) -> String:
	if card and card.specialty:
		return card.specialty.display_name
	return "Recluta"


## Huecos de objeto ocupados: "●●○".
static func slots_text(card: TroopCard) -> String:
	var n: int = card.items.size() if card else 0
	var s := ""
	for i in TroopCard.MAX_ITEM_SLOTS:
		s += "●" if i < n else "○"
	return s


## Puntos de una estadística (fracción interna × 100): todas se muestran en puntos, nunca en %.
static func pct(v: float) -> String:
	return "%d" % roundi(v * 100.0)


static func health_text(s: Dictionary) -> String:
	return "%d" % roundi(s.max_health)


static func damage_text(s: Dictionary) -> String:
	return pct(s.damage_mult)


static func magazine_text(m: int) -> String:
	return "∞" if m <= 0 else str(m)


## Ficha "grande" de estadística (Vida / Daño).
static func stat_tile(title: String, value: String, color: Color, value_size: int = 26, min_w: float = 0.0) -> PanelContainer:
	var p := panel(Color(color.r * 0.18, color.g * 0.18, color.b * 0.18, 1.0), Color(color, 0.55), 8, 1, 8)
	p.custom_minimum_size.x = min_w
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var t := label(title, 12, Color(color, 0.85))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var val := label(value, value_size, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.name = "Value"
	v.add_child(val)
	return p


## Ficha de recluta (tienda y selección inicial). El VBox interior queda en meta "box"
## para que quien la usa añada su botón.
## show_weapon_stats = false → solo el nombre del arma (sin impacto/cadencia/alcance/precisión).
static func make_recruit_card(card: TroopCard, width: float = 230.0, show_weapon_stats: bool = true) -> PanelContainer:
	var s := TroopStats.compute(card)
	var w: WeaponData = s.weapon
	var root := panel(PANEL, BORDER, 10, 2, 12)
	root.custom_minimum_size = Vector2(width, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	root.add_child(box)
	root.set_meta("box", box)

	var portrait := panel(Color("5397aa"), Color(0, 0, 0, 0), 8, 0, 4)
	box.add_child(portrait)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(0, 92)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mount_portrait(icon,card,90.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.add_child(icon)
	var badge := icon_rect(w.get_icon(), 40)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait.add_child(badge)

	var name_l := label(card.unit_name, 20, TEXT)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.name = "NameLabel"
	box.add_child(name_l)
	var badge_tex := preload("res://Scripts/UI/supply_art.gd").for_entry(card.specialty)
	var sub := icon_label(badge_tex, "%s · Nv. %d" % [specialty_text(card), card.level], 12, specialty_color(card), true)
	box.add_child(sub)

	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 6)
	box.add_child(tiles)
	var th := stat_tile("VIDA", health_text(s), HEALTH, 22)
	th.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tiles.add_child(th)
	var td := stat_tile("DAÑO", damage_text(s), DAMAGE, 22)
	td.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tiles.add_child(td)

	var wbox := panel(Color(0.09, 0.1, 0.13), Color(0, 0, 0, 0), 6, 0, 8)
	box.add_child(wbox)
	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 1)
	wbox.add_child(wv)
	var wn := icon_label(w.get_icon(), w.display_name, 14, rarity_color(w.rarity))
	wv.add_child(wn)
	if show_weapon_stats:
		var golpe := "%d" % roundi(s.hit_damage) if s.pellets <= 1 else "%d×%d" % [s.pellets, roundi(s.hit_damage)]
		wv.add_child(label("Impacto %s · %.1f disp/s" % [golpe, s.fire_rate], 11, MUTED))
		wv.add_child(label("Alcance %d · Precisión %s" % [roundi(s.attack_range), pct(s.accuracy)], 11, MUTED))
	else:
		wv.add_child(label(w.get_family_name(), 11, MUTED))
	if show_weapon_stats or not card.items.is_empty() or card.ammo or card.specialty:
		box.add_child(recruit_extras_box(card))
	return root


## Lo que el recluta trae de serie: su objeto (o "Sin objeto") y, si viene ya especializado, la especialidad.
## Cada línea lleva tooltip con la descripción completa.
static func recruit_extras_box(card: TroopCard) -> PanelContainer:
	var pbox := panel(Color(0.09, 0.1, 0.13), Color(0, 0, 0, 0), 6, 0, 8)
	pbox.name = "ExtrasBox"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	pbox.add_child(v)
	var has_item := false
	for it in card.items + ([card.ammo] if card.ammo else []):
		if not (it is ItemData):
			continue
		has_item = true
		var mods := TroopStats.describe_modifiers(it.modifiers)
		var item_row := icon_label(preload("res://Scripts/UI/supply_art.gd").icon(it.id),it.display_name,13,rarity_color(it.rarity))
		var l: Label = item_row.get_meta("label")
		l.name = "ItemLine"
		l.mouse_filter = Control.MOUSE_FILTER_STOP if is_touch() else Control.MOUSE_FILTER_PASS
		bind_tap_tip(l, "%s (%s)\n%s%s\nYa equipado: lo trae de serie." % [it.display_name, rarity_name(it.rarity), it.description, ("\nEfecto: " + mods) if mods != "" else ""])
		v.add_child(item_row)
	if not has_item:
		var none := label("Sin objeto", 13, MUTED)
		none.name = "NoItemLine"
		none.mouse_filter = Control.MOUSE_FILTER_STOP if is_touch() else Control.MOUSE_FILTER_PASS
		bind_tap_tip(none, "No trae ningún objeto. Podrás equiparle uno comprado en la Intendencia.")
		v.add_child(none)
	if card.specialty:
		var sp := card.specialty
		var l2 := label("Especialidad: %s" % sp.display_name, 13, sp.color)
		l2.name = "SpecialtyLine"
		l2.mouse_filter = Control.MOUSE_FILTER_STOP if is_touch() else Control.MOUSE_FILTER_PASS
		bind_tap_tip(l2, "Viene ya especializado (no tendrá que elegir al llegar a Nv. %d).\n%s\n✦ %s: %s" % [TroopCard.SPECIALTY_LEVEL, sp.description, sp.passive_name, SpecialtyProgression.passive_text(sp, card.is_enemy)])
		v.add_child(l2)
	return pbox
