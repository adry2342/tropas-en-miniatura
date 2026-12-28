extends RefCounted
class_name TroopDrag

const PLAYER_TEAM: int = 0
const CLICK_DRAG_TOLERANCE: float = 6.0
const TOUCH_DRAG_TOLERANCE: float = 14.0
const LONG_PRESS_MS: int = 350

## Componente auxiliar asociado a una tropa.
var troop: Variant
var _press_time_ms: int = 0


func _init(owner: Variant) -> void:
	troop = owner


func _sfx(id: StringName) -> void:
	if troop == null or not is_instance_valid(troop):
		return
	var audio: Node = troop.get_node_or_null("/root/Audio")
	if audio:
		audio.sfx(id)


func begin_board_drag(pos: Vector2, from_card := false) -> void:
	troop.is_dragging = true
	troop.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	troop._press_position = pos
	troop._drag_origin = troop.global_position
	troop._moving_unit = from_card
	_press_time_ms = Time.get_ticks_msec()
	if troop.has_meta("hover_card_shown"):
		troop.remove_meta("hover_card_shown")
	if from_card:
		troop.cancel_deployment()
		troop.global_position = pos
		troop.get_tree().call_group("deployment_roster", "set_board_drag", true)
		_sfx(&"troop_pickup")


func _cancel_board_drag() -> void:
	troop.is_dragging = false
	troop.global_position = troop._drag_origin
	troop.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	troop.reset_physics_interpolation()
	troop._moving_unit = false
	troop.get_tree().call_group("deployment_roster", "set_board_drag", false)


func _input(event: InputEvent) -> void:
	if troop.is_battle_started or troop.team != PLAYER_TEAM or troop.has_meta("is_drag_preview"):
		return
	var gsm = troop.get_node_or_null("/root/GameStateManager")
	if troop.is_dragging and (event.is_action_pressed("ui_cancel") or (gsm and gsm.ui_blocking)):
		troop._cancel_board_drag()
		troop.get_viewport().set_input_as_handled()
		return
	if (gsm and gsm.ui_blocking) or not event is InputEventMouse:
		return
	var pos: Vector2 = troop.get_canvas_transform().affine_inverse() * event.position
	var tol: float = TOUCH_DRAG_TOLERANCE if UiKit.is_touch() else CLICK_DRAG_TOLERANCE
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if troop.global_position.distance_to(pos) <= troop._grab_radius and _is_closest_draggable(pos):
				var ui = troop.get_viewport().gui_get_hovered_control()
				if ui and ui.mouse_filter == Control.MOUSE_FILTER_STOP and ui.get_global_rect().has_point(event.position):
					return
				troop.begin_board_drag(pos)
				troop.get_viewport().set_input_as_handled()
		elif troop.is_dragging:
			troop.get_viewport().set_input_as_handled()
			var reserve = troop._moving_unit and troop._is_over_return_zone(event.position)
			var long_press: bool = UiKit.is_touch() and (troop.has_meta("hover_card_shown") or (Time.get_ticks_msec() - _press_time_ms) >= LONG_PRESS_MS)
			if troop.has_meta("hover_card_shown"):
				troop.remove_meta("hover_card_shown")
			var inspect = not troop._moving_unit and not long_press and pos.distance_to(troop._press_position) < tol
			troop._cancel_board_drag()
			if inspect:
				EventBus.troop_inspect_requested.emit(troop)
			elif reserve and gsm:
				_sfx(&"troop_place")
				gsm.return_troop_to_bench(troop)
			else:
				var grid = troop._get_grid()
				if grid and grid.get_player_rect().has_point(pos):
					troop.global_position = pos
					troop._place_on_grid()
	elif event is InputEventMouseMotion and troop.is_dragging:
		if not troop._moving_unit and pos.distance_to(troop._press_position) >= tol:
			troop._moving_unit = true
			troop.cancel_deployment() # un simple clic no corta la entrada; levantarla del suelo, sí
			troop.get_tree().call_group("deployment_roster", "set_board_drag", true)
			_sfx(&"troop_pickup")
		if troop._moving_unit:
			troop.global_position = pos
		troop.get_viewport().set_input_as_handled()


## Evita agarrar una tropa vecina cuando las zonas táctiles ampliadas se solapan.
func _is_closest_draggable(pos: Vector2) -> bool:
	var my_d: float = troop.global_position.distance_to(pos)
	for other in troop.get_tree().get_nodes_in_group("troops"):
		if other == troop or not is_instance_valid(other) or other.is_queued_for_deletion():
			continue
		if other.team != PLAYER_TEAM or other.is_battle_started or other.is_dead or other.has_meta("is_drag_preview"):
			continue
		var d: float = other.global_position.distance_to(pos)
		if d <= float(other._grab_radius) and d < my_d - 0.5:
			return false
	return true


func _get_grid() -> Node:
	var scene = troop.get_tree().current_scene
	return scene.find_child("DeploymentGrid", true, false) if scene else null


func _is_over_return_zone(screen_pos: Vector2) -> bool:
	for zone in troop.get_tree().get_nodes_in_group("troop_return_zone"):
		if zone is Control and zone.is_visible_in_tree() and zone.get_global_rect().has_point(screen_pos):
			return true
	return false


func _place_on_grid() -> void:
	var grid = troop._get_grid()
	if not grid or not grid.has_method("get_snapped_position"):
		return
	var cell: Vector2 = grid.get_snapped_position(troop.global_position)
	var occupant = grid.get_occupant(cell, troop)
	if occupant:
		occupant.global_position = troop._drag_origin
		occupant.reset_physics_interpolation()
		occupant.play_deployment()
	troop.global_position = cell
	troop.reset_physics_interpolation()
	troop.play_deployment()
	_sfx(&"troop_place")
	var gsm: Node = troop.get_node_or_null("/root/GameStateManager")
	if gsm and gsm.has_method("save_run_debounced"):
		gsm.save_run_debounced()


func _snap_to_grid() -> void:
	if troop.team != PLAYER_TEAM or troop.has_meta("is_drag_preview") or troop.has_meta("summon") or troop.has_meta("no_snap") or not troop.is_inside_tree():
		return
	var grid = troop._get_grid()
	if grid and grid.has_method("get_nearest_free_position"):
		var free_pos: Vector2 = grid.get_nearest_free_position(troop.global_position, troop)
		if free_pos != Vector2.INF:
			troop.global_position = free_pos
			troop.reset_physics_interpolation()
