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
	get_viewport().size_changed.connect(_place_buttons)
	_place_buttons()
	start_button.pressed.connect(_on_start_button_pressed)
	UiKit.bind_tap_tip(start_button, "", true)
	shop_button.pressed.connect(_on_shop_pressed)
	shop_button.tooltip_text = "Compra equipo y tropas, renueva ofertas y vende objetos"
	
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
	var k := minf(1.0, 1.1 * DeploymentGrid.view_transform(get_viewport().get_visible_rect().size).get_scale().x)
	var y := -78.0 if touch else -70.0 # empieza ya en el suelo (borde lejano: −118), sin tapar el horizonte
	for control: Control in [$Control/ResourcesChip, shop_button, start_button]:
		var h := (44.0 if touch else 30.0) if control == $Control/ResourcesChip else 52.0
		control.custom_minimum_size = Vector2(176, h)
		control.set_anchors_preset(Control.PRESET_CENTER)
		control.scale = Vector2.ONE * k
		control.offset_left = -88 * k
		control.offset_right = control.offset_left + 176
		control.offset_top = y * k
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
	start_button.disabled = (deployed == 0)
	_show_hint(deployed == 0)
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
		_hint.position = Vector2(zone.position.x, zone.get_center().y)


func _on_battle_fight_started() -> void:
	hide()
	queue_free()


## true si hay una elección de mejora abierta (no se puede combatir ni abrir la Intendencia mientras tanto).
func _choice_pending() -> bool:
	for m in get_tree().get_nodes_in_group("level_up_modal"):
		if is_instance_valid(m) and m.is_open():
			return true
	return false


func _on_start_button_pressed() -> void:
	if _choice_pending():
		return
	var bus = get_node_or_null("/root/EventBus")
	if bus:
		bus.battle_fight_started.emit()
