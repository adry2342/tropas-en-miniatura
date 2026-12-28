class_name CodexPanel
extends Control
const Art := preload("res://Scripts/UI/supply_art.gd")

## Códice: un LIBRO de cuero con hojas de pergamino. Al abrirlo se levanta la tapa y se pasan las
## hojas para ver todas las habilidades, objetos, armas y especialidades del juego.
##  - Cada capítulo ocupa una doble página: a la izquierda las casillas, a la derecha la ficha.
##    Si un capítulo crece por encima de PER_PAGE entradas, sigue en la doble página siguiente.
##  - Pasar el ratón por una casilla muestra su ficha; hacer clic la deja fijada.
##  - Pasar hoja: botones de las esquinas, flechas ←/→, la rueda del ratón o las cintas
##    de marcapáginas (saltan al capítulo). Esc cierra.
##  - El arte del libro sale de _dev/art/gen_codex_book.py (Assets/Codex/).
##  - `is_unlocked()` decide qué está bloqueado (🔒 y "???").

signal closed
signal page_turned(spread: int)

const TABS := ["Habilidades", "Objetos", "Armas", "Especialidades"]
const TAB_COLORS: Array[Color] = [Color("#7a2a22"), Color("#2d5a3a"), Color("#28466e"), Color("#6a3f78")]
const CHAPTER_NOTES := [
	"Habilidades · se ofrecen al subir de nivel",
	"Munición (hueco propio) · Armadura y utilidad (3 huecos)",
	"Arsenal reglamentario · ordenado por rareza",
	"Se eligen al ascender a Nv. 5 · desbloqueables por hitos",
]
const ROMAN := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]

const ART := "res://Assets/Codex/"
const FONT_DIR := "res://Assets/Fonts/"
## Medidas del libro abierto (coordenadas del arte, ver gen_codex_book.py)
const BOOK := Vector2(1040, 600)
const SPINE := 520.0
const LEFT_PAGE := Rect2(40, 26, 477, 544)
const RIGHT_PAGE := Rect2(523, 26, 477, 544)
const TAB_OUT := 114.0             # lo que asoman las cintas en reposo por la derecha
const TAB_HIDE := 34.0             # solape oculto bajo la tapa de cuero
const TAB_ACTIVE_SHIFT := 8.0      # sobresale ligeramente cuando el capítulo está activo
const PER_PAGE := 25
const COLUMNS := 5
const TILE := 60.0
const FLIP_TIME := 0.2
const OPEN_TIME := 0.24

## Tinta sobre pergamino
const INK := Color("#352414")
const INK_SOFT := Color("#654e2e")
const INK_GOLD := Color("#7d5718")
const INK_GREEN := Color("#265223")
const PARCH := Color("#e9dab4")
const PARCH_CARD := Color("#dfcea6")
const PARCH_SEL := Color("#f9efd6")

var _book: Control
var _clip: Control          # deja ver solo la mitad derecha mientras se abre la tapa
var _left: Control
var _right: Control
var _tab_buttons: Array[Button] = []
var _grid: GridContainer
var _grid_plate: PanelContainer
var _legend_row: HBoxContainer
var _chapter_note: Label
var _progress_strip: Control
var _count_label: Label
var _chapter_label: Label
var _title_label: Label
var _detail_tex: TextureRect
var _detail_badge: CategoryBadge
var _detail_name: Label
var _detail_pills: HBoxContainer
var _detail_meta: Label
var _detail_desc: Label
var _detail_card: PanelContainer
var _card_eyebrow: Label
var _detail_mods: Label
var _card_sep: ColorRect
var _card_sub_eyebrow: Label
var _card_note: Label
var _detail_stats: GridContainer
var _icon_frame: PanelContainer
var _medallion_ring: Control
var _page_num_l: Label
var _page_num_r: Label
var _prev_btn: Button
var _next_btn: Button
var _current_tab: int = 0
var _spread: int = 0
var _spreads: Array = []    # [{tab, entries}]
var _pinned: Resource = null
var _tiles: Array[Button] = []
var _sel_frame: Control = null
var _tile_tween: Tween = null
var _medallion_tween: Tween = null
var _busy: bool = false
var _opened: bool = false
var _slide: float = 0.0
var _target: int = 0        # doble página a la que se va (si se salta capítulos se pasan varias hojas)
var _chain: bool = false     # 1 = libro cerrado centrado; 0 = abierto en su sitio

static var _fonts: Dictionary = {}


## Futuro: progreso del jugador (p. ej. habilidades vistas en una partida). Ahora todo está desbloqueado.
static func is_unlocked(res: Resource) -> bool:
	if res is SpecialtyData: # v7.1: las especialidades se desbloquean con hitos del juego
		return SpecialtyProgression.is_unlocked(res.id)
	return true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_spreads()
	_build()
	_show_spread(0)
	get_viewport().size_changed.connect(_fit_book)
	_fit_book()
	_play_open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).keycode:
			KEY_RIGHT, KEY_PAGEDOWN:
				next_page()
			KEY_LEFT, KEY_PAGEUP:
				prev_page()
			_:
				return
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			next_page()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			prev_page()
			accept_event()


func close() -> void:
	Audio.sfx(&"ui_close")
	closed.emit()
	queue_free()


# ================================================================ datos

func _entries(tab: int) -> Array:
	var list: Array = []
	match tab:
		0: list.assign(GameContent.skills())
		1: list.assign(GameContent.items())
		2: list.assign(GameContent.weapons())
		3: list.assign(GameContent.specialties())
	# Ordenadas por rareza y nombre
	list.sort_custom(func(a, b): return _rar(a) < _rar(b) if _rar(a) != _rar(b) else String(a.display_name) < String(b.display_name))
	if tab == 0:
		var orders: Array = preload("res://Scripts/UI/golden_orders.gd").IDS
		# Las órdenes doradas abren el capítulo. Habilidades: por categoría (△ Daño, □ Tanque, S Movilidad, ○ Trampas y munición) y luego por rareza
		list.sort_custom(func(a, b):
			if a.is_order() != b.is_order():
				return a.is_order()
			if a.is_order():
				return orders.find(a.id) < orders.find(b.id)
			if int(a.category) != int(b.category):
				return int(a.category) < int(b.category)
			return _rar(a) < _rar(b) if _rar(a) != _rar(b) else String(a.display_name) < String(b.display_name))
	return list


func _build_spreads() -> void:
	_spreads.clear()
	for t in TABS.size():
		var all := _entries(t)
		var i := 0
		while true:
			_spreads.append({"tab": t, "entries": all.slice(i, i + PER_PAGE), "total": all, "part": floori(float(i) / PER_PAGE)})
			i += PER_PAGE
			if i >= all.size():
				break


