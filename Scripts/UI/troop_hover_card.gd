extends CanvasLayer
const Art := preload("res://Scripts/UI/supply_art.gd")

## Ficha rápida al dejar el ratón encima de una tropa del tablero (en la planificación y en combate):
## armas, munición, objetos y habilidades de un vistazo, sin abrir la ficha completa.
## No recibe ratón: el clic sigue abriendo la ficha de siempre. La crea battle.gd.

const HOVER_DELAY := 0.22        # s con el ratón quieto encima antes de salir
const TOUCH_HOLD_DELAY := 0.35   # s manteniendo pulsada una tropa en móvil antes de salir
const TOUCH_MOVE_TOLERANCE := 14.0
const CARD_W := 226.0            # ancho con una columna de habilidades
const CARD_W_WIDE := 348.0  # con dos columnas (muchas habilidades)
const TWO_COLUMNS_FROM := 6 # a partir de cuántas habilidades distintas se usan dos columnas
const MARGIN := 8.0
const SOFT := Color("#C8C8B8")
const SECTION := Color(0.78, 0.7, 0.44)

var _root: Control
var _panel: PanelContainer
var _box: VBoxContainer
var _hp: Label
var _troop: Node = null      # tropa bajo el ratón
var _built_for: Node = null  # tropa cuya ficha está construida
var _sig: String = ""
var _wait: float = 0.0
var _dirty: bool = false
## En táctil se activa al mantener pulsada una tropa 0,35 s y se oculta al soltar.
var _touch_only: bool = UiKit.is_touch()
var _touch_down: bool = false
var _touch_cancelled: bool = false
var _touch_press_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	layer = 6
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_panel = UiKit.panel(Color(0.075, 0.085, 0.11, 0.96), Color(0.78, 0.7, 0.44, 0.8), 8, 1, 9)
	_panel.name = "TroopHoverCard"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	_root.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 2)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_box)
	EventBus.roster_changed.connect(func() -> void: _dirty = true)
	EventBus.troop_leveled.connect(func(_c: TroopCard) -> void: _dirty = true)


func is_showing() -> bool:
	return _panel.visible


func _process(delta: float) -> void:
	if _touch_only:
		_process_touch(delta)
		return
	var t := _find_troop()
	if t != _troop:
		_troop = t
		_wait = 0.0
		_panel.visible = false
	if _troop == null:
		return
	_wait += delta / maxf(0.01, Engine.time_scale)
	if _wait < HOVER_DELAY:
		return
	_present_troop(_troop)


## Alternativa táctil al hover: mantener pulsado 0,35 s muestra la ficha rápida; soltar o arrastrar la oculta.
func _process_touch(delta: float) -> void:
	var pressed: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not pressed:
		_touch_down = false
		_touch_cancelled = false
		_troop = null
		_wait = 0.0
		_panel.visible = false
		return
	var vp := get_viewport()
	var mpos: Vector2 = vp.get_mouse_position()
	if not _touch_down:
		_touch_down = true
		_touch_cancelled = false
		_touch_press_pos = mpos
		_wait = 0.0
		_panel.visible = false
		var ui := vp.gui_get_hovered_control()
		if ui and ui.mouse_filter == Control.MOUSE_FILTER_STOP and ui.get_global_rect().has_point(mpos):
			_touch_cancelled = true
			_troop = null
			return
		_troop = _find_troop()
	if _touch_cancelled or _troop == null or not is_instance_valid(_troop) or _troop.is_queued_for_deletion() or _troop.is_dead:
		_panel.visible = false
		return
	var gsm := get_node_or_null("/root/GameStateManager")
	if (gsm and gsm.ui_blocking) or _troop.get("_moving_unit") == true or mpos.distance_to(_touch_press_pos) > TOUCH_MOVE_TOLERANCE:
		_touch_cancelled = true
		_troop = null
		_panel.visible = false
		return
	_wait += delta / maxf(0.01, Engine.time_scale)
	if _wait < TOUCH_HOLD_DELAY:
		return
	_troop.set_meta("hover_card_shown", true)
	_present_troop(_troop)


