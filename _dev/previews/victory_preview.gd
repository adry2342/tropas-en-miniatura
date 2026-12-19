extends "res://Scripts/Battle/battle.gd"

func _ready() -> void:
	add_child(BattlefieldBackground.new())
	GameStateManager.begin_round_tracking()
	var cast := []
	for i in 10:
		var actor = TROOP_SCENE.instantiate()
		actor.set_meta("no_snap", true)
		actor.team = 0 if i < 7 else 1
		actor.card = UnitFactory.make_recruit()
		actor.card.is_female = i % 2 == 0
		actor.card.look_id = [6729, 40386, 7896, 10643, 25156, 11565, 6, 7, 8, 9][i]
		add_child(actor)
		actor.global_position = Vector2(230 + 254 * (i % 3), 166 if i < 3 else 388) if i < 6 else Vector2(230 + (i-6)*202,530)
		_connect_troop(actor)
		cast.append(actor)
	is_battle_started = true
	await get_tree().create_timer(1.0).timeout
	for i in range(6,10):
		if i == 8:
			cast[i].receive_hit({"attacker": cast[0], "lethal":true,"damage":40.0})
		else:
			cast[i].die()