func spread_count() -> int:
	return _spreads.size()


func current_spread() -> int:
	return _spread


func first_spread_of(tab: int) -> int:
	for i in _spreads.size():
		if _spreads[i].tab == tab:
			return i
	return 0


func get_tiles() -> Array[Button]:
	return _tiles


func is_turning() -> bool:
	return _busy


# ================================================================ navegación

## Abre el capítulo `tab` (con paso de hoja si el libro ya está abierto). El contenido cambia al momento.
func show_tab(tab: int) -> void:
	go_to_spread(first_spread_of(clampi(tab, 0, TABS.size() - 1)))


func next_page() -> void:
	go_to_spread(_spread + 1)


func prev_page() -> void:
	go_to_spread(_spread - 1)


func go_to_spread(i: int) -> void:
	i = clampi(i, 0, _spreads.size() - 1)
	if i == _spread and not _tiles.is_empty():
		return
	if not _opened or not is_inside_tree():
		_show_spread(i)
		return
	_target = i
	if not _busy:
		_flip_step()


## Pasa UNA hoja hacia _target; al terminar, si aún no ha llegado, pasa la siguiente (más rápido).
func _flip_step() -> void:
	if _target == _spread:
		return
	var fwd := _target > _spread
	var remaining := absi(_target - _spread)
	_flip_to(_spread + (1 if fwd else -1), fwd, 0.6 if remaining > 1 or _chain else 1.0)


func _show_spread(i: int) -> void:
	_spread = clampi(i, 0, _spreads.size() - 1)
	if not _busy:
		_target = _spread
	var sp: Dictionary = _spreads[_spread]
	_current_tab = int(sp.tab)
	_fill_left(sp)
	var entries: Array = sp.entries
	_pinned = entries[0] if not entries.is_empty() else null
	_update_tile_selection()
	_show_detail(_pinned)
	_page_num_l.text = "— %d —" % (_spread * 2 + 1)
	_page_num_r.text = "— %d —" % (_spread * 2 + 2)
	_prev_btn.disabled = _spread == 0
	_next_btn.disabled = _spread >= _spreads.size() - 1
	_prev_btn.modulate.a = 0.28 if _prev_btn.disabled else 1.0
	_next_btn.modulate.a = 0.28 if _next_btn.disabled else 1.0
	_style_tabs()
	page_turned.emit(_spread)


# ================================================================ construcción

func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.02, 0.03, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_book = Control.new()
	_book.name = "Book"
	_book.size = BOOK
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_book)

	# Cintas de marcapáginas (detrás del libro: asoman por la derecha)
	var touch := UiKit.is_touch()
	for i in TABS.size():
		var b := Button.new()
		b.name = "Tab_%s" % TABS[i]
		b.text = TABS[i]
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.position = Vector2(BOOK.x - TAB_HIDE, (66.0 + i * 56.0) if touch else (68.0 + i * 54.0))
		b.size = Vector2(TAB_HIDE + TAB_OUT, 48 if touch else 42)
		b.add_theme_font_override("font", _font("title_bold"))
		b.add_theme_font_size_override("font_size", 12 if touch else 11)
		b.tooltip_text = "Ir al capítulo %s · %s" % [ROMAN[i], TABS[i]]
		b.pressed.connect(show_tab.bind(i))
		UiKit.bind_button_sfx(b, -4.0, &"")
		_book.add_child(b)
		_tab_buttons.append(b)

	_clip = Control.new()
	_clip.name = "Clip"
	_clip.clip_contents = true
	_clip.size = BOOK
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(_clip)
	var inner := Control.new()
	inner.name = "Inner"
	inner.size = BOOK
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(inner)
	var spread_tex := TextureRect.new()
	spread_tex.name = "Spread"
	spread_tex.texture = load(ART + "book_spread.png")
	spread_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spread_tex.stretch_mode = TextureRect.STRETCH_SCALE
	spread_tex.size = BOOK
	spread_tex.mouse_filter = Control.MOUSE_FILTER_PASS # rueda del ratón → pasar hoja (lo recoge el panel)
	inner.add_child(spread_tex)

	_left = _page(inner, "LeftPage", LEFT_PAGE)
	_right = _page(inner, "RightPage", RIGHT_PAGE)
	_build_left()
	_build_right()

	# Cerrar (botón redondo de cuero, arriba a la derecha)
	var close_btn := Button.new()
	close_btn.name = "CloseButton"
	close_btn.text = "✕"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.size = Vector2(48, 48) if touch else Vector2(40, 40)
	close_btn.position = Vector2(BOOK.x - 26, -22) if touch else Vector2(BOOK.x - 22, -18)
	close_btn.add_theme_font_size_override("font_size", 20 if touch else 18)
	_style_round(close_btn, Color("#3a3524"), Color("#d2ab60"), Color("#f6e5bc"))
	close_btn.tooltip_text = "Cerrar el Códice (Esc)"
	close_btn.pressed.connect(close)
	UiKit.bind_button_sfx(close_btn, -4.0, &"")
	_book.add_child(close_btn)


func _page(parent: Control, n: String, r: Rect2) -> Control:
	var p := Control.new()
	p.name = n
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _build_left() -> void:
	var frame := _PageFrame.new()
	frame.is_left = true
	frame.size = LEFT_PAGE.size
	_left.add_child(frame)

	var v := VBoxContainer.new()
	v.position = Vector2(32, 22)
	v.size = Vector2(LEFT_PAGE.size.x - 66, LEFT_PAGE.size.y - 72)
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(v)

	_chapter_label = _lbl("", "title", 12, INK_SOFT, true)
	v.add_child(_chapter_label)
	_title_label = _lbl("", "title_bold", 28, INK, true)
	_title_label.name = "ChapterTitle"
	v.add_child(_title_label)
	v.add_child(_ornament())

	var count_row := HBoxContainer.new()
	count_row.alignment = BoxContainer.ALIGNMENT_CENTER
	count_row.add_theme_constant_override("separation", 10)
	count_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(count_row)
	_count_label = _lbl("", "italic", 14, INK_SOFT, false)
	count_row.add_child(_count_label)
	_progress_strip = _ProgressStrip.new()
	_progress_strip.custom_minimum_size = Vector2(88, 6)
	_progress_strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_row.add_child(_progress_strip)

	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(center)

	var plate_wrap := VBoxContainer.new()
	plate_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	plate_wrap.add_theme_constant_override("separation", 8)
	plate_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(plate_wrap)

	_grid_plate = PanelContainer.new()
	_grid_plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_wrap.add_child(_grid_plate)

	_grid = GridContainer.new()
	_grid.name = "CodexGrid"
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_grid_plate.add_child(_grid)

	# Leyenda compacta de categorías (solo en el capítulo de Habilidades)
	_legend_row = HBoxContainer.new()
	_legend_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_legend_row.add_theme_constant_override("separation", 10)
	_legend_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var short_cats := ["Daño", "Tanque", "Movilidad", "Trampas"]
	for cat_i in short_cats.size():
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mini := CategoryBadge.make(cat_i, 13.0)
		mini.ink = INK
		item.add_child(mini)
		item.add_child(_lbl(short_cats[cat_i], "regular", 12, INK_SOFT, false))
		_legend_row.add_child(item)
	plate_wrap.add_child(_legend_row)

	_chapter_note = _lbl("", "italic", 13, INK_SOFT, true)
	_chapter_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chapter_note.custom_minimum_size.x = 340
	plate_wrap.add_child(_chapter_note)

	_page_num_l = _lbl("", "regular", 14, INK_SOFT, true)
	_page_num_l.position = Vector2(0, LEFT_PAGE.size.y - 34)
	_page_num_l.size = Vector2(LEFT_PAGE.size.x, 20)
	_left.add_child(_page_num_l)

	_prev_btn = _corner_button("PrevPage", "‹  Anterior", true)
	_prev_btn.position = Vector2(20, LEFT_PAGE.size.y - (48 if UiKit.is_touch() else 40))
	_prev_btn.pressed.connect(prev_page)
	_left.add_child(_prev_btn)


