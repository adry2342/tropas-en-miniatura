extends Node
## Comprobaciones de planificación y combate sin escribir en el perfil.
var failed := 0

func check(ok:bool,what:String) -> void:
	if not ok:
		failed += 1
		push_error("DEPLOY: "+what)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for manager in [GameStateManager,ProfileManager,SettingsManager]:
		manager.persist = false
	ProfileManager.battle_tutorial_done = true
	run.call_deferred()

## Pulsa, mueve o suelta el ratón sobre un punto del campo, por el mismo camino que el jugador.
func press(at: Vector2, down: bool, move := false) -> void:
	var event: InputEventMouse = InputEventMouseMotion.new() if move else InputEventMouseButton.new()
	event.position = get_viewport().get_canvas_transform() * at
	if not move:
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
	for unit in get_tree().get_nodes_in_group("troops"):
		if unit.team == 0:
			unit._input(event)


func run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	GameStateManager.reset_run()
	GameStateManager.current_stage = 4
	GameStateManager.current_node_type = "Batalla Normal"
	var roles = preload("res://Scripts/Troops/deployment_entry.gd").ROLES
	for i in roles.size():
		var card := UnitFactory.make_recruit()
		card.specialty = GameContent.find_specialty(roles[i]) if i else null
		GameStateManager.deployed_troops_data.append({"card":card,"cell":i,"position":Vector2.ZERO})
	tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
	await tree.scene_changed
	await tree.create_timer(0.35).timeout
	var units := tree.get_nodes_in_group("troops").filter(func(u): return u.team == 0)
	var modes := []
	for unit in units:
		check(unit.deployment_entry != null and not unit.rig.visible, "entrada")
		if unit.deployment_entry:
			modes.append(unit.deployment_entry.mode)
	modes.sort()
	check(modes == range(roles.size()), "especializaciones " + str(modes))
	await tree.create_timer(3.1).timeout
	for unit in units:
		check(unit.deployment_entry == null and unit.rig.visible, "fin")
	# Recolocar una tropa encima de otra: las dos vuelven a entrar, cada una en su casilla nueva.
	var first = units[0]
	var second = units[1]
	var places := [first.global_position, second.global_position]
	press(first.global_position, true)
	press(second.global_position, true, true)
	check(first._moving_unit and first.deployment_entry == null and first.rig.visible, "al levantarla se ve entera")
	press(second.global_position, false)
	await tree.process_frame
	check(first.global_position == places[1] and second.global_position == places[0], "intercambio")
	check(first.deployment_entry != null and second.deployment_entry != null, "entrada al recolocar")
	check(not first.rig.visible and not second.rig.visible, "sin figura doble")
	# Un clic para ver la ficha no corta la entrada.
	press(first.global_position, true)
	press(first.global_position, false)
	check(first.deployment_entry != null, "un clic no la corta")
	first.refresh_from_card()
	check(not first.rig.visible, "equipar durante la entrada no duplica la figura")
	await tree.create_timer(2.1).timeout
	check(first.deployment_entry == null and first.rig.visible, "termina tras recolocar")
	first.play_deployment()
	tree.current_scene.get_node("PrepUI").start_button.pressed.emit()
	for unit in units:
		check(unit.deployment_entry == null and unit.rig.visible, "combate")
	print("DEPLOY FIN errores=",failed)
	tree.quit(failed)
