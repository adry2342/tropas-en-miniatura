extends CanvasLayer
## Órdenes doradas: un toque y se cumplen, sin parar el combate. El juego elige el objetivo con una regla fija
## y el botón lo enseña antes de pulsar. Una por ronda; la usada descansa dos rondas.
const Art = preload("res://Scripts/UI/supply_art.gd")
const FX = preload("res://Scripts/Battle/order_fx.gd")
## Orden en la barra y en el Códice: proteger, frenar, rescatar y, la última, la arriesgada.
const IDS := ["ultimo_en_pie", "tiempo_bala", "cambio_sitio", "ruleta_rusa"]
const REST_ROUNDS := 2
const INK := Color("231e32")
const HONEY := Color("ffbf30")
const RED := Color("ff8a70")
const FLAG_RADIUS := 180.0
const FLAG_TIME := 4.0
const SLOW_TIME := 3.0
const SWAP_TIME := 2.0
## El relevo solo tiene sentido si uno está claramente más herido y más cerca del enemigo.
const SWAP_MIN_WOUND := 0.1
const SWAP_MIN_GAP := 20.0
const PURSE_ROOM := 206.0 # a la izquierda está el contador de monedas

var bar := HBoxContainer.new()
var buttons := {} # id -> [botón, portador, rótulo pequeño]
var used := false
var duel_view: Control
var _refresh := 0.0


func _ready() -> void:
	layer = 52
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -8
	bar.add_theme_constant_override("separation", 8)
	for id in IDS:
		for u in get_tree().get_nodes_in_group("troops"):
			if _real(u) and u.team == 0 and u.card.has_skill(id):
				_add_button(u, GameContent.find_skill(id))
				break
	if buttons.is_empty() and not GameStateManager.endless_active:
		queue_free()
		return
	_update_buttons()


func _real(u) -> bool:
	return is_instance_valid(u) and not u.is_queued_for_deletion() and not u.is_dead and u.card != null \
			and not u.has_meta("summon") and not u.has_meta("is_drag_preview") and not u.has_meta("decoy_hits")


# ================================================================ a quién afecta

## Tropas a las que afectaría la orden si se pulsara ahora. Vacío = no se puede usar.
func targets(id: String) -> Array:
	var unit := _carrier(id)
	if not _real(unit) or not unit.card.has_skill(id) or unit.effects == null:
		return []
	match id:
		"ultimo_en_pie":
			var near: Array = unit.effects.sk._real_allies(false).filter(func(a):
				return a.global_position.distance_to(unit.global_position) <= FLAG_RADIUS)
			near.sort_custom(func(a, b):
				return unit.global_position.distance_squared_to(a.global_position) < unit.global_position.distance_squared_to(b.global_position))
			return [unit] + near.slice(0, 2)
		"tiempo_bala":
			return _foes(unit).slice(0, 2)
		"cambio_sitio":
			var ally := _relief(unit)
			return [ally] if ally else []
		"ruleta_rusa":
			if unit.minimoto or _protected(unit):
				return []
			return _foes(unit).filter(func(f): return not f.card.is_boss and not _protected(f)).slice(0, 1)
	return []


## Enemigos a la vista, del más peligroso al menos.
func _foes(unit: Node) -> Array:
	var foes: Array = unit.effects.sk._enemies().filter(func(f): return _real(f) and unit._is_valid_target(f))
	foes.sort_custom(func(a, b): return a.threat_value() > b.threat_value())
	return foes


func _protected(u: Node) -> bool:
	if u.effects == null:
		return true
	var tac = u.effects.tactics
	return u.guard_left > 0 or u.effects.sp._shield_left > 0 or tac.flag_left > 0 or tac.swap_left > 0 \
			or u.feign_left > 0 or u.doom_left > 0 or u.is_unseen()


func _can_move(u: Node) -> bool:
	return u.effects != null and u.effects.sp._entry_left <= 0 and u._blast_time <= 0 and not u._lying \
			and not u.is_busy() and u.field_rect(get_tree()).grow(1).has_point(u.global_position)