func _build_right() -> void:
	var frame := _PageFrame.new()
	frame.is_left = false
	frame.size = RIGHT_PAGE.size
	_right.add_child(frame)

	var v := VBoxContainer.new()
	v.name = "Detail"
	v.position = Vector2(36, 22)
	v.size = Vector2(RIGHT_PAGE.size.x - 70, RIGHT_PAGE.size.y - 72)
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(v)

	v.add_child(_lbl("FICHA DE CAMPO", "title", 12, INK_SOFT, true))

	var ic := CenterContainer.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)
	_icon_frame = PanelContainer.new()
	_icon_frame.custom_minimum_size = Vector2(102, 102)
	_icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(_icon_frame)

	var medal_layer := Control.new()
	medal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal_layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	medal_layer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_icon_frame.add_child(medal_layer)

	_medallion_ring = _MedallionRing.new()
	_medallion_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	medal_layer.add_child(_medallion_ring)

	var tex_center := CenterContainer.new()
	tex_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal_layer.add_child(tex_center)

	_detail_tex = UiKit.icon_rect(null, 76)
	_detail_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_detail_tex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tex_center.add_child(_detail_tex)

	_detail_badge = CategoryBadge.make(0, 27)
	_detail_badge.ink = INK
	_detail_badge.position = Vector2(54, 54)
	_detail_tex.add_child(_detail_badge)

	_detail_name = _lbl("", "title_bold", 23, INK, true)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_detail_name)

	_detail_pills = HBoxContainer.new()
	_detail_pills.alignment = BoxContainer.ALIGNMENT_CENTER
	_detail_pills.add_theme_constant_override("separation", 6)
	_detail_pills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_detail_pills)

	_detail_meta = _lbl("", "italic", 14, INK_SOFT, true)
	_detail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_detail_meta)

	v.add_child(_ornament())

	_detail_desc = _lbl("", "regular", 17, INK, true)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.custom_minimum_size.x = 340
	_detail_desc.add_theme_constant_override("line_spacing", 2)
	v.add_child(_detail_desc)

	var card_gap := Control.new()
	card_gap.custom_minimum_size.y = 10
	card_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(card_gap)

	var card_center := CenterContainer.new()
	card_center.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(card_center)

	_detail_card = PanelContainer.new()
	_detail_card.custom_minimum_size.x = 356
	_detail_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_detail_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_center.add_child(_detail_card)

	var card_box := VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 5)
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_card.add_child(card_box)

	_card_eyebrow = _lbl("", "title_bold", 11, INK_GOLD, false)
	card_box.add_child(_card_eyebrow)

	_detail_mods = _lbl("", "regular", 15, INK_GREEN, false)
	_detail_mods.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_mods.custom_minimum_size.x = 324
	_detail_mods.add_theme_constant_override("line_spacing", 1)
	card_box.add_child(_detail_mods)

	_detail_stats = GridContainer.new()
	_detail_stats.name = "WeaponStats"
	_detail_stats.columns = 2
	_detail_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_stats.add_theme_constant_override("h_separation", 18)
	_detail_stats.add_theme_constant_override("v_separation", 5)
	card_box.add_child(_detail_stats)

	_card_sep = ColorRect.new()
	_card_sep.custom_minimum_size.y = 1
	_card_sep.color = Color(0.42, 0.30, 0.14, 0.26)
	_card_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.add_child(_card_sep)

	_card_sub_eyebrow = _lbl("", "title_bold", 10, INK_GREEN, false)
	card_box.add_child(_card_sub_eyebrow)

	_card_note = _lbl("", "italic", 13, INK_SOFT, false)
	_card_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_note.custom_minimum_size.x = 324
	card_box.add_child(_card_note)

	_page_num_r = _lbl("", "regular", 14, INK_SOFT, true)
	_page_num_r.position = Vector2(0, RIGHT_PAGE.size.y - 34)
	_page_num_r.size = Vector2(RIGHT_PAGE.size.x, 20)
	_right.add_child(_page_num_r)

	_next_btn = _corner_button("NextPage", "Siguiente  ›", false)
	_next_btn.position = Vector2(RIGHT_PAGE.size.x - 20 - _next_btn.size.x, RIGHT_PAGE.size.y - (48 if UiKit.is_touch() else 40))
	_next_btn.pressed.connect(next_page)
	_right.add_child(_next_btn)


