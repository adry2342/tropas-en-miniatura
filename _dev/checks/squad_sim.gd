extends Node2D
## Compara escuadras de 4 contra 4 con las reglas reales de combate, semillas repetibles y lados
## intercambiados. El equipo medido lleva el reparto y la orden pedidos; el rival es siempre el control
## (100/100 y Automático). No guarda perfil ni partida.
## -- --vida=115 --dano=85 --arma=pistola --orden=auto --nivel=1 --peleas=100 [--mejoras]
## «vertical» = % del tiempo de pelea (parados y a tiro) con el rival a más de 50° de la horizontal; «encima» =
## lo mismo a menos de 130 px, que es donde se ve mal. «peor» = segundos seguidos más largos en esa postura.
## Sin --arma, cada tropa medida lleva un arma al azar (las mismas en todas las comparaciones).

const TROOP := preload("res://Scenes/Troops/troop.tscn")
const LIMIT := 60.0
var opt := {"vida": 100.0, "dano": 100.0, "arma": "", "orden": "auto", "nivel": 1, "peleas": 100, "semilla": 1}
var boosted := false
var wins := 0
var draws := 0
var switches := 0
var time_total := 0.0
var left := 0.0
var posture := [0, 0, 0, 0, 0] # ticks a tiro, en vertical, a tiro de cerca, en vertical de cerca, racha peor
var streak := {}


var cells: Array = [] # casillas del jugador y del enemigo en el tablero real


func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE # sin ventana, el campo saldría cuadrado
	get_window().content_scale_factor = 1.0
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	for arg in OS.get_cmdline_user_args():
		if arg == "--mejoras":
			boosted = true
		for k in opt:
			if arg.begins_with("--%s=" % k):
				var v := arg.trim_prefix("--%s=" % k)
				opt[k] = v if opt[k] is String else (int(v) if opt[k] is int else float(v))
	await get_tree().process_frame
	var grid := DeploymentGrid.new()
	add_child(grid)
	cells = [grid.grid_cells.duplicate(), grid.enemy_cells.duplicate()]
	grid.free()
	for i in int(opt.peleas):
		await _battle(i)
	var n := float(opt.peleas)
	print("SQUAD_SIM vida=%d dano=%d arma=%s orden=%s nivel=%d mejoras=%s peleas=%d victorias=%.1f empates=%.1f vida_restante=%.3f segundos=%.1f cambios=%.2f vertical=%.1f encima=%.1f peor=%.1f" % [
			opt.vida, opt.dano, opt.arma if opt.arma else "mezcla", opt.orden, opt.nivel, boosted, opt.peleas,
			100.0 * wins / n, 100.0 * draws / n, left / n, time_total / n, switches / n / 4.0,
			100.0 * posture[1] / maxf(1, posture[0]), 100.0 * posture[3] / maxf(1, posture[2]), posture[4] / 60.0])
	get_tree().quit()


func _battle(i: int) -> void:
	# Cada pareja de combates repite la semilla con los lados cambiados.
	@warning_ignore("integer_division")
	var s := int(opt.semilla) * 100003 + i / 2
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var side := i % 2
	var teams := [[], []]
	var picks := UnitFactory.recruit_weapon_options()
	var used := {}
	for who in 2: # 0 = medido, 1 = control
		for k in 4:
			var c := TroopCard.new()
			c.look_id = rng.randi() % 1000000
			c.level = int(opt.nivel)
			var w: WeaponData = picks[rng.randi() % picks.size()]
			if who == 0:
				c.base_health = opt.vida
				c.base_damage = opt.dano / 100.0
				c.target_priority = opt.orden
				if opt.arma:
					w = GameContent.find_weapon(opt.arma)
			c.weapons.assign([w])
			if boosted: # bonos planos parecidos a los de una tropa entrenada
				c.training_ranks = 6
			var cell := Vector2(rng.randi() % 4, rng.randi() % 5)
			while used.has([who, cell]):
				cell = Vector2(rng.randi() % 4, rng.randi() % 5)
			used[[who, cell]] = true
			var t := TROOP.instantiate()
			t.set_meta("no_snap", true)
			t.team = side if who == 0 else 1 - side
			t.card = c
			# cell.x = 0 es el frente, como en el tablero real
			t.position = cells[t.team][int(cell.y) * 4 + 3 - int(cell.x)]
			add_child(t)
			teams[who].append(t)
	await get_tree().physics_frame
	seed(s)
	EventBus.battle_fight_started.emit()
	var clock := 0.0
	var last := {}
	while clock < LIMIT:
		await get_tree().physics_frame
		clock += 1.0 / Engine.physics_ticks_per_second
		var a := _alive(teams[0])
		var b := _alive(teams[1])
		for t in teams[0]:
			if is_instance_valid(t) and not t.is_dead and is_instance_valid(t.target):
				var old = last.get(t)
				if old != null and old != t.target.get_instance_id():
					var o = instance_from_id(old)
					if o != null and is_instance_valid(o) and not o.is_dead: # cambio con el anterior aún vivo
						switches += 1
				last[t] = t.target.get_instance_id()
		_measure(teams[0] + teams[1])
		if a == 0 or b == 0:
			break
	var mine := _alive(teams[0])
	var theirs := _alive(teams[1])
	time_total += clock
	if mine > 0 and theirs == 0:
		wins += 1
	elif mine > 0 or theirs == 0:
		draws += 1
	for t in teams[0]:
		if is_instance_valid(t) and not t.is_dead:
			left += t.health / t.get_max_health() / 4.0
	streak.clear()
	for child in get_children():
		child.free()
	await get_tree().physics_frame


func _measure(all: Array) -> void:
	for t in all:
		if not is_instance_valid(t) or t.is_dead or t.is_moving or not is_instance_valid(t.target) or t.target.is_dead:
			continue
		var to: Vector2 = t.target.global_position - t.global_position
		if to.length() > t.get_attack_range() + t._body_reach(t.target):
			continue
		var steep := absf(to.y) > absf(to.x) * 1.19 # tan 50°
		var near := to.length() < 130.0
		posture[0] += 1
		posture[1] += int(steep)
		posture[2] += int(near)
		posture[3] += int(near and steep)
		streak[t] = streak.get(t, 0) + 1 if near and steep else 0
		posture[4] = maxi(posture[4], streak[t])


func _alive(list: Array) -> int:
	return list.filter(func(t): return is_instance_valid(t) and not t.is_dead).size()
