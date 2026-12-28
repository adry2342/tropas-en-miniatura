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
		unit.play_deployment()
	var first = units.front()
	first._drag_component().begin_board_drag(first.global_position)
	check(first.deployment_entry == null and first.rig.visible, "arrastre")
	first.is_dragging = false
	tree.current_scene.get_node("PrepUI").start_button.pressed.emit()
	for unit in units:
		check(unit.deployment_entry == null and unit.rig.visible, "combate")
	print("DEPLOY FIN errores=",failed)
	tree.quit(failed)