func _fill_left(sp: Dictionary) -> void:
	var tab: int = int(sp.tab)
	var total: Array = sp.total
	var entries: Array = sp.entries
	var part: int = int(sp.part)
	var parts: int = maxi(1, ceili(float(total.size()) / PER_PAGE))
	_chapter_label.text = "CAPÍTULO %s" % ROMAN[tab] + ("  ·  %d/%d" % [part + 1, parts] if parts > 1 else "")
	_title_label.text = TABS[tab]
	var unlocked := 0
	for res in total:
		if is_unlocked(res):
			unlocked += 1
	_count_label.text = "%d de %d descubiertos" % [unlocked, total.size()]
	var strip := _progress_strip as _ProgressStrip
	strip.ratio = float(unlocked) / float(maxi(1, total.size()))
	strip.fill_color = TAB_COLORS[tab].lightened(0.08)

	# Composición adaptativa: páginas llenas (5×5) compactas y equilibradas; páginas con menos
	# entradas con retícula de 4 columnas (sin filas huérfanas de 1 elemento) y casillas más generosas.
	var count := entries.size()
	var cols := COLUMNS
	var tile_px := 58.0
	var sep := 8
	var pad_x := 8.0
	var pad_y := 8.0
	if count <= 8:
		cols = 4
		tile_px = 74.0
		sep = 12
		pad_x = 16.0
		pad_y = 14.0
	elif count <= 12:
		cols = 4
		tile_px = 68.0
		sep = 12
		pad_x = 14.0
		pad_y = 12.0
	elif count <= 18:
		cols = 5
		tile_px = 62.0
		sep = 10
		pad_x = 12.0
		pad_y = 11.0

	_grid.columns = cols
	_grid.add_theme_constant_override("h_separation", sep)
	_grid.add_theme_constant_override("v_separation", sep)
	_grid_plate.add_theme_stylebox_override("panel", _plate_style(pad_x, pad_y, TAB_COLORS[tab]))

	_legend_row.visible = tab == 0
	_chapter_note.text = CHAPTER_NOTES[clampi(tab, 0, CHAPTER_NOTES.size() - 1)]
	_chapter_note.visible = count <= 18

	_sel_frame = null
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_tiles.clear()
	for res in entries:
		var t := _make_tile(res, tile_px)
		_grid.add_child(t)
		_tiles.append(t)


func _make_tile(res: Resource, tile_px: float = TILE) -> Button:
	var open := is_unlocked(res)
	var b := Button.new()
	b.custom_minimum_size = Vector2(tile_px, tile_px)
	b.focus_mode = Control.FOCUS_NONE
	b.icon = Art.for_entry(res) if open else Art.icon("locked")
	b.expand_icon = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", roundi(tile_px * (0.76 if res is SkillData else 0.84)))
	_apply_tile_styles(b, res, false)
	b.tooltip_text = ("%s\n%s" % [res.display_name, String(res.description)]) if open else "???  Aún no descubierto"
	if open and res is SkillData:
		var badge_px := 18.0 if tile_px <= 60.0 else 19.0
		var badge := CategoryBadge.make(int((res as SkillData).category), badge_px)
		badge.ink = INK
		badge.position = Vector2(-3, -3)
		b.add_child(badge)
	b.set_meta("entry", res)
	if not UiKit.is_touch():
		b.mouse_entered.connect(_show_detail.bind(res, false))
		b.mouse_exited.connect(func(): _show_detail(_pinned, false))
	b.pressed.connect(func():
		_pinned = res
		_update_tile_selection()
		_show_detail(res, true)
		_pulse_tile(b))
	UiKit.bind_button_sfx(b)
	return b


func _apply_tile_styles(b: Button, res: Resource, selected: bool) -> void:
	var open := is_unlocked(res)
	var col: Color = _ink_color(res) if open else Color("#8a7c64")
	if selected:
		var sel_bg: Color = PARCH_SEL.lerp(col, 0.11 if open else 0.08)
		var sel_border: Color = col.darkened(0.08) if open else INK_GOLD
		b.add_theme_stylebox_override("normal", _tile_style(sel_bg, sel_border, 3, true))
		b.add_theme_stylebox_override("hover", _tile_style(sel_bg.lightened(0.08), sel_border, 3, true))
		b.add_theme_stylebox_override("pressed", _tile_style(sel_bg.darkened(0.05), sel_border, 3, true))
	else:
		var bg: Color = PARCH.lerp(col, 0.13) if open else Color("#d6c7a3")
		b.add_theme_stylebox_override("normal", _tile_style(bg, col, 2, false))
		b.add_theme_stylebox_override("hover", _tile_style(bg.lightened(0.20), col.darkened(0.06), 3, false))
		b.add_theme_stylebox_override("pressed", _tile_style(bg.darkened(0.08), col, 3, false))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.modulate = Color.WHITE if (open or selected) else Color(1.0, 1.0, 1.0, 0.9)


func _update_tile_selection() -> void:
	if is_instance_valid(_sel_frame):
		_sel_frame.queue_free()
	_sel_frame = null
	for b in _tiles:
		var res: Resource = b.get_meta("entry")
		var selected := res != null and res == _pinned
		_apply_tile_styles(b, res, selected)
		if selected:
			var marker := _SelectionFrame.new()
			marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			marker.accent = _ink_color(res) if is_unlocked(res) else INK_GOLD
			marker.skip_top_left = is_unlocked(res) and res is SkillData
			b.add_child(marker)
			_sel_frame = marker


func _pulse_tile(b: Button) -> void:
	if not _opened or not is_inside_tree() or not is_instance_valid(b):
		return
	if _tile_tween and _tile_tween.is_valid():
		_tile_tween.kill()
	for t in _tiles:
		t.scale = Vector2.ONE
	b.pivot_offset = b.size * 0.5
	b.scale = Vector2(0.94, 0.94)
	_tile_tween = create_tween()
	_tile_tween.tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pulse_medallion() -> void:
	if not _opened or not is_inside_tree() or not is_instance_valid(_icon_frame):
		return
	if _medallion_tween and _medallion_tween.is_valid():
		_medallion_tween.kill()
	_icon_frame.pivot_offset = _icon_frame.size * 0.5
	_icon_frame.scale = Vector2(0.94, 0.94)
	_medallion_tween = create_tween()
	_medallion_tween.tween_property(_icon_frame, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _tile_style(bg: Color, border: Color, w: int, elevated: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.border_width_bottom = w + 1
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(0.22, 0.14, 0.05, 0.36 if elevated else 0.22)
	sb.shadow_size = 4 if elevated else 2
	sb.shadow_offset = Vector2(0, 2 if elevated else 1)
	sb.anti_aliasing = true
	return sb


func _plate_style(pad_x: float, pad_y: float, accent: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PARCH_CARD.r, PARCH_CARD.g, PARCH_CARD.b, 0.42)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.22).lerp(Color(0.45, 0.33, 0.15, 0.28), 0.65)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _set_medallion_size(px: float) -> void:
	_icon_frame.custom_minimum_size = Vector2(px, px)
	var icon_px := roundi(px * 0.74)
	_detail_tex.custom_minimum_size = Vector2(icon_px, icon_px)
	var badge_px := 27.0 if px >= 96.0 else 24.0
	_detail_badge.custom_minimum_size = Vector2(badge_px, badge_px)
	_detail_badge.size = Vector2(badge_px, badge_px)
	var off := icon_px - badge_px * 0.78
	_detail_badge.position = Vector2(off, off)


func _clear_pills() -> void:
	for c in _detail_pills.get_children():
		_detail_pills.remove_child(c)
		c.queue_free()


func _add_pill(text: String, col: Color) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = PARCH.lerp(col, 0.16)
	sb.border_color = Color(col.r, col.g, col.b, 0.65)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(_lbl(text, "title_bold", 10, col.darkened(0.22), true))
	_detail_pills.add_child(p)


func _style_card(col: Color, symmetric: bool = false) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PARCH_CARD.r, PARCH_CARD.g, PARCH_CARD.b, 0.64)
	sb.border_color = Color(col.r, col.g, col.b, 0.44)
	sb.set_border_width_all(1)
	if symmetric:
		sb.border_width_top = 2
	else:
		sb.border_width_left = 3
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_detail_card.add_theme_stylebox_override("panel", sb)


