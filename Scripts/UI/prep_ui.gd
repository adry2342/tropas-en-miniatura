extends CanvasLayer
## Botones de la fase de planificación, en el pasillo central, y una pista si el tablero está vacío.
## La gestión del ejército vive en troop_roster_ui.gd y troop_detail_panel.gd.

@onready var start_button: Button = $Control/StartButton

@onready var shop_button: Button = $Control/ShopButton
@onready var resources_label: Label = $Control/ResourcesChip/Label

var _refresh_pending: bool = false
var _hint: Label


func _ready() -> void:
	_apply_style()
	_setup_bike_button()
	get_viewport().size_changed.connect(_place_buttons)
	_place_buttons()
	start_button.pressed.connect(_on_start_button_pressed)
	UiKit.bind_tap_tip(start_button, "", true)
	shop_button.pressed.connect(_on_shop_pressed)
	shop_button.tooltip_text = "Compra equipo y tropas, renueva ofertas y vende objetos"
	if GameStateManager.endless_active:
		shop_button.tooltip_text = "Compra y vende equipo"
		get_parent().call_deferred("add_child", preload("res://Scripts/UI/endless_hud.gd").new())
	
	var bus = get_node_or_null("/root/EventBus")
	if bus:
		bus.battle_fight_started.connect(_on_battle_fight_started)
		bus.roster_changed.connect(_request_update)
		bus.roster_changed.connect(_update_resources)
		bus.coins_changed.connect(_on_resources_changed)
		bus.command_points_changed.connect(_on_resources_changed)
	
	get_tree().node_added.connect(_on_tree_changed)
	get_tree().node_removed.connect(_on_tree_changed)
	_request_update()
	_update_resources()


## En el pasillo central, fuera de ambas zonas. Con la interfaz ampliada encogen lo justo para no tapar casillas.
func _place_buttons() -> void:
	if not is_inside_tree(): # el combate se está cerrando
		return
	var touch := UiKit.is_touch()
	var zoom := DeploymentGrid.view_transform(get_viewport().get_visible_rect().size).get_scale().x
	var k := minf(1.0, 1.1 * zoom)
	var terrain = get_parent().get("hazards")
	var gap := -1
	var center := 0.0
	if terrain and terrain.center_y > 0.0:
		# Abrir un hueco entre botones sin cambiar el tamaño de las zonas táctiles.
		center = (terrain.center_y - DeploymentGrid.FIELD.y * 0.5) * zoom
		gap = clampi(roundi((terrain.center_y - 236.0) / 72.0), 0, 4)
	var controls: Array[Control] = [$Control/ResourcesChip, shop_button, start_button, bike_button]
	var y := -78.0 if touch else -70.0 # empieza ya en el suelo (borde lejano: −118), sin tapar el horizonte
	for idx in controls.size():
		var control := controls[idx]
		var h := 52.0 if control in [shop_button, start_button] else (44.0 if touch or control == bike_button else 30.0)
		control.custom_minimum_size = Vector2(176, h)
		control.set_anchors_preset(Control.PRESET_CENTER)
		control.scale = Vector2.ONE * k
		control.offset_left = -88 * k
		control.offset_right = control.offset_left + 176
		control.offset_top = y * k
		if gap >= 0:
			var margin := 48.0 * zoom
			if idx < gap:
				control.offset_top = minf(control.offset_top, center - margin - (h + 60 * (gap - idx - 1)) * k)
			else:
				control.offset_top = maxf(control.offset_top, center + margin + 60 * (idx - gap) * k)
		control.offset_bottom = control.offset_top + h
		y += h + 8