## Aliado con el que más conviene relevarse: el más herido de los dos debe acabar más lejos del enemigo.
func _relief(unit: Node) -> Node:
	if not _can_move(unit):
		return null
	var foes := _foes(unit)
	if foes.is_empty():
		return null
	var best: Node = null
	var best_gain := 0.0
	for ally in unit.effects.sk._real_allies(false):
		if ally == unit or not _real(ally) or not _can_move(ally):
			continue
		var wound: float = ally.health / ally.get_max_health() - unit.health / unit.get_max_health()
		var gap := _exposure(ally, foes) - _exposure(unit, foes)
		if absf(wound) >= SWAP_MIN_WOUND and absf(gap) >= SWAP_MIN_GAP and wound * gap > best_gain:
			best_gain = wound * gap
			best = ally
	return best


func _exposure(u: Node, foes: Array) -> float:
	var near := INF
	for f in foes:
		near = minf(near, u.global_position.distance_to(f.global_position))
	return near


# ================================================================ botones

func _add_button(u: Node, s: SkillData) -> void:
	var risky := s.id == "ruleta_rusa"
	var b := Button.new()
	b.name = s.id
	b.custom_minimum_size = Vector2(188, 54)
	b.focus_mode = Control.FOCUS_NONE
	var edge := RED if risky else HONEY
	var looks := {"normal": Color("1c2740"), "hover": Color("2d3d60"), "pressed": Color("121a2c"), "disabled": Color("1c2740")}
	for look in looks:
		b.add_theme_stylebox_override(look, UiKit.style(looks[look], edge, 14, 3, 4))
	UiKit.bind_button_sfx(b)
	bar.add_child(b)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	var icon := UiKit.icon_rect(Art.icon(s.id), 40)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", -2)
	row.add_child(texts)
	var title := UiKit.label(s.display_name, 16, edge)
	var info := UiKit.label("", 12, Color.WHITE)
	for l in [title, info]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		texts.add_child(l)
	b.tooltip_text = "%s · %s" % [u.card.unit_name, s.description]
	b.pressed.connect(use.bind(s.id))
	buttons[s.id] = [b, u, info]
	b.pivot_offset = b.custom_minimum_size / 2
	b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) \
			.tween_property(b, "scale", Vector2.ONE, 0.28).from(Vector2.ONE * 0.6)


func _rest_left(id: String) -> int:
	return maxi(0, int(GameStateManager.order_ready.get(id, 0)) - GameStateManager.current_stage)


func _carrier(id: String) -> Node:
	if buttons.has(id):
		var current = buttons[id][1]
		if _real(current) and current.card.has_skill(id):
			return current
	for candidate in get_tree().get_nodes_in_group("troops"):
		if _real(candidate) and candidate.team == 0 and candidate.card.has_skill(id):
			if buttons.has(id):
				buttons[id][1] = candidate
				buttons[id][0].tooltip_text = "%s · %s" % [candidate.card.unit_name, GameContent.find_skill(id).description]
			else:
				_add_button(candidate, GameContent.find_skill(id))
			return candidate
	return null


func _update_buttons() -> void:
	for id in IDS:
		var u := _carrier(id)
		if not buttons.has(id):
			continue
		var b: Button = buttons[id][0]
		b.visible = u != null
		if not b.visible:
			continue
		var rest := _rest_left(id)
		var who := targets(id) if rest == 0 else []
		b.disabled = who.is_empty()
		b.modulate = Color(1, 1, 1, 0.55) if b.disabled else Color.WHITE
		buttons[id][2].text = "Lista en la ronda %d" % int(GameStateManager.order_ready[id]) if rest > 0 else _caption(id, u, who)


## Qué pasará al pulsar, con nombres.
func _caption(id: String, u: Node, who: Array) -> String:
	match id:
		"ultimo_en_pie":
			return "Protege a %d" % who.size() if who.size() > 1 else "Protege a " + u.card.unit_name
		"tiempo_bala":
			if who.is_empty():
				return "Nadie a la vista"
			return "Frena a 2 rivales" if who.size() > 1 else "Frena a " + who[0].card.unit_name
		"cambio_sitio":
			return "Nadie en apuros" if who.is_empty() else "%s ⇄ %s" % [u.card.unit_name, who[0].card.unit_name]
		_:
			return "Sin rival posible" if who.is_empty() else "50 % · contra " + who[0].card.unit_name