func _reset_card() -> void:
	_card_eyebrow.text = ""
	_card_eyebrow.visible = false
	_detail_mods.text = ""
	_detail_mods.visible = false
	_detail_stats.visible = false
	_card_sep.visible = false
	_card_sub_eyebrow.text = ""
	_card_sub_eyebrow.visible = false
	_card_note.text = ""
	_card_note.visible = false
	_detail_card.visible = true


func _decimal(value: float) -> String:
	return String.num(value, 2).trim_suffix(".0").replace(".", ",")


func _show_detail(res: Resource, animate: bool = false) -> void:
	for c in _detail_stats.get_children():
		_detail_stats.remove_child(c)
		c.queue_free()
	_clear_pills()
	_reset_card()
	_detail_badge.hide()
	_detail_meta.text = ""
	_detail_meta.visible = false
	_set_medallion_size(102.0)
	_detail_desc.add_theme_font_size_override("font_size", 17)
	_detail_mods.add_theme_font_size_override("font_size", 15)
	_detail_mods.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_card_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_card_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	var ring := _medallion_ring as _MedallionRing
	if res == null:
		_detail_tex.texture = null
		_detail_name.text = ""
		_detail_desc.text = ""
		_detail_card.visible = false
		_icon_frame.add_theme_stylebox_override("panel", _frame_style(INK_SOFT, 102.0))
		ring.accent = INK_SOFT
		return
	if not is_unlocked(res):
		_detail_tex.texture = Art.icon("locked")
		_detail_name.text = "???"
		_detail_name.add_theme_font_size_override("font_size", 24)
		_detail_name.add_theme_color_override("font_color", INK_SOFT)
		_add_pill("BLOQUEADA" if res is SpecialtyData else "POR DESCUBRIR", INK_SOFT)
		_detail_desc.text = "Expediente aún sellado en los archivos de campaña." if res is SpecialtyData else "Aún no descubierto en combate."
		_icon_frame.add_theme_stylebox_override("panel", _frame_style(INK_SOFT, 102.0))
		ring.accent = INK_SOFT
		_style_card(INK_GOLD, true)
		var unlock_txt := SpecialtyProgression.unlock_text(res.id) if res is SpecialtyData else ""
		_card_eyebrow.text = "REQUISITO DE DESBLOQUEO"
		_card_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card_eyebrow.add_theme_color_override("font_color", INK_GOLD)
		_card_eyebrow.visible = true
		_detail_mods.text = unlock_txt if unlock_txt != "" else "Avanza en la campaña para revelar esta entrada."
		_detail_mods.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_detail_mods.add_theme_color_override("font_color", INK)
		_detail_mods.visible = true
		if animate:
			_pulse_medallion()
		return

	var rarity: int = _rar(res)
	var col := _ink_color(res)
	var long_spec := res is SpecialtyData and SpecialtyProgression.passive_text(res as SpecialtyData).length() > 140
	var medal_px := 86.0 if long_spec or res is WeaponData else 102.0
	_set_medallion_size(medal_px)
	_icon_frame.add_theme_stylebox_override("panel", _frame_style(col, medal_px))
	ring.accent = col
	_detail_tex.texture = Art.for_entry(res)
	var title_txt := String(res.display_name)
	_detail_name.text = title_txt
	_detail_name.add_theme_font_size_override("font_size", 20 if title_txt.length() > 18 else 23)
	_detail_name.add_theme_color_override("font_color", col.darkened(0.18))
	_detail_desc.text = String(res.description)
	_style_card(col)

	if res is SpecialtyData:
		var sp := res as SpecialtyData
		var fams: Array[String] = []
		for f in sp.affine_families:
			fams.append(WeaponData.FAMILY_NAMES[clampi(int(f), 0, WeaponData.FAMILY_NAMES.size() - 1)])
		_add_pill("ESPECIALIDAD · NV. %d" % TroopCard.SPECIALTY_LEVEL, col)
		if not fams.is_empty():
			_add_pill("AFÍN: %s" % " · ".join(fams).to_upper(), INK_SOFT)
		if long_spec:
			_detail_desc.add_theme_font_size_override("font_size", 15)
		_card_eyebrow.text = "✦  %s" % sp.passive_name.to_upper()
		_card_eyebrow.add_theme_color_override("font_color", col.darkened(0.16))
		_card_eyebrow.visible = true
		_detail_mods.text = SpecialtyProgression.passive_text(sp)
		_detail_mods.add_theme_font_size_override("font_size", 13 if long_spec else 14)
		_detail_mods.add_theme_color_override("font_color", INK)
		_detail_mods.visible = true
		if sp.synergy_text != "":
			_card_sep.visible = true
			_card_sub_eyebrow.text = "SINERGIA"
			_card_sub_eyebrow.add_theme_color_override("font_color", INK_GREEN)
			_card_sub_eyebrow.visible = true
			_card_note.text = sp.synergy_text
			_card_note.add_theme_font_size_override("font_size", 13)
			_card_note.add_theme_color_override("font_color", INK_GREEN)
			_card_note.visible = true
		if animate:
			_pulse_medallion()
		return

	if res is WeaponData:
		var w := res as WeaponData
		var melee := w.projectile == WeaponData.Projectile.NINGUNO
		_detail_desc.add_theme_font_size_override("font_size", 15 if w.description.length() > 115 else 16)
		_add_pill(UiKit.rarity_name(rarity).to_upper(), col)
		_add_pill(w.get_family_name().to_upper(), INK_SOFT)
		_card_eyebrow.text = "ESPECIFICACIONES DE CAMPO"
		_card_eyebrow.add_theme_color_override("font_color", INK_GOLD)
		_card_eyebrow.visible = true
		var rows := [
			["Daño", ("%d × %s" % [w.pellets, _decimal(w.damage)]) if w.pellets > 1 else _decimal(w.damage)],
			["Cadencia", _decimal(w.fire_rate) + (" golpes/s" if melee else " disparos/s")],
			["Alcance", "%d" % roundi(w.attack_range)],
			["Precisión base", UiKit.pct(w.accuracy) + " pts"],
		]
		if not melee:
			rows.append(["Cargador", UiKit.magazine_text(w.magazine)])
		for r in rows:
			var k := _lbl(r[0], "title", 12, INK_SOFT, false)
			k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var val := _lbl(r[1], "bold", 15, INK, false)
			val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_detail_stats.add_child(k)
			_detail_stats.add_child(val)
		_detail_stats.visible = true
		var traits: Array[String] = []
		if w.magazine > 0:
			traits.append("Recarga %s s" % _decimal(w.reload_time))
		if w.aoe_radius > 0.0:
			traits.append("Radio de explosión %d" % roundi(w.aoe_radius))
		if w.fire_on_move:
			traits.append("Ataca en movimiento" if melee else "Dispara en movimiento")
		if not traits.is_empty():
			_card_sep.visible = true
			_card_note.text = " · ".join(traits)
			_card_note.add_theme_color_override("font_color", INK_SOFT)
			_card_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_card_note.visible = true
		if animate:
			_pulse_medallion()
		return

	var mods := ""
	var rule_note := ""
	if res is SkillData:
		var s := res as SkillData
		_detail_badge.category = s.category
		_detail_badge.tooltip_text = s.get_category_name()
		_detail_badge.show()
		_add_pill(UiKit.rarity_name(rarity).to_upper(), col)
		_add_pill(s.get_category_name().to_upper(), SkillData.category_color(int(s.category)).darkened(0.32))
		if s.stackable:
			_add_pill("ACUMULABLE", INK_GREEN)
		mods = TroopStats.describe_modifiers(s.modifiers)
		var notes: Array[String] = ["Orden dorada · la activas con su botón en combate" if s.is_order() else "Habilidad pasiva · no ocupa hueco de equipo"]
		if s.needs == "magazine":
			notes.append("Solo armas con cargador")
		elif s.needs == "bullets":
			notes.append("Solo armas de bala")
		rule_note = " · ".join(notes)
	elif res is ItemData:
		var it := res as ItemData
		_add_pill(UiKit.rarity_name(rarity).to_upper(), col)
		_add_pill(it.get_slot_name().to_upper(), INK_SOFT)
		mods = TroopStats.describe_modifiers(it.modifiers)
		if it.slot == ItemData.Slot.MUNICION:
			rule_note = "Hueco propio de munición · sustituye a la cargada · solo armas de bala"
		else:
			rule_note = "Equipo de %s · ocupa 1 hueco de inventario" % it.get_slot_name().to_lower()

	# Sin repetir: los efectos solo se listan si la descripción no los dice ya
	var plain_mods := mods.strip_edges().trim_suffix(".")
	var has_mods := plain_mods != "" and not String(res.description).to_lower().contains(plain_mods.to_lower())
	if has_mods:
		_card_eyebrow.text = "EFECTO"
		_card_eyebrow.add_theme_color_override("font_color", INK_GREEN)
		_card_eyebrow.visible = true
		_detail_mods.text = mods
		_detail_mods.add_theme_color_override("font_color", INK_GREEN)
		_detail_mods.visible = true
		if rule_note != "":
			_card_sep.visible = true
			_card_note.text = rule_note
			_card_note.add_theme_color_override("font_color", INK_SOFT)
			_card_note.visible = true
	else:
		_style_card(col, true)
		_card_eyebrow.text = "NOTA DE CAMPO"
		_card_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card_eyebrow.add_theme_color_override("font_color", INK_GOLD)
		_card_eyebrow.visible = true
		_card_note.text = rule_note
		_card_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card_note.add_theme_color_override("font_color", INK_SOFT)
		_card_note.visible = rule_note != ""
	if animate:
		_pulse_medallion()