func _apply_style() -> void:
	start_button.text = "¡Combatir!"
	shop_button.text = "Intendencia"
	for btn in [start_button,shop_button]:
		btn.add_theme_font_override("font",UiKit.face(true))
		btn.add_theme_constant_override("outline_size",4)
		btn.add_theme_color_override("font_outline_color",UiKit.INK)
	resources_label.add_theme_font_override("font",UiKit.face())
	var base := Color(0.72, 0.2, 0.13)
	var states := {
		"normal": UiKit.style(base, Color(1.0, 0.72, 0.4, 0.9), 10, 2, 8),
		"hover": UiKit.style(base.lightened(0.15), Color(1.0, 0.85, 0.55), 10, 2, 8),
		"pressed": UiKit.style(base.darkened(0.2), Color(1.0, 0.72, 0.4, 0.9), 10, 2, 8),
		"disabled": UiKit.style(Color(0.2, 0.21, 0.24, 0.92), Color(0.35, 0.37, 0.42, 0.8), 10, 2, 8),
		"focus": UiKit.style(Color(0, 0, 0, 0), Color(1.0, 0.85, 0.55, 0.6), 10, 1, 8),
	}
	for k in states:
		start_button.add_theme_stylebox_override(k, states[k])
	start_button.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	start_button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	start_button.add_theme_color_override("font_disabled_color", Color(0.55, 0.57, 0.62))
	UiKit.bind_button_sfx(start_button)
	UiKit.bind_disabled_error_sfx(start_button)


	# Intendencia: espejo de ¡COMBATIR! en tono dorado/ocre militar
	var ocre := Color(0.52, 0.38, 0.1)
	var shop_states := {
		"normal": UiKit.style(ocre, Color(0.95, 0.8, 0.4, 0.9), 10, 2, 8),
		"hover": UiKit.style(ocre.lightened(0.15), Color(1.0, 0.9, 0.55), 10, 2, 8),
		"pressed": UiKit.style(ocre.darkened(0.2), Color(0.95, 0.8, 0.4, 0.9), 10, 2, 8),
		"disabled": UiKit.style(Color(0.2, 0.21, 0.24, 0.92), Color(0.35, 0.37, 0.42, 0.8), 10, 2, 8),
		"focus": UiKit.style(Color(0, 0, 0, 0), Color(1.0, 0.9, 0.55, 0.6), 10, 1, 8),
	}
	for k in shop_states:
		shop_button.add_theme_stylebox_override(k, shop_states[k])
	shop_button.add_theme_color_override("font_color", Color(1, 0.96, 0.8))
	shop_button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	UiKit.bind_button_sfx(shop_button)
	var chip: Control = get_node_or_null("Control/ResourcesChip")
	if chip:
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		UiKit.bind_tap_tip(chip, "💰 Monedas: se ganan por cada baja enemiga y al vencer. Compran equipo y reclutas en la Intendencia.\n⭐ Puntos de Mando: se ganan al vencer una ronda. Suben de nivel a tus tropas (panel de la tropa).")
		chip.add_theme_stylebox_override("panel", UiKit.style(Color(0.075, 0.085, 0.11, 0.86), Color(0.78, 0.7, 0.44, 0.6), 10, 1, 4))
	resources_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))


func _on_resources_changed(_total: int, _delta: int) -> void:
	_update_resources()


## Ficha compacta con monedas y Puntos de Mando.
func _update_resources() -> void:
	var gsm = get_node_or_null("/root/GameStateManager")
	resources_label.text = "%d monedas  ·  %d PM" % [gsm.coins if gsm else 0, gsm.command_points if gsm else 0]


func _on_shop_pressed() -> void:
	if _choice_pending():
		return
	EventBus.shop_requested.emit("equipo")


func _on_tree_changed(node: Node) -> void:
	if node.is_in_group("troops") or node is CharacterBody2D:
		_request_update()


func _request_update() -> void:
	if _refresh_pending:
		return
	_refresh_pending = true
	call_deferred("_update_start_button")


func _update_start_button() -> void:
	_refresh_pending = false
	# La llamada diferida puede llegar cuando la escena de batalla ya ha salido del árbol (cambio de escena)
	if not is_inside_tree():
		return
	var deployed: int = 0
	for troop in get_tree().get_nodes_in_group("troops"):
		if is_instance_valid(troop) and not troop.is_queued_for_deletion() \
				and troop.team == troop.Team.PLAYER and not troop.has_meta("is_drag_preview"):
			deployed += 1
	start_button.disabled = deployed == 0 or (GameStateManager.endless_active and deployed != GameStateManager.MAX_DEPLOYED_TROOPS)
	_show_hint(deployed == 0)
	_update_bike_button()
	start_button.tooltip_text = "" if deployed > 0 else "Despliega al menos una tropa para combatir"