func _present_troop(t: Node) -> void:
	var sig := _signature(t)
	if _built_for != t or _dirty or sig != _sig:
		_rebuild(t)
		_built_for = t
		_sig = sig
		_dirty = false
	_update_live(t)
	_place(t)
	_panel.visible = true


## Tropa visible bajo el puntero (la más cercana dentro de su radio de agarre). null con un menú abierto,
## arrastrando una tropa o con el combate terminado.
func _find_troop() -> Node:
	var gsm := get_node_or_null("/root/GameStateManager")
	if gsm and gsm.ui_blocking:
		return null
	var battle := get_parent()
	if battle and battle.get("is_battle_over") == true and battle.get("victory_pending") != true:
		return null # ya está el cartel de victoria o derrota
	var vp := get_viewport()
	var world: Vector2 = vp.get_canvas_transform().affine_inverse() * vp.get_mouse_position()
	var best: Node = null
	var bd := INF
	for t in get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(t) or t.is_queued_for_deletion() or not ("card" in t):
			continue
		if t.has_meta("is_drag_preview") or (t.get("_moving_unit") == true if _touch_only else t.is_dragging):
			return null # se está colocando una tropa: nada de fichas por medio
		if t.is_dead or t.card == null or t.has_meta("summon") or not t.is_visible_in_tree():
			continue
		var d: float = t.global_position.distance_to(world)
		if d <= float(t._grab_radius) and d < bd:
			bd = d
			best = t
	return best


## Cambia cuando cambia algo de lo que enseña la ficha (así no se rehace en cada fotograma).
func _signature(t: Node) -> String:
	var c: TroopCard = t.card
	var w: WeaponData = t.get_active_weapon()
	return "%d|%s|%d|%d|%d|%s|%d|%s" % [c.level, w.id if w else "", c.weapons.size(), c.items.size(), c.skills.size(),
			c.ammo.id if c.ammo else "", c.training_ranks, str(t.is_battle_started)]


func _rebuild(t: Node) -> void:
	for ch in _box.get_children():
		_box.remove_child(ch)
		ch.queue_free()
	var card: TroopCard = t.card
	var enemy: bool = t.team == t.Team.ENEMY
	# Habilidades agrupadas (las repetidas salen como ×N), en el orden en que las ganó
	var order: Array[SkillData] = []
	var count := {}
	for s in card.skills:
		if s == null:
			continue
		if not count.has(s.id):
			order.append(s)
		count[s.id] = int(count.get(s.id, 0)) + 1
	var wide: bool = order.size() >= TWO_COLUMNS_FROM
	var width: float = CARD_W_WIDE if wide else CARD_W
	_panel.custom_minimum_size = Vector2(width, 0)
	var inner: float = width - 20.0

	# Cabecera: nombre, nivel, especialidad y vida
	var title := UiKit.label("%s%s  ·  Nv. %d" % ["☠ " if card.is_boss else "", card.unit_name, card.level], 15, UiKit.TEXT)
	_clip(title, inner)
	_box.add_child(title)
	var sub := UiKit.icon_label(Art.for_entry(card.specialty), UiKit.specialty_text(card) + ("  ·  enemigo" if enemy else ""), 12,
			UiKit.DOWN if enemy and card.specialty == null else UiKit.specialty_color(card))
	_clip(sub.get_meta("label"), inner - (25.0 if card.specialty else 0.0))
	_box.add_child(sub)
	var health_row := UiKit.icon_label(Art.icon("health"), "", 12, UiKit.HEALTH)
	_hp = health_row.get_meta("label")
	_box.add_child(health_row)

	# Armas (las que no lleva en la mano, atenuadas) y munición especial
	_section("ARMAS")
	var active: WeaponData = t.get_active_weapon()
	for w in card.weapons:
		if w == null:
			continue
		var lv: int = card.get_weapon_level(w)
		var txt: String = w.display_name + ("  ★%d" % lv if lv > 1 else "")
		var col: Color = UiKit.rarity_color(w.rarity)
		if w != active:
			# La que no lleva en la mano va atenuada (así el nombre largo de la principal nunca se corta)
			txt += " · guardada"
			col = Color(col, 0.6)
		var row := UiKit.icon_label(w.get_icon(), txt, 13, col)
		_clip(row.get_meta("label"), inner - 28.0)
		_box.add_child(row)
	if card.ammo:
		_item_line(card.ammo, "Munición · " + card.ammo.display_name, inner)

	# Objetos
	_section("OBJETOS  %d/%d" % [card.items.size(), TroopCard.MAX_ITEM_SLOTS])
	if card.items.is_empty():
		_line("—  ninguno", UiKit.MUTED, inner)
	for it in card.items:
		if it:
			_item_line(it, it.display_name, inner)

	# Habilidades (con el símbolo de su categoría)
	_section("HABILIDADES  %d" % card.skills.size())
	if order.is_empty() and card.training_ranks <= 0:
		_line("—  ninguna", UiKit.MUTED, inner)
	else:
		var grid := GridContainer.new()
		grid.columns = 2 if wide else 1
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 1)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(grid)
		var cell_w: float = (inner - 10.0) * 0.5 if wide else inner
		for s in order:
			var n: int = int(count[s.id])
			grid.add_child(_skill_cell(s, n, cell_w))
		if card.training_ranks > 0:
			var train_l := UiKit.icon_label(Art.icon("training"), "Entrenamiento ×%d" % card.training_ranks, 12, Color(0.45, 0.9, 0.75))
			_clip(train_l.get_meta("label"), cell_w - 25.0)
			grid.add_child(train_l)
	if not enemy and not t.is_battle_started:
		var hint := UiKit.label("Toca: ficha completa" if _touch_only else "Clic: ficha completa", 10, Color(UiKit.MUTED, 0.75))
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_box.add_child(hint)
	_panel.reset_size()