func _process(dt: float) -> void:
	if get_parent().is_battle_over and not is_instance_valid(duel_view):
		queue_free()
		return
	if used:
		return
	bar.visible = not get_tree().paused and not GameStateManager.ui_blocking
	_refresh -= dt
	if _refresh <= 0.0:
		_refresh = 0.15
		_update_buttons()
	bar.pivot_offset = bar.size * Vector2(0.5, 1.0)
	var room: float = PURSE_ROOM + UiKit.safe_margins(get_viewport()).left
	bar.scale = Vector2.ONE * minf(1.0, (get_viewport().get_visible_rect().size.x - 2.0 * room) / maxf(1.0, bar.size.x))


func _input(event: InputEvent) -> void:
	# El duelo es la única orden que detiene el combate, menos de tres segundos: Escape no debe abrir el menú encima.
	if is_instance_valid(duel_view) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if is_instance_valid(duel_view):
		PauseMenu.cancel_transition()


# ================================================================ cumplir la orden

func use(id: String) -> void:
	if used or get_tree().paused or get_parent().is_battle_over or _rest_left(id) > 0:
		return
	var who := targets(id)
	if who.is_empty():
		_update_buttons()
		return
	var previous = GameStateManager.order_ready.get(id)
	GameStateManager.order_ready[id] = GameStateManager.current_stage + REST_ROUNDS + 1
	if GameStateManager._can_persist() and not GameStateManager.save_run():
		if previous == null:
			GameStateManager.order_ready.erase(id)
		else:
			GameStateManager.order_ready[id] = previous
		UiKit.show_tip_popup(buttons[id][0], "Error al guardar. Vuelve a dar la orden.")
		return
	used = true
	var unit: Node = buttons[id][1]
	for pair in buttons.values():
		pair[0].disabled = true
	bar.create_tween().tween_property(bar, "modulate:a", 0.0, 0.18)
	if id != "ruleta_rusa":
		_announce(unit, GameContent.find_skill(id))
	match id:
		"ultimo_en_pie": _flag(unit, who)
		"tiempo_bala": _slow(who)
		"cambio_sitio": _swap(unit, who[0])
		"ruleta_rusa": await _duel(unit, who[0])
	await get_tree().create_timer(1.2, true, false, true).timeout
	queue_free()


