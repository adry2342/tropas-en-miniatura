extends Node
## Compara tres copias del mismo recluta en la primera batalla. Solo para F6.
## Las dos pasivas son recursos en memoria y no se registran en GameContent.

func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	GameStateManager.reset_run()
	GameStateManager.current_stage = 1
	GameStateManager.current_node_type = "Batalla Normal"
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	var base := UnitFactory.make_recruit(rng, false, true)
	base.unit_name = "Control"
	base.weapons.assign([GameContent.find_weapon("pistola")])
	var sturdy := base.duplicate_card()
	var fast := base.duplicate_card()
	sturdy.unit_name = "Constitución"
	fast.unit_name = "Piernas ligeras"
	# El porcentaje se calcula al empezar la prueba, antes de subir de nivel.
	var hp := float(TroopStats.compute(base).max_health) * 0.12
	var life := SkillData.new()
	life.id = "preview_constitucion"
	life.display_name = sturdy.unit_name
	life.category = SkillData.Category.TANQUE
	life.description = "+12 % de la vida inicial para esta prueba."
	life.modifiers = {"health": hp}
	sturdy.skills.append(life)
	var speed := SkillData.new()
	speed.id = "preview_piernas"
	speed.display_name = fast.unit_name
	speed.category = SkillData.Category.MOVILIDAD
	speed.description = "+15 de movilidad a pie."
	speed.modifiers = {"move_speed": 15.0}
	fast.skills.append(speed)
	for card in [base, sturdy, fast]:
		var stats := TroopStats.compute(card)
		print("%s · %.2f PV · %.2f movilidad" % [card.unit_name, stats.max_health, stats.move_speed])
		GameStateManager.add_troop_to_army(card)
	get_tree().change_scene_to_file.call_deferred("res://Scenes/Battle/battle.tscn")
