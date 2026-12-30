extends "res://_dev/previews/peligros.gd"
## Comprueba pulsaciones reales de la vista, el aviso y el paso de planificación a combate.
var failures := 0

func _ready() -> void:
	trial_host.install(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for manager in [ProfileManager, GameStateManager, SettingsManager]:
		manager.persist = false
	ProfileManager.battle_tutorial_done = true
	ProfileManager.specialty_ranks["mecanico"] = 1
	SettingsManager.set_show_fps(false)
	get_tree().current_scene = null
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("SUELO " + label)
		failures += 1


func click(pos: Vector2) -> void:
	var mouse := InputEventMouseMotion.new()
	mouse.position = pos
	get_tree().root.push_input(mouse, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.global_position = pos
		event.pressed = pressed
		get_tree().root.push_input(event, true)
		await get_tree().process_frame


func drag(from: Vector2, to: Vector2) -> void:
	var root := get_tree().root
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = from
	event.pressed = true
	root.push_input(event, true)
	await get_tree().process_frame
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.relative = to - from
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	await get_tree().process_frame
	event.position = to
	event.pressed = false
	root.push_input(event, true)
	await get_tree().process_frame


func run() -> void:
	var tree := get_tree()
	for i in 8:
		SettingsManager.set_ui_scale(120 if i % 2 else 100)
		await start(i)
		await tree.create_timer(1.25).timeout
		var battle = tree.current_scene
		var field = battle.get_node("TerrainHazards")
		var prep = battle.get_node("PrepUI")
		var soldier = tree.get_nodes_in_group("troops").filter(func(t): return t.team == 0 and t.card.specialty.id == "soldado")[0]
		var hp: float = soldier.health
		check(field._warn and field._ally_index >= 0, "aviso al aliado")
		for tip in field._tips:
			if tip != field._tips[field._ally_index]:
				check(tip.draw.get_connections().is_empty(), "sin aviso central ni enemigo")
			var at: Vector2 = tip.get_global_transform_with_canvas() * (tip.size - Vector2(12, 13))
			await click(at)
			var popup = field.get_node_or_null("TerrainDescription")
			check(popup != null, "consulta " + str(i) + " en " + str(at))
			if popup:
				await click(Vector2(15, 15))
			check(not soldier.is_dragging and soldier.health == hp and soldier.statuses.is_empty(), "planificación")
		var origin: Vector2 = soldier.global_position
		var grid: DeploymentGrid = battle.get_grid()
		var free: Vector2 = grid.grid_cells[(grid.cell_index_of(origin) + 1) % 20]
		var transform := grid.get_canvas_transform()
		await drag(transform * origin, transform * free)
		await tree.process_frame
		check(not field._warn, "sin aviso al retirar")
		check(soldier.global_position == free, "retirar de la casilla")
		await tree.create_timer(1.0).timeout
		await drag(transform * free, transform * origin)
		check(soldier.global_position == origin and soldier.health == hp and not field.has_node("TerrainDescription"), "colocar sin activar")
		await tree.process_frame
		check(field._warn, "aviso al recolocar")
		var btn: Button = prep.start_button
		await click(btn.get_global_transform_with_canvas() * (btn.size * 0.5))
		for _step in 240:
			if battle.is_battle_started:
				break
			await tree.process_frame
		check(not field._warn and not field.is_processing(), "sin avisos durante el combate")
		check(battle.is_battle_started and not tree.paused, "inicio " + str(i))
		await tree.physics_frame
		await tree.physics_frame
		check(soldier.statuses.has("terrain"), "efecto " + str(i))
		print("SUELO ", Biome.MAPS[i])
	print("SUELO FIN errores=", failures)
	tree.quit(1 if failures else 0)