func _frame_style(col: Color, px: float = 102.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PARCH_SEL.lerp(col, 0.11)
	sb.border_color = col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(int(ceilf(px * 0.5)))
	sb.shadow_color = Color(0.24, 0.16, 0.06, 0.32)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	sb.anti_aliasing = true
	return sb


func _style_tabs() -> void:
	for i in _tab_buttons.size():
		var on := i == _current_tab
		var b := _tab_buttons[i]
		var col: Color = TAB_COLORS[i]
		var sb := StyleBoxFlat.new()
		sb.bg_color = col.lightened(0.14) if on else col.darkened(0.16)
		sb.border_color = Color("#e3c178") if on else col.darkened(0.38)
		sb.border_width_top = 2 if on else 1
		sb.border_width_bottom = 2 if on else 1
		sb.border_width_right = 3 if on else 1
		sb.corner_radius_top_right = 7
		sb.corner_radius_bottom_right = 7
		sb.content_margin_left = int(TAB_HIDE) + 6
		sb.content_margin_right = 12 if on else 10
		sb.shadow_color = Color(0, 0, 0, 0.48)
		sb.shadow_size = 4
		sb.shadow_offset = Vector2(1, 2)
		for st in ["normal", "hover", "pressed"]:
			var s2: StyleBoxFlat = sb.duplicate()
			if st == "hover":
				s2.bg_color = s2.bg_color.lightened(0.11)
			elif st == "pressed":
				s2.bg_color = s2.bg_color.darkened(0.06)
			b.add_theme_stylebox_override(st, s2)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", Color("#fbf0d4") if on else Color("#dfd1b0"))
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		# la cinta activa asoma ligeramente más
		b.position.x = BOOK.x - TAB_HIDE + (TAB_ACTIVE_SHIFT if on else 0.0)


func _corner_button(n: String, txt: String, left: bool) -> Button:
	var b := Button.new()
	var touch := UiKit.is_touch()
	b.name = n
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(148, 46) if touch else Vector2(124, 30)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
	b.add_theme_font_override("font", _font("title_bold"))
	b.add_theme_font_size_override("font_size", 14 if touch else 13)
	b.add_theme_color_override("font_color", INK_GOLD)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", INK_SOFT)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 8
	empty.content_margin_right = 8
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.55, 0.39, 0.14, 0.14)
	hover.border_color = Color(0.55, 0.39, 0.14, 0.35)
	hover.set_border_width_all(1)
	hover.set_corner_radius_all(6)
	hover.content_margin_left = 8
	hover.content_margin_right = 8
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("disabled", empty)
	b.add_theme_stylebox_override("focus", empty)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.tooltip_text = "Pasar hoja (%s)" % ("←" if left else "→")
	UiKit.bind_button_sfx(b, -4.0, &"")
	return b


func _style_round(b: Button, bg: Color, border: Color, fg: Color) -> void:
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg.lightened(0.16) if st == "hover" else (bg.darkened(0.08) if st == "pressed" else bg)
		sb.border_color = border.lightened(0.12) if st == "hover" else border
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(b.size.y * 0.5))
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_size = 4
		sb.anti_aliasing = true
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", Color.WHITE)


func _ornament() -> Control:
	var o := _RuleOrnament.new()
	o.custom_minimum_size = Vector2(210, 10)
	o.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return o


