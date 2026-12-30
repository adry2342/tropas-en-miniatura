extends Node2D
## F6 o --headless --fixed-fps 60. Sin perfil, sin combate aleatorio.
const Terrain = preload("res://_dev/previews/terrain_hazards.gd")
const Soldier = preload("res://Scenes/Troops/troop.tscn")
var is_battle_over := false
var failures := 0
var trial_host := preload("res://_dev/previews/terrain_trial.gd").new()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("TERRENO " + label)
		failures += 1




func _ready() -> void:
	trial_host.install(self)
	for manager in [GameStateManager, ProfileManager, SettingsManager]:
		manager.persist = false
	run.call_deferred()


func run() -> void:
	var count := 0
	var zones := [0, 0, 0]
	for i in 4096:
		var plan := Terrain.roll(i, 2)
		check(Terrain.roll(i, 1).is_empty() and plan == Terrain.roll(i, 2), "primera ronda o repetibilidad")
		if plan.is_empty():
			continue
		count += 1
		var seen := []
		for cell in plan:
			var zone := floori(cell / 20.0)
			check(cell >= 0 and cell < 45 and zone not in seen, "zona repetida")
			seen.append(zone)
			zones[zone] += 1
	check(count > 1900 and count < 2200 and abs(zones[0] - zones[1]) < 140, "distribución")
	print("TERRENO rondas=", count, "/4096, zonas=", zones)
	var grid := DeploymentGrid.new()
	add_child(grid)
	for id in Biome.MAPS:
		await trial(grid, id)
	await interactions()
	print("TERRENO FIN errores=", failures)
	get_tree().quit(1 if failures else 0)


func trial(grid: DeploymentGrid, id: String) -> void:
	is_battle_over = false
	var field := Terrain.new()
	add_child(field)
	field.setup(grid, id, [10, 30, 42])
	var team := []
	for side in 2:
		var unit = Soldier.instantiate()
		unit.set_meta("no_snap", true)
		unit.team = side
		unit.card = TroopCard.new()
		unit.card.is_enemy = side == 1
		unit.card.weapons.assign([GameContent.find_weapon("pistola")])
		unit.position = grid.enemy_cells[10] if side else grid.grid_cells[10]
		unit.ai_enabled = false
		add_child(unit)
		team.append(unit)
	await get_tree().physics_frame
	var a = team[0]
	var b = team[1]
	var hp: float = a.get_max_health()
	check(a.health == hp and a.statuses.is_empty(), id + " preparación")
	b.position = grid.enemy_cells[11]
	EventBus.battle_fight_started.emit()
	var speed: float = a.get_effective_speed()
	var rate: float = a.get_fire_rate()
	field.begin()
	if id in ["vacio", "nieve"]:
		a.position.x -= 24
		a.ai_enabled = true
	await get_tree().create_timer(0.10, true, true).timeout
	check(a.statuses.has("terrain") and not b.statuses.has("terrain"), id + " al empezar")
	b.position = grid.enemy_cells[10]
	await get_tree().create_timer(0.08, true, true).timeout
	check(b.statuses.has("terrain"), id + " al cruzar el enemigo")
	match id:
		"pradera": check(is_equal_approx(a.get_effective_speed(), speed * 0.6) and is_equal_approx(a.health, hp * 0.97), id)
		"nieve": check(a.stun_left > 0 and a.position.x > grid.grid_cells[10].x - 20, id)
		"desierto": check(is_equal_approx(a.get_effective_speed(), speed * 0.4), id)
		"bajamar": check(is_equal_approx(a.get_fire_rate(), rate * 0.65), id)
		"laboratorio":
			a.health -= 10
			check(a.statuses.terrain.biome == "laboratorio" and is_equal_approx(a.heal(10), 5), id)
		"vacio": check(a.position.distance_to(grid.grid_cells[10]) < 16, id)
		"neon": check(a.stun_left > 0 and is_equal_approx(a.health, hp * 0.99), id)
	a.ai_enabled = false
	a.position = grid.grid_cells[10]
	b.position = grid.enemy_cells[11]
	await get_tree().create_timer(3.35, true, true).timeout
	if id == "volcan":
		check(is_equal_approx(a.health, hp * 0.97), "tres pulsos de lava")
	if id != "laboratorio":
		check(not a.statuses.has("terrain"), id + " inmunidad")
	await get_tree().create_timer(0.55, true, true).timeout
	check(a.statuses.has("terrain") and not b.statuses.has("terrain"), id + " reactivación")
	if id == "laboratorio":
		check(is_equal_approx(b.health, b.get_max_health() * 0.92), "veneno")
	is_battle_over = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(not a.statuses.has("terrain"), id + " fin")
	for unit in team:
		unit.queue_free()
	field.queue_free()
	await get_tree().process_frame

func _unit(team: int, skills := [], boss := false) -> Node:
	var u = Soldier.instantiate()
	u.set_meta("no_snap", true)
	u.team = team
	u.card = TroopCard.new()
	for id in skills:
		u.card.skills.append(GameContent.find_skill(id))
	u.card.is_enemy = team == 1
	u.card.is_boss = boss
	u.card.base_health = 1550.0 if boss else 100.0
	u.card.weapons.assign([GameContent.find_weapon("pistola")])
	u.ai_enabled = false
	u.position = Vector2(220 + 600 * team, 300)
	add_child(u)
	return u


func interactions() -> void:
	var fx := preload("res://_dev/previews/hazard_effects.gd").new()
	add_child(fx)
	var boss = _unit(1, [], true)
	var victim = _unit(0, ["ni_muerto", "pildora"])
	var shooter = _unit(1)
	await get_tree().physics_frame
	EventBus.battle_fight_started.emit()
	for id in Biome.MAPS:
		var before: float = boss.health
		fx.apply(boss, id, boss.position)
		check(boss.stun_left <= 0.0, id + " no aturde al jefe")
		fx.tick(4.0)
		check(before - boss.health <= 12.001, id + " tope de daño al jefe")
		if id == "volcan":
			check(is_equal_approx(before - boss.health, 12.0), "lava limitada a 12")
	check(victim.statuses.has("poison") and victim.statuses.poison.nonlethal, "Píldora activa")
	victim.last_attacker = shooter
	victim.health = 2.0
	victim._tick_poison(0.5)
	check(victim.health == 1.0 and not victim.is_dead, "Píldora no mata")
	fx.apply(victim, "laboratorio", victim.position)
	check(is_equal_approx(victim.heal(2.0), 1.0), "penalización de curación no se duplica")
	fx.tick(0.5)
	check(victim.last_attacker == shooter and not victim.is_dead, "se conserva el tirador si sobrevive")
	fx.tick(0.5)
	check(victim.is_dead and shooter.doom_left == 0.0, "los residuos matan sin condenar al tirador")
	var control = _unit(0, ["ni_muerto"])
	control._on_battle_fight_started()
	control.last_attacker = shooter
	control.take_damage(999.0)
	check(shooter.doom_left > 0.0, "el disparo mortal sí condena al tirador")
	var reversed = _unit(0)
	reversed._on_battle_fight_started()
	fx.apply(reversed, "laboratorio", reversed.position)
	reversed.apply_poison(30.0, 10.0, true)
	reversed.health = 1.0
	fx.tick(0.5)
	check(reversed.is_dead, "el veneno sigue siendo mortal si se toma la píldora después")
	reversed.queue_free()
	fx.clear()
	for node in [boss, victim, shooter, control, fx]:
		node.queue_free()
	await get_tree().process_frame
