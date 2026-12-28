extends Node2D
## F6 o --headless --fixed-fps 60. Sin perfil, sin combate aleatorio.
const Terrain = preload("res://Scripts/Battle/terrain_hazards.gd")
const Soldier = preload("res://Scenes/Troops/troop.tscn")
var is_battle_over := false
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("TERRENO " + label)
		failures += 1


func _ready() -> void:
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
			check(a.statuses.has("poison") and is_equal_approx(a.heal(10), 5), id)
		"vacio": check(a.position.distance_to(grid.grid_cells[10]) < 16, id)
		"neon": check(a.stun_left > 0 and is_equal_approx(a.health, hp * 0.97), id)
	a.ai_enabled = false
	a.position = grid.grid_cells[10]
	b.position = grid.enemy_cells[11]
	await get_tree().create_timer(3.35, true, true).timeout
	if id == "volcan":
		check(is_equal_approx(a.health, hp * 0.88), "tres pulsos de lava")
	if id != "laboratorio":
		check(not a.statuses.has("terrain"), id + " inmunidad")
	await get_tree().create_timer(0.72, true, true).timeout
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