## Solo cuando no hay nadie en el tablero: un aviso sobre la propia zona, que se va al colocar a alguien.
func _show_hint(on: bool) -> void:
	if _hint == null:
		if not on:
			return
		_hint = UiKit.label("Arrastra aquí tus tropas", 20, Color(1.0, 0.95, 0.8))
		_hint.add_theme_font_override("font", UiKit.face(true))
		_hint.add_theme_color_override("font_outline_color", UiKit.INK)
		_hint.add_theme_constant_override("outline_size", 7)
		_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Control.add_child(_hint)
		var pulse := _hint.create_tween().set_loops()
		pulse.tween_property(_hint, "modulate:a", 0.55, 1.1).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(_hint, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	_hint.visible = on and ProfileManager.battle_tutorial_done
	var grid := get_tree().get_first_node_in_group("deployment_grid") as DeploymentGrid
	if grid:
		var zone: Rect2 = grid.get_canvas_transform() * grid.get_player_rect()
		_hint.size = Vector2(zone.size.x, 40)
		_hint.position = Vector2(zone.position.x, zone.position.y if get_parent().get("hazards") else zone.get_center().y)


func _on_battle_fight_started() -> void:
	hide()
	queue_free()


## true si hay una elección de mejora abierta (no se puede combatir ni abrir la Intendencia mientras tanto).
func _choice_pending() -> bool:
	for m in get_tree().get_nodes_in_group("level_up_modal"):
		if is_instance_valid(m) and m.is_open():
			return true
	return false


# ================================================================ minimoto

## Va bajo «¡Combatir!» y solo sale con un Mecánico de rango I en el tablero. Cada toque pasa al siguiente:
## todos a pie → en moto el primero → en moto el segundo… Se recuerda en las rondas siguientes.
var bike_button := Button.new()
signal deployment_started
var mounting := false


func _setup_bike_button() -> void:
	bike_button.name = "BikeButton"
	bike_button.visible = false
	bike_button.clip_text = true
	bike_button.add_theme_font_override("font", UiKit.face())
	bike_button.add_theme_font_size_override("font_size", 16)
	UiKit.style_button(bike_button, Color("26344b"), Color("89e5e9"), Color.WHITE, 10, 6)
	UiKit.bind_button_sfx(bike_button)
	bike_button.tooltip_text = "A pie: el Mecánico empieza con la torreta montada, da un escudo a un aliado y guarda repuestos.\nEn moto: carga hasta tener al enemigo a tiro y monta la torreta allí, sin escudo ni repuestos."
	bike_button.pressed.connect(_next_pilot)
	$Control.add_child(bike_button)


func _pilots() -> Array:
	if ProfileManager.get_rank("mecanico") < 1:
		return []
	return get_tree().get_nodes_in_group("troops").filter(func(u):
		return u.team == 0 and not u.has_meta("is_drag_preview") and not u.is_queued_for_deletion() \
				and u.card and u.card.specialty and u.card.specialty.id == "mecanico" and u.rig)


## El piloto elegido, si sigue en el tablero.
func _pilot() -> Node:
	for u in _pilots():
		if u.card == GameStateManager.bike_card:
			return u
	return null


func _next_pilot() -> void:
	var pilots := _pilots()
	var i := pilots.find(_pilot()) + 1
	GameStateManager.bike_card = pilots[i].card if i < pilots.size() else null
	if i < pilots.size():
		pilots[i].show_text("¡En moto!", Color("89e5e9"), 15)
	_update_bike_button()


func _update_bike_button() -> void:
	bike_button.visible = not _pilots().is_empty()
	var pilot := _pilot()
	bike_button.text = "En moto: " + pilot.card.unit_name if pilot else "Mecánico: a pie"


func _on_start_button_pressed() -> void:
	if _choice_pending() or mounting or start_button.disabled:
		return
	mounting = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Control.hide()
	var battle = get_parent()
	var tree := get_tree()
	tree.paused = true
	tree.call_group("deployment_roster", "hide")
	battle.get_grid().hide()
	if is_instance_valid(battle.heatmap):
		battle.heatmap.hide()
	if is_instance_valid(battle.intel_label):
		battle.intel_label.hide()
	var hover = battle.get_node_or_null("TroopHoverCard")
	var restore_hover: bool = hover != null and hover.visible
	if restore_hover:
		hover.hide()
	deployment_started.emit()
	var pilot := _pilot()
	var entries := []
	for unit in tree.get_nodes_in_group("troops"):
		if unit.has_meta("is_drag_preview") or unit.is_queued_for_deletion() or unit.is_dead:
			continue
		for child in unit.get_children():
			if child is Control:
				child.hide()
		if unit == pilot:
			unit.hide()
			continue
		unit.show()
		unit.play_deployment()
		if unit.deployment_entry:
			entries.append(unit)
	# El piloto, más rápido, alcanza su casilla justo al terminar el resto del equipo.
	if pilot:
		var bike := preload("res://Scripts/Battle/minimoto.gd").new()
		pilot.minimoto = bike
		pilot.chose_bike = true
		bike.prepare(pilot)
		var duration := preload("res://Scripts/Troops/deployment_entry.gd").DURATION
		var drive_time := maxf(160.0, pilot.global_position.x + 60.0) / bike.ENTRY_SPEED
		await tree.create_timer(maxf(0, duration - drive_time)).timeout
		if not is_inside_tree():
			return
		pilot.show()
		await bike.drive_in()
		if not is_inside_tree():
			return
	while entries.any(func(unit): return is_instance_valid(unit) and unit.deployment_entry != null):
		await tree.process_frame
		if not is_inside_tree():
			return
	if restore_hover:
		hover.show()
	mounting = false
	tree.paused = false
	_fight()


func _input(event: InputEvent) -> void:
	if mounting and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if mounting and get_tree().paused:
		get_tree().paused = false


func _fight() -> void:
	var bus = get_node_or_null("/root/EventBus")
	if bus:
		bus.battle_fight_started.emit()
