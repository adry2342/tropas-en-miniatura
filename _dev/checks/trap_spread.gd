extends Node
## Dónde caen el cepo y la mina del Saboteador en muchos combates. Mide lo juntos y alineados que quedan y
## guarda un mapa de puntos en _dev/shots/trampas.png (naranja, cepos; verde, minas). No toca el perfil.
const ROUNDS := 60


func _ready() -> void:
	for a: Node in [ProfileManager, GameStateManager, SettingsManager]:
		a.persist = false
	ProfileManager.specialty_ranks["saboteador"] = 3
	ProfileManager.battle_tutorial_done = true
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	var img := Image.create(1152, 648, false, Image.FORMAT_RGB8)
	img.fill(Color("c9a56a"))
	var lined := 0
	var pairs := 0
	for i in ROUNDS:
		GameStateManager.reset_run()
		GameStateManager.current_stage = 6 + i % 12
		GameStateManager.current_node_type = "Batalla Normal"
		for k in 4:
			var c: TroopCard = UnitFactory.make_recruit()
			c.specialty = GameContent.find_specialty("saboteador" if k == 0 else "soldado")
			GameStateManager.deployed_troops_data.append({"card": c, "cell": [6, 2, 13, 17][k], "position": Vector2.ZERO})
		tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
		await tree.scene_changed
		await tree.process_frame
		EventBus.battle_fight_started.emit()
		await tree.physics_frame
		await tree.physics_frame
		var spots := {}
		for m in tree.get_nodes_in_group("mines"):
			if m.team == 0:
				spots[m.trap_mode] = m.global_position
				img.fill_rect(Rect2i(Vector2i(m.global_position) - Vector2i(4, 4), Vector2i(8, 8)), Color("ff8a45") if m.trap_mode else Color("3f7a36"))
		if spots.size() == 2:
			pairs += 1
			var gap: Vector2 = (spots[true] - spots[false]).abs()
			if gap.y < 34.0 and gap.x < 200.0:
				lined += 1
	img.save_png("res://_dev/shots/trampas.png")
	print("TRAP_SPREAD parejas=%d en_fila=%d" % [pairs, lined])
	tree.quit()