@warning_ignore("shadowed_variable_base_class")
func _lbl(text: String, font: String, size: int, color: Color, centered: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font(font))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Fuentes del libro: Cinzel (títulos) y EB Garamond (texto), OFL.
static func _font(kind: String) -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var file := "EBGaramond.ttf"
	var wght := 450
	match kind:
		"title":
			file = "Cinzel.ttf"
			wght = 500
		"title_bold":
			file = "Cinzel.ttf"
			wght = 700
		"italic":
			file = "EBGaramond-Italic.ttf"
		"bold":
			wght = 650
	var base: FontFile = load(FONT_DIR + file)
	var f := FontVariation.new()
	f.base_font = base
	var ts := TextServerManager.get_primary_interface()
	f.variation_opentype = {ts.name_to_tag("wght"): wght}
	_fonts[kind] = f
	return f


static func _rar(res: Resource) -> int:
	var r = res.get("rarity")
	return int(r) if r != null else 0


## Color de tinta según rareza / especialidad (más oscuro que en la UI para leerse sobre pergamino).
static func _ink_color(res: Resource) -> Color:
	if res is SpecialtyData:
		return (res as SpecialtyData).color.darkened(0.32)
	match _rar(res):
		0: return Color("#5b5040")
		1: return Color("#1f5396")
		2: return Color("#682c8f")
		_: return Color("#9b6406")


# ================================================================ escala y animaciones

func _fit_book() -> void:
	if _book == null or not is_inside_tree():
		return
	var vp := get_viewport_rect().size
	var overhang_x := TAB_OUT + TAB_ACTIVE_SHIFT
	var total := Vector2(BOOK.x + overhang_x + 20.0, BOOK.y + 42.0)
	var s := minf(1.0, minf(vp.x * 0.97 / total.x, vp.y * 0.95 / total.y))
	_book.scale = Vector2(s, s)
	var span := Vector2(BOOK.x + overhang_x, BOOK.y + 20.0) * s
	_book.position = ((vp - span) * 0.5 + Vector2(0.0, 14.0 * s)).round()
	var closed_center := (BOOK.x + SPINE - 24.0) * .5
	_book.position.x = roundf(vp.x * .5 - lerpf(span.x * .5, closed_center * s, _slide))


