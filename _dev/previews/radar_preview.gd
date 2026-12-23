extends Node
## Escena de pruebas del radar del Radioperador: monta una batalla Élite, despliega un Radioperador
## y le sube el nivel cada 5 s (Nv. 5 → 7 → 9) para ver cómo afina la zona aproximada.

const LEVELS := [5, 7, 9]
const STEP_SECONDS := 5.0


func _ready() -> void:
	GameStateManager.reset_run()
	GameStateManager.current_stage = 12
	GameStateManager.current_node_type = "Batalla Élite"
	GameStateManager.add_troop_to_army(UnitFactory.make_recruit())
	_run.call_deferred()


## La batalla se añade como hermana y pasa a ser la escena actual; este nodo sigue vivo para el guion.
func _run() -> void:
	var battle: Node = load("res://Scenes/Battle/battle.tscn").instantiate()
	get_tree().root.add_child(battle)
	get_tree().current_scene = battle
	await get_tree().create_timer(1.0).timeout
	if battle == null or not battle.has_method("update_intel"):
		push_error("radar_preview: no se cargó la batalla")
		return
	var card := UnitFactory.make_recruit()
	card.specialty = GameContent.find_specialty("comunicaciones")
	var troop: Node = battle.TROOP_SCENE.instantiate()
	troop.setup(card)
	battle.add_child(troop)
	var grid: Node = battle.get_grid()
	troop.global_position = grid.grid_cells[12] if grid and not grid.grid_cells.is_empty() else Vector2(300, 300)
	for lv in LEVELS:
		card.level = lv
		battle.update_intel()
		print("radar_preview: Radioperador Nv. %d" % lv)
		await get_tree().create_timer(STEP_SECONDS - 1.0).timeout
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("res://_dev/art_tmp")
		get_viewport().get_texture().get_image().save_png("res://_dev/art_tmp/radar_nv%d.png" % lv)
		print("radar_preview: captura Nv. %d" % lv)
		await get_tree().create_timer(1.0).timeout
