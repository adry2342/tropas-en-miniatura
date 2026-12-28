extends Node
## Ensayo aislado: permite comparar las dos salidas sin guardar la partida.
func _ready() -> void:
	for manager in [GameStateManager,ProfileManager,SettingsManager]:
		manager.persist = false
	GameStateManager.reset_run()
	ProfileManager.battle_tutorial_done = true
	ProfileManager.specialty_ranks["mecanico"] = 1
	GameStateManager.current_stage = 4
	GameStateManager.current_node_type = "Batalla Normal"
	for i in 2:
		var c := UnitFactory.make_recruit()
		c.unit_name = ["Vega","Luna"][i]
		c.specialty = GameContent.find_specialty(["mecanico","soldado"][i])
		GameStateManager.deployed_troops_data.append({"card":c,"cell":[9,4][i],"position":Vector2.ZERO})
	get_tree().change_scene_to_file.call_deferred("res://Scenes/Battle/battle.tscn")