func _item_line(it: ItemData, text: String, w: float) -> void:
	var row := UiKit.icon_label(Art.icon(it.id), text, 12, UiKit.rarity_color(it.rarity))
	_clip(row.get_meta("label"), w - 25.0)
	_box.add_child(row)


func _skill_cell(s: SkillData, n: int, w: float) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := CategoryBadge.make(int(s.category), 15.0)
	badge.tooltip_text = ""
	h.add_child(badge)
	h.add_child(UiKit.icon_rect(Art.icon(s.id), 16))
	var l := UiKit.label("%s%s" % [s.display_name, " ×%d" % n if n > 1 else ""], 12, UiKit.rarity_color(s.rarity))
	_clip(l, w - 39.0)
	h.add_child(l)
	return h


func _section(text: String) -> void:
	var l := UiKit.label(text, 10, SECTION)
	l.custom_minimum_size.y = 17
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_box.add_child(l)


func _line(text: String, color: Color, w: float) -> void:
	var l := UiKit.label(text, 12, color)
	_clip(l, w)
	_box.add_child(l)


## Ancho fijo y puntos suspensivos: un nombre largo no ensancha la ficha.
func _clip(l: Label, w: float) -> void:
	l.custom_minimum_size.x = w
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


## Vida (la actual en combate) y DPS estimado con el arma que lleva en la mano.
func _update_live(t: Node) -> void:
	if _hp == null or not is_instance_valid(_hp):
		return
	var dps: float = float(t.stats.get("dps", 0.0))
	if t.is_battle_started:
		_hp.text = "%d / %d   ·   DPS %.1f" % [ceili(maxf(0.0, t.health)), roundi(t.get_max_health()), dps]
	else:
		_hp.text = "%d   ·   DPS %.1f" % [roundi(t.get_max_health()), dps]


## Al lado de la tropa (a la derecha; a la izquierda si no cabe) y siempre dentro de la pantalla.
func _place(t: Node) -> void:
	var vp := get_viewport()
	var at: Vector2 = vp.get_canvas_transform() * t.global_position
	var sz: Vector2 = _panel.get_combined_minimum_size()
	var view: Vector2 = vp.get_visible_rect().size
	var gap: float = float(t._grab_radius) + 12.0
	var x: float = at.x + gap
	if x + sz.x > view.x - MARGIN:
		x = at.x - gap - sz.x
	var y: float = clampf(at.y - sz.y * 0.5, MARGIN, maxf(MARGIN, view.y - sz.y - MARGIN))
	_panel.position = Vector2(maxf(MARGIN, x), y)
