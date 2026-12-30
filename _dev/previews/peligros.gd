extends Node
## F6 en esta escena para ensayar peligros garantizados, sin tocar partida ni perfil.
## Un mapa por número (1–8). También funciona en la fase de colocación.
const Terrain = preload("res://_dev/previews/terrain_hazards.gd")
var trial_host := preload("res://_dev/previews/terrain_trial.gd").new()
var loading := false


func _process(_delta: float) -> void:
	if not loading and get_tree().current_scene and not get_tree().current_scene is BattleController:
		queue_free()



func _ready() -> void:
	trial_host.install(self)
	for manager in [ProfileManager, GameStateManager, SettingsManager]:
		manager.persist = false
	ProfileManager.battle_tutorial_done = true
	SettingsManager.set_show_fps(false)
	loading = true
	get_tree().current_scene = null
	start.call_deferred(3)


func _input(event: InputEvent) -> void:
	if not loading and not get_tree().paused and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_8:
			start(event.keycode - KEY_1)


func start(index: int) -> void:
	loading = true
	GameStateManager.reset_run()
	GameStateManager.current_stage = 4
	GameStateManager.current_node_type = "Batalla Normal"
	BattleController.forced_map = Biome.MAPS[index]
	var cells: Array[int]
	for i in 2000:
		cells = Terrain.roll(i, 4)
		if cells.size() == 3 and cells.has(40 + index % 5):
			GameStateManager.map_seed = i
			break
	cells.sort()
	for i in 2:
		var card := UnitFactory.make_recruit()
		card.specialty = GameContent.find_specialty(["soldado", "mecanico"][i])
		GameStateManager.deployed_troops_data.append({"card": card, "cell": (cells[0] + i * 7) % 20, "position": Vector2.ZERO})
	get_tree().change_scene_to_file("res://Scenes/Battle/battle.tscn")
	await get_tree().scene_changed
	trial_host.attach(get_tree().current_scene, cells)
	BattleController.forced_map = ""
	loading = false
