extends Node
## F6 para ensayar las cuatro órdenes. Sin tocar perfil, ajustes ni partida.
func _ready() -> void:
	for manager in [GameStateManager,ProfileManager,SettingsManager]:
		manager.persist = false
	GameStateManager.reset_run()
	ProfileManager.battle_tutorial_done = true
	GameStateManager.current_stage = 4
	GameStateManager.current_node_type = "Batalla Normal"
	var names := ["Vega","Luna","Silva","Paz"]
	var orders := ["ruleta_rusa","ultimo_en_pie","tiempo_bala","cambio_sitio"]
	for i in 4:
		var c := UnitFactory.make_recruit()
		c.unit_name = names[i]
		c.skills.append(GameContent.find_skill(orders[i]))
		GameStateManager.deployed_troops_data.append({"card":c,"cell":[4,9,14,19][i],"position":Vector2.ZERO})
	get_tree().change_scene_to_file.call_deferred("res://Scenes/Battle/battle.tscn")
