extends RefCounted
class_name TroopDrag

const PLAYER_TEAM: int = 0
const CLICK_DRAG_TOLERANCE: float = 6.0

## Componente auxiliar asociado a una tropa.
var troop: Variant


func _init(owner: Variant) -> void:
	troop = owner


func begin_board_drag(pos: Vector2, from_card := false) -> void:
	troop.is_dragging = true
	troop.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	troop._press_position = pos
	troop._drag_origin = troop.global_position
	troop._moving_unit = from_card
	if from_card:
		troop.global_position = pos
		troop.get_tree().call_group("deployment_roster", "set_board_drag", true)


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
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if troop.global_position.distance_to(pos) <= troop._grab_radius:
				var ui = troop.get_viewport().gui_get_hovered_control()
				if ui and ui.mouse_filter == Control.MOUSE_FILTER_STOP and ui.get_global_rect().has_point(event.position):
					return
				troop.begin_board_drag(pos)
				troop.get_viewport().set_input_as_handled()
		elif troop.is_dragging:
			troop.get_viewport().set_input_as_handled()
			var reserve = troop._moving_unit and troop._is_over_return_zone(event.position)
			var inspect = not troop._moving_unit and pos.distance_to(troop._press_position) < CLICK_DRAG_TOLERANCE
			troop._cancel_board_drag()
			if inspect:
				EventBus.troop_inspect_requested.emit(troop)
			elif reserve and gsm:
				gsm.return_troop_to_bench(troop)
			else:
				var grid = troop._get_grid()
				if grid and grid.get_player_rect().has_point(pos):
					troop.global_position = pos
					troop._place_on_grid()
	elif event is InputEventMouseMotion and troop.is_dragging:
		if not troop._moving_unit and pos.distance_to(troop._press_position) >= CLICK_DRAG_TOLERANCE:
			troop._moving_unit = true
			troop.get_tree().call_group("deployment_roster", "set_board_drag", true)
		if troop._moving_unit:
			troop.global_position = pos
		troop.get_viewport().set_input_as_handled()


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
	troop.global_position = cell
	troop.reset_physics_interpolation()


func _snap_to_grid() -> void:
	if troop.team != PLAYER_TEAM or troop.has_meta("is_drag_preview") or troop.has_meta("summon") or troop.has_meta("no_snap") or not troop.is_inside_tree():
		return
	var grid = troop._get_grid()
	if grid and grid.has_method("get_nearest_free_position"):
		var free_pos: Vector2 = grid.get_nearest_free_position(troop.global_position, troop)
		if free_pos != Vector2.INF:
			troop.global_position = free_pos
			troop.reset_physics_interpolation()


