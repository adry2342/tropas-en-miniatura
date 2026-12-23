extends Node
## Partidas guardadas con el tablero de 7 × 5: cada tropa y cada enemigo cae en una casilla válida y distinta
## del tablero de 5 × 4, y el mapa de la partida se conserva. No toca el disco.
const Save := preload("res://Scripts/Systems/run_save.gd")
var ok := true


func _ready() -> void:
	GameStateManager.persist = false
	ProfileManager.persist = false
	SettingsManager.persist = false
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	seed(4)
	var rows := {}
	for old in 35:
		var cell := DeploymentGrid.migrate_cell(old)
		_expect(cell >= 0 and cell < 20, "la casilla %d va a la %d" % [old, cell])
		rows[cell] = true
	_expect(rows.size() == 20, "las 20 casillas nuevas se usan (%d)" % rows.size())
	GameStateManager.reset_run()
	GameStateManager.current_stage = 7
	GameStateManager.run_phase = GameStateManager.PHASE_PLANNING
	for cell in [0, 1, 5, 6, 33, 34]: # vecinas que caen en la misma casilla nueva
		GameStateManager.deployed_troops_data.append({"card": UnitFactory.make_recruit(), "cell": cell, "position": Vector2(100, 100)})
	GameStateManager.enemy_wave_stage = 7
	GameStateManager.enemy_wave_node_type = GameStateManager.current_node_type
	for cell in [0, 1, 7, 34]:
		var card := UnitFactory.make_enemy(7, false, false)
		GameStateManager.enemy_wave_data.append({"card": card, "cell": cell, "is_leader": false})
	var data: Dictionary = JSON.parse_string(JSON.stringify(Save.serialize_run(GameStateManager)))
	data.erase("board") # como lo guardaba la 0.7.6
	data.erase("map_seed")
	_expect(Save.validate_dict(data), "la partida antigua es válida")
	_expect(Save.apply_to_state(GameStateManager, data), "se carga")
	tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
	await tree.scene_changed
	await tree.create_timer(0.3).timeout
	var grid: DeploymentGrid = tree.current_scene.get_grid()
	var used := {}
	for t in tree.get_nodes_in_group("troops"):
		var cells: Array[Vector2] = grid.grid_cells if t.team == 0 else grid.enemy_cells
		var i := DeploymentGrid.index_of(cells, t.global_position)
		_expect(i >= 0 and not used.has([t.team, i]), "%s en la casilla %d de su lado, sin compartirla" % [t.card.unit_name, i])
		used[[t.team, i]] = true
	_expect(used.size() == 10, "están las 10 tropas (%d)" % used.size())
	var again: Dictionary = Save.serialize_run(GameStateManager)
	_expect(int(again.board) == 2 and int(again.map_seed) == GameStateManager.map_seed, "se vuelve a guardar con el tablero y el mapa nuevos")
	var seen := {}
	for stage in range(1, 17):
		seen[Biome.map_for(GameStateManager.map_seed, stage)] = true
	_expect(seen.size() == 8, "en 16 rondas salen los ocho mapas (%d)" % seen.size())
	for s in 40:
		for stage in range(3, 60, 2):
			if Biome.map_for(s, stage) == Biome.map_for(s, stage - 1):
				_expect(false, "mapa repetido seguido: semilla %d ronda %d" % [s, stage])
	print("SAVE_BOARD ", "OK" if ok else "FALLO")
	tree.quit(0 if ok else 1)


func _expect(value: bool, what: String) -> void:
	if not value:
		print("  MAL: ", what)
	ok = ok and value