## Cartela breve arriba con quién da la orden. No tapa el suelo ni para el combate.
func _announce(u: Node, s: SkillData) -> void:
	var ribbon := UiKit.panel(Color("26344bf2"), HONEY, 14, 3, 6)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ribbon)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	ribbon.add_child(row)
	var face := UiKit.icon_rect(null, 46)
	row.add_child(face)
	UiKit.mount_portrait(face, u.card, 44)
	var title := UiKit.label("¡%s!" % s.display_name, 24, HONEY)
	title.add_theme_font_override("font", UiKit.face(true))
	row.add_child(title)
	row.add_child(UiKit.icon_rect(Art.icon(s.id), 40))
	ribbon.reset_size()
	var width := get_viewport().get_visible_rect().size.x
	var x := (width - ribbon.size.x) / 2
	ribbon.position = Vector2(-ribbon.size.x, 58)
	Audio.sfx(&"level_up", -6.0)
	var tw := ribbon.create_tween()
	tw.tween_property(ribbon, "position:x", x, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(ribbon, "position:x", width + 20, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(ribbon.queue_free)


func _effect(id: String, at: Vector2) -> Node2D:
	var fx := FX.new()
	fx.order = id
	fx.z_index = 32
	get_parent().add_child(fx)
	fx.global_position = at
	return fx


func _mark(id: String, who: Node, time: float) -> void:
	var fx := FX.new()
	fx.order = "marca"
	fx.icon = Art.icon(id)
	fx.who = who
	fx.life = time
	fx.z_index = 32
	get_parent().add_child(fx)


func _flag(unit: Node, who: Array) -> void:
	_effect("ultimo_en_pie", unit.global_position + Vector2(0, unit._figure_height() * 0.42))
	for a in who:
		a.suppressed_left = 0
		a.effects.tactics.flag_left = FLAG_TIME
		_mark("ultimo_en_pie", a, FLAG_TIME)


func _slow(who: Array) -> void:
	for foe in who:
		foe.effects.tactics.slow = 0.15 if foe.card.is_boss else 0.30
		foe.effects.tactics.slow_left = SLOW_TIME
		foe.update_visuals()
		_mark("tiempo_bala", foe, SLOW_TIME)


func _swap(unit: Node, other: Node) -> void:
	var from: Vector2 = unit.global_position
	var lane: float = unit.home_y
	unit.home_y = other.home_y
	other.home_y = lane
	unit.trade_place(other.global_position)
	other.trade_place(from)
	for a in [unit, other]:
		a.effects.tactics.swap_shield = a.add_shield(a.get_max_health() * 0.08)
		a.effects.tactics.swap_left = SWAP_TIME
		_mark("cambio_sitio", a, SWAP_TIME)


func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


## Duelo a cara o cruz: el combate se detiene mientras el tambor da una vuelta y media o más y la bala se para
## delante de quien pierde (unos 2,6 s).
func _duel(a: Node, b: Node) -> void:
	PauseMenu.begin_transition()
	duel_view = ColorRect.new()
	duel_view.color = Color("101428ad")
	add_child(duel_view)
	duel_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var duel := HBoxContainer.new()
	duel.add_theme_constant_override("separation", 18)
	duel_view.add_child(duel)
	duel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	duel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	duel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var drum := FX.new()
	drum.order = "ruleta_rusa"
	var hub := Control.new()
	hub.custom_minimum_size = Vector2(152, 152)
	var tiles := []
	for actor in [a, b]:
		var tile := UiKit.panel(UiKit.PANEL, HONEY if actor == a else RED, 18, 4, 10)
		duel.add_child(tile)
		var stack := VBoxContainer.new()
		tile.add_child(stack)
		var face := UiKit.icon_rect(null, 90)
		stack.add_child(face)
		UiKit.mount_portrait(face, actor.card, 84)
		stack.add_child(UiKit.label(actor.card.unit_name, 16))
		tiles.append(tile)
		if actor == a:
			duel.add_child(hub)
			hub.add_child(drum)
			drum.position = Vector2(76, 76)
	await get_tree().process_frame
	duel.pivot_offset = duel.size / 2
	duel.scale = Vector2.ONE * minf(1.0, (duel_view.size.x - 16) / duel.size.x)
	for tile in tiles:
		tile.pivot_offset = tile.size / 2
	var a_loses := randi() % 2 == 0
	drum.spin(-1 if a_loses else 1)
	var gap := 0
	while drum.spinning():
		await get_tree().process_frame
		# La luz pasa de un retrato a otro con la bala, sin saltos.
		var lean := cos(drum.bullet)
		for i in 2:
			var near := 0.5 + 0.5 * lean * (-1 if i == 0 else 1)
			tiles[i].modulate = Color("83869d").lerp(Color.WHITE, near)
			tiles[i].scale = Vector2.ONE * (1.0 + 0.07 * near)
		if int(drum.bullet / (PI / 3)) != gap:
			gap = int(drum.bullet / (PI / 3))
			Audio.sfx(&"ui_click", -8.0)
	await _wait(0.25)
	drum.fire()
	tiles[0 if a_loses else 1].modulate = Color("ff906c")
	await _wait(0.5)
	var loser: Node = a if a_loses else b
	var winner: Node = b if a_loses else a
	duel_view.queue_free()
	duel_view = null
	PauseMenu.end_transition()
	if _real(loser):
		loser.last_attacker = winner
		loser.show_text("¡BANG!", Color.ORANGE_RED, 19, -18)
		loser.die()
		if _real(winner):
			winner.kills += 1
			winner.effects.on_kill(loser)
