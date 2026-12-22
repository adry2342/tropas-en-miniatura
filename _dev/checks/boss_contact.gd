extends Node2D
## Contacto cuerpo a cuerpo con un jefe: nadie se desplaza más de lo que permite su velocidad, el
## cuchillo llega a pegar desde cualquier lado y las explosiones no mueven al jefe. No guarda nada.
const TROOP := preload("res://Scenes/Troops/troop.tscn")
const ANGLES := [0.0, 45.0, 90.0, 135.0, 180.0, 270.0]
var ok := true


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	for skill: String in ["", "panico_util", "retirada_tactica", "inercia"]:
		for boss_moves in [false, true]:
			await _contact(skill, boss_moves)
	await _hop()
	await _blast()
	print("BOSS_CONTACT ", "OK" if ok else "FALLO")
	get_tree().quit(0 if ok else 1)


func _contact(skill: String, boss_moves: bool) -> void:
	var worst := 0.0
	var when := ""
	var hits := 0
	for angle: float in ANGLES:
		seed(int(angle) + 7)
		var boss := _unit(1, Vector2(576, 300), "cuchillo" if boss_moves else "pistola", true)
		var unit := _unit(0, boss.position + Vector2.from_angle(deg_to_rad(angle)) * 170.0, "escopeta" if skill == "retirada_tactica" else "cuchillo", false)
		if skill:
			unit.card.skills.append(GameContent.find_skill(skill))
		boss.card.base_damage = 0.02
		await get_tree().physics_frame
		EventBus.battle_fight_started.emit()
		boss.ai_enabled = boss_moves
		var before: float = boss.health
		var drift := Vector2.ZERO
		var bumped := false
		var last := {unit: unit.global_position, boss: boss.global_position}
		for f in 420:
			if f == 200: # activa las habilidades de poca vida
				unit.take_damage(unit.health - unit.get_max_health() * 0.15)
			await get_tree().physics_frame
			for t: Node2D in last:
				if not is_instance_valid(t) or t.is_dead:
					continue
				var move: Vector2 = t.global_position - last[t]
				var step: float = move.length()
				var allowed: float = t.get_effective_speed() * 1.5 / 60.0 + 0.6
				# Arranque en seco del pánico: el paso no puede cambiar más de 1,2 px de golpe.
				if t == unit and t.panic_left > 0.0:
					step = move.distance_to(drift)
					allowed = 1.2 if t.get_slide_collision_count() == 0 and not bumped else 3.0
				if t == unit and skill == "retirada_tactica":
					allowed = 12.0 # su propio salto: 70 px en 0,2 s
				if t == unit:
					drift = move
					bumped = t.get_slide_collision_count() > 0
				if step - allowed > worst:
					worst = step - allowed
					when = "%s a %d° en el fotograma %d (%.1f px)" % ["jefe" if t == boss else "tropa", angle, f, step]
				last[t] = t.global_position
			if f == 199:
				hits += int(boss.health < before)
		for child in get_children():
			child.free()
		await get_tree().physics_frame
	_check("%s, jefe %s: sin saltos%s" % [skill if skill else "sin habilidad", "móvil" if boss_moves else "quieto", " — " + when if when else ""], worst <= 0.0)
	_check("    llega a pegar desde los %d lados (%d)" % [ANGLES.size(), hits], hits == ANGLES.size())


## Retirada táctica hacia un jefe: el salto se corta antes de solaparse con él.
func _hop() -> void:
	var boss := _unit(1, Vector2(576, 300), "pistola", true)
	var unit := _unit(0, Vector2(500, 300), "pistola", false)
	await get_tree().physics_frame
	unit.hop_to(Vector2(570, 300))
	for f in 20:
		await get_tree().physics_frame
	# Venganza a cuchillo, pegado por debajo: cuenta la distancia al borde del jefe.
	var knife := _unit(0, boss.global_position + Vector2(0, 69), "cuchillo", false)
	await get_tree().physics_frame
	_check("disparo inmediato a cuchillo desde abajo", knife.instant_shot(boss))
	var friend := _unit(0, Vector2(300, 300), "pistola", false)
	var hopper := _unit(0, Vector2(326, 300), "pistola", false)
	await get_tree().physics_frame
	hopper.hop_to(Vector2(256, 300))
	for f in 20:
		await get_tree().physics_frame
	_check("salta entre los suyos (%.0f px)" % (326.0 - hopper.global_position.x), hopper.global_position.x < 270.0 and is_instance_valid(friend))
	var gap: float = unit.global_position.distance_to(boss.global_position)
	_check("salto hacia el jefe: se queda a %.1f px" % gap, gap > 33.0 and gap < 60.0)
	for child in get_children():
		child.free()
	await get_tree().physics_frame


func _blast() -> void:
	for power: float in [0.4, 0.8, 1.2]:
		var boss := _unit(1, Vector2(576, 300), "pistola", true)
		var plain := _unit(1, Vector2(800, 300), "pistola", false)
		await get_tree().physics_frame
		EventBus.battle_fight_started.emit()
		boss.ai_enabled = false
		plain.ai_enabled = false
		var start := [boss.global_position, plain.global_position]
		for t in [boss, plain]:
			t.force_dodge = 0
			t.receive_hit({"damage": 5.0, "impulse": power, "push_dir": Vector2.RIGHT})
		for f in 40:
			await get_tree().physics_frame
		_check("explosión %.1f: jefe %.1f px, tropa %.1f px" % [power, boss.global_position.distance_to(start[0]), plain.global_position.distance_to(start[1])],
				boss.global_position.distance_to(start[0]) < 0.5 and boss.stun_left <= 0.0 and plain.global_position.distance_to(start[1]) > 3.0)
		for child in get_children():
			child.free()
		await get_tree().physics_frame


func _unit(team: int, at: Vector2, weapon: String, boss: bool) -> Node2D:
	var c := TroopCard.new()
	c.look_id = 100
	c.is_boss = boss
	c.is_enemy = team == 1
	c.base_health = 4000.0 if boss else 200.0
	c.weapons.assign([GameContent.find_weapon(weapon)])
	var t := TROOP.instantiate()
	t.set_meta("no_snap", true)
	t.team = team
	t.card = c
	t.position = at
	add_child(t)
	return t


func _check(what: String, cond: bool) -> void:
	ok = ok and cond
	print("  ✔ " if cond else "  ✘ ", what)
