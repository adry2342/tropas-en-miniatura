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
	for unit in units:
		check(unit.deployment_entry == null and unit.rig.visible, "planificación")
	# Intercambiar casillas antes de confirmar no dispara ninguna entrada.
	var first = units[0]
	var second = units[1]
	var places := [first.global_position, second.global_position]
	press(first.global_position, true)
	press(second.global_position, true, true)
	check(first._moving_unit and first.deployment_entry == null and first.rig.visible, "al levantarla se ve entera")
	press(second.global_position, false)
	await tree.process_frame
	check(first.global_position == places[1] and second.global_position == places[0], "intercambio")
	check(first.deployment_entry == null and second.deployment_entry == null, "recolocar")
	var all_units := tree.get_nodes_in_group("troops")
	check(all_units.size() > units.size(), "hay enemigos")
	var destinations := {}
	for unit in all_units:
		check(unit.visible == (unit.team == 0), "visibilidad durante planificación")
		destinations[unit] = unit.global_position
	var battle = tree.current_scene
	var prep = battle.get_node("PrepUI")
	prep.start_button.pressed.emit()
	prep.start_button.pressed.emit()
	check(GameStateManager.run_phase == GameStateManager.PHASE_COMBAT, "combate antes de revelar")
	PauseMenu.notification(NOTIFICATION_APPLICATION_PAUSED)
	var modes := []
	for unit in all_units:
		var entry = unit.deployment_entry
		check(unit.visible and entry != null and not unit.rig.visible, "entrada de ambos bandos")
		if entry:
			check(not entry.ground.draw.get_connections().is_empty() and not is_instance_valid(entry.a._contact_shadow), "sombra suave en la entrada")
			if unit.team == 0:
				modes.append(entry.mode)
			check((entry.global_transform.x.x < 0) == (unit.team == 1), "dirección")
			check(entry.to_global(entry.DESTINATION).is_equal_approx(unit.global_position), "destino")
	modes.sort()
	check(modes == range(roles.size()), "especializaciones " + str(modes))
	await tree.create_timer(0.65).timeout
	check(tree.paused and not battle.is_battle_started, "sin combate durante entradas")
	for unit in all_units:
		check(unit.global_position == destinations[unit] and not unit.is_battle_started, "casilla congelada")
	await tree.create_timer(0.55).timeout
	check(tree.paused and PauseMenu._overlay != null, "pausa del sistema al terminar")
	PauseMenu._close()
	check(not tree.paused and battle.is_battle_started, "inicio tras las entradas")
	for unit in all_units:
		check(unit.deployment_entry == null and unit.rig.visible, "combate")
	if "--disco-entrada" in OS.get_cmdline_user_args():
		await _interrupt()
	print("DEPLOY FIN errores=",failed)
	tree.quit(failed)


## Solo en APPDATA de prueba vacío. Descarta la escena durante la entrada y carga desde disco.
func _interrupt() -> void:
	var dir := OS.get_environment("ENTRY_QA_DIR").replace("\\", "/")
	if dir.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(dir + "/"):
		check(false, "falta un directorio aislado")
		return
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(RunSave.save_path() + suffix):
			check(false, "directorio ocupado")
			return
	var tree := get_tree()
	var gsm := GameStateManager
	gsm.reset_run()
	gsm.persist = true
	ProfileManager.persist = true
	gsm.run_phase = gsm.PHASE_PLANNING
	gsm.deployed_troops_data.append({"card": UnitFactory.make_recruit(), "cell": 7, "position": Vector2.ZERO})
	tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
	await tree.scene_changed
	await tree.process_frame
	check(gsm.load_run() and gsm.run_phase == gsm.PHASE_PLANNING, "antes de combatir")
	tree.current_scene.get_node("PrepUI").start_button.pressed.emit()
	check(tree.paused, "interrupción durante la animación")
	tree.unload_current_scene()
	await tree.process_frame
	gsm.run_phase = gsm.PHASE_NONE
	gsm.deployed_troops_data.clear()
	check(gsm.load_run() and gsm.run_phase == gsm.PHASE_COMBAT, "reanuda combate interrumpido")
	check(gsm.deployed_troops_data.size() == 1 and gsm.deployed_troops_data[0].cell == 7, "recupera casilla")
	tree.change_scene_to_file(gsm.scene_path_for_phase())
	await tree.scene_changed
	check(tree.current_scene.is_battle_over, "no permite volver a planificar")