## Al abrir: aparece el libro cerrado y se levanta la tapa hacia la izquierda.
func _play_open() -> void:
	if not is_inside_tree():
		_opened = true
		return
	Audio.sfx(&"ui_open")
	_busy = true
	_clip.position.x = SPINE
	_clip.size.x = BOOK.x - SPINE
	(_clip.get_node("Inner") as Control).position.x = -SPINE
	for b in _tab_buttons:
		b.modulate.a = 0.0
	var cover := TextureRect.new()
	cover.name = "Cover"
	cover.texture = load(ART + "book_cover.png")
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_SCALE
	cover.position = Vector2(SPINE - 24.0, 0)
	cover.size = Vector2(BOOK.x - SPINE + 24.0, BOOK.y)
	cover.pivot_offset = Vector2(24.0, BOOK.y * 0.5)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_book.add_child(cover)
	var inside := TextureRect.new() # cara interior: la mitad izquierda del libro abierto
	inside.name = "CoverInside"
	var at := AtlasTexture.new()
	var spread_tex: Texture2D = load(ART + "book_spread.png")
	at.atlas = spread_tex
	at.region = Rect2(0, 0, spread_tex.get_width() * SPINE / BOOK.x, spread_tex.get_height())
	inside.texture = at
	inside.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inside.stretch_mode = TextureRect.STRETCH_SCALE
	inside.size = Vector2(SPINE, BOOK.y)
	inside.pivot_offset = Vector2(SPINE, BOOK.y * 0.5)
	inside.scale.x = 0.0
	inside.visible = false
	_book.add_child(inside)
	_left.modulate.a = 0.0
	var dim: ColorRect = get_node("Dim")
	dim.modulate.a = 0.0
	_book.modulate.a = 0.0
	# el libro cerrado sale centrado y se desliza a su sitio mientras se abre la tapa
	_slide = 1.0
	_fit_book()
	var slide := create_tween()
	slide.tween_interval(0.30)
	slide.tween_method(func(v: float):
		_slide = v
		_fit_book(), 1.0, 0.0, OPEN_TIME * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var tw := create_tween()
	tw.tween_property(dim, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(_book, "modulate:a", 1.0, 0.18)
	tw.tween_interval(0.12)
	tw.tween_property(cover, "scale:x", 0.0, OPEN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	tw.parallel().tween_property(cover, "modulate", Color(0.6, 0.6, 0.6), OPEN_TIME)
	tw.tween_callback(func():
		cover.queue_free()
		inside.visible = true
		inside.modulate = Color(0.6, 0.6, 0.6))
	tw.tween_property(inside, "scale:x", 1.0, OPEN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(inside, "modulate", Color.WHITE, OPEN_TIME)
	tw.tween_callback(func():
		_clip.position.x = 0
		_clip.size.x = BOOK.x
		(_clip.get_node("Inner") as Control).position.x = 0
		inside.queue_free())
	tw.tween_property(_left, "modulate:a", 1.0, 0.15)
	for b in _tab_buttons:
		tw.parallel().tween_property(b, "modulate:a", 1.0, 0.2)
	tw.tween_callback(func():
		_busy = false
		_opened = true)


## Captura de lo que se ve ahora en un rectángulo del libro (para la hoja que se levanta).
func _snapshot(page: Control, img: Image) -> Texture2D:
	var vp := get_viewport()
	if img == null or img.is_empty():
		return null
	var r: Rect2 = vp.get_final_transform() * (page.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, page.size))
	var ri := Rect2i(r.position.round(), r.size.round()).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if ri.size.x < 4 or ri.size.y < 4:
		return null
	return ImageTexture.create_from_image(img.get_region(ri))


func _sheet(tex: Texture2D, r: Rect2, pivot_right: bool) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.position = r.position
	t.size = r.size
	t.pivot_offset = Vector2(r.size.x if pivot_right else 0.0, r.size.y * 0.5)
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	_book.add_child(t)
	return t


## Pasa la hoja: la página vieja se levanta desde el borde, gira sobre el lomo y cae al otro lado;
## al posarse, la tinta de la página nueva aparece.
func _flip_to(i: int, forward: bool, speed: float = 1.0) -> void:
	_busy = true
	Audio.sfx(&"codex_page")
	var ft := FLIP_TIME * speed
	var frame := get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	var old_l := _snapshot(_left, frame)
	var old_r := _snapshot(_right, frame)
	var blank_l: Texture2D = load(ART + "book_page_left.png")
	var blank_r: Texture2D = load(ART + "book_page_right.png")
	# Lo que se queda quieto (la página del lado hacia el que cae la hoja) y la hoja que se levanta
	var still_rect := LEFT_PAGE if forward else RIGHT_PAGE
	var lift_rect := RIGHT_PAGE if forward else LEFT_PAGE
	var still := _sheet((old_l if forward else old_r) if (old_l and old_r) else (blank_l if forward else blank_r), still_rect, false)
	var leaf := _sheet((old_r if forward else old_l) if (old_l and old_r) else (blank_r if forward else blank_l), lift_rect, not forward)
	_show_spread(i) # el contenido nuevo ya está debajo
	var tw := create_tween()
	tw.tween_property(leaf, "scale:x", 0.0, ft).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(leaf, "modulate", Color(0.72, 0.68, 0.6), ft)
	tw.tween_callback(func():
		leaf.texture = blank_l if forward else blank_r
		leaf.position = still_rect.position
		leaf.size = still_rect.size
		leaf.pivot_offset = Vector2(still_rect.size.x if forward else 0.0, still_rect.size.y * 0.5))
	tw.tween_property(leaf, "scale:x", 1.0, ft).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(leaf, "modulate", Color.WHITE, ft)
	tw.tween_callback(func(): still.queue_free())
	tw.tween_property(leaf, "modulate:a", 0.0, 0.14 * speed)
	tw.tween_callback(func():
		leaf.queue_free()
		_busy = false
		_chain = _target != _spread
		if _chain:
			_flip_step())


# ================================================================ detalles gráficos estáticos

## Marco editorial de página: filete fino sepia, cantoneras y línea de pie (coste cero en reposo).
class _PageFrame extends Control:
	var is_left: bool = true

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ml := 18.0 if is_left else 28.0
		var mr := 28.0 if is_left else 18.0
		var mt := 14.0
		var mb := 12.0
		var r := Rect2(ml, mt, size.x - ml - mr, size.y - mt - mb)
		var line_col := Color(0.45, 0.33, 0.16, 0.22)
		var corner_col := Color(0.48, 0.34, 0.14, 0.42)
		draw_rect(r, line_col, false, 1.0)
		var tick := 9.0
		var corners := [
			[r.position, Vector2(tick, 0), Vector2(0, tick)],
			[Vector2(r.end.x, r.position.y), Vector2(-tick, 0), Vector2(0, tick)],
			[Vector2(r.position.x, r.end.y), Vector2(tick, 0), Vector2(0, -tick)],
			[r.end, Vector2(-tick, 0), Vector2(0, -tick)],
		]
		for c in corners:
			var p: Vector2 = c[0]
			draw_line(p, p + (c[1] as Vector2), corner_col, 1.6, true)
			draw_line(p, p + (c[2] as Vector2), corner_col, 1.6, true)
		var foot_y := size.y - 44.0
		draw_line(Vector2(r.position.x + 10.0, foot_y), Vector2(r.end.x - 10.0, foot_y), line_col, 1.0)


## Separador ornamental vectorial: regla fina dorada con rombo central y puntos.
class _RuleOrnament extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var cy := size.y * 0.5
		var cx := size.x * 0.5
		var half := minf(size.x * 0.46, 102.0)
		var rule_col := Color(0.54, 0.38, 0.14, 0.55)
		var gold := Color(0.56, 0.39, 0.12, 0.88)
		draw_line(Vector2(cx - half, cy), Vector2(cx - 14.0, cy), rule_col, 1.1, true)
		draw_line(Vector2(cx + 14.0, cy), Vector2(cx + half, cy), rule_col, 1.1, true)
		draw_circle(Vector2(cx - 10.0, cy), 1.6, rule_col, true, -1.0, true)
		draw_circle(Vector2(cx + 10.0, cy), 1.6, rule_col, true, -1.0, true)
		var d := PackedVector2Array([
			Vector2(cx, cy - 4.0),
			Vector2(cx + 4.0, cy),
			Vector2(cx, cy + 4.0),
			Vector2(cx - 4.0, cy),
		])
		draw_colored_polygon(d, gold)


## Aro interior grabado para el medallón de la ficha derecha.
class _MedallionRing extends Control:
	var accent: Color = Color("#7d5718"):
		set(v):
			accent = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var side := minf(size.x, size.y)
		if side <= 8.0:
			return
		var c := size * 0.5
		var r := side * 0.5 - 6.0
		var col := Color(accent.r, accent.g, accent.b, 0.32)
		draw_arc(c, r, 0.0, TAU, 48, col, 1.0, true)
		var tick := 3.5
		for a in [0.0, PI * 0.5, PI, PI * 1.5]:
			var dir := Vector2(cos(a), sin(a))
			draw_line(c + dir * (r - tick), c + dir * (r + 1.0), Color(accent.r, accent.g, accent.b, 0.45), 1.2, true)


## Indicador sutil de casilla fijada: esquinas en latón/tinta y filete interior.
class _SelectionFrame extends Control:
	var accent: Color = Color("#7d5718"):
		set(v):
			accent = v
			queue_redraw()
	var skip_top_left: bool = false:
		set(v):
			skip_top_left = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if size.x < 10.0 or size.y < 10.0:
			return
		var pad := 4.5
		var r := Rect2(pad, pad, size.x - pad * 2.0, size.y - pad * 2.0)
		var col := accent.darkened(0.08)
		col.a = 0.88
		var tick := minf(9.0, size.x * 0.16)
		var corners := [
			[Vector2(r.end.x, r.position.y), Vector2(-tick, 0), Vector2(0, tick)],
			[Vector2(r.position.x, r.end.y), Vector2(tick, 0), Vector2(0, -tick)],
			[r.end, Vector2(-tick, 0), Vector2(0, -tick)],
		]
		if not skip_top_left:
			corners.insert(0, [r.position, Vector2(tick, 0), Vector2(0, tick)])
		for c in corners:
			var p: Vector2 = c[0]
			draw_line(p, p + (c[1] as Vector2), col, 2.0, true)
			draw_line(p, p + (c[2] as Vector2), col, 2.0, true)


## Barra fina de progreso de descubrimiento del capítulo.
class _ProgressStrip extends Control:
	var ratio: float = 1.0:
		set(v):
			ratio = clampf(v, 0.0, 1.0)
			queue_redraw()
	var fill_color: Color = Color("#7d5718"):
		set(v):
			fill_color = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.45, 0.34, 0.17, 0.22), true)
		if ratio > 0.0:
			var fill_w := maxf(3.0, (size.x - 2.0) * ratio)
			draw_rect(Rect2(1.0, 1.0, fill_w, maxf(1.0, size.y - 2.0)), fill_color, true)
		draw_rect(r, Color(0.42, 0.30, 0.14, 0.42), false, 1.0)
