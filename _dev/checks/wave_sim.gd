extends Node2D
## --tipo="Batalla Élite" o "Jefe de Sector" cambia el tipo de combate.
## Mide las oleadas reales de la campaña: cuánto avanza cada bando y cuántas gana un jugador medio.
## No guarda perfil ni partida. Cada pareja de combates repite la semilla con los lados cambiados.
## --oficios=soldado+vigia --rango=4: las tropas de Nv. 5 o más se reparten esas especialidades, por orden.
##   -- --ronda=20 --peleas=60 --semilla=1 --modo=campana|espejo|sinergia [--sin-sinergia] [--sin-refuerzo]
##   campana:  un pelotón comprado y entrenado con la economía real contra la oleada de esa ronda
##   espejo:   la misma oleada en ambos lados (comprueba que ninguno parte con ventaja)
##   sinergia: la misma receta en ambos lados, uno con sinergia obligada y el control sin ella

const TROOP := preload("res://Scenes/Troops/troop.tscn")
const Battle := preload("res://Scripts/Battle/battle.gd")
const LIMIT := 60.0
var opt := {"ronda": 1, "peleas": 60, "semilla": 1, "modo": "campana", "tipo": "Batalla Normal", "oficios": "", "rango": 0}
var synergy := true
var early := true
var health_left := 0.0    # vida que le queda al medido, de 0 a 1
var cells: Array[Vector2] = []
var rng := RandomNumberGenerator.new()
var wins := 0
var draws := 0
var seconds := 0.0
var stuck := 0            # combates sin decidir al agotar el tiempo
var advance := [[], []]   # avance medio hacia el rival a los 4 s: medido / rival
var final_x := [[], []]   # posición final o de caída respecto al centro del campo (+ = campo contrario)


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	for arg in OS.get_cmdline_user_args():
		if arg == "--sin-sinergia": synergy = false
		if arg == "--sin-refuerzo": early = false
		for k in opt:
			if arg.begins_with("--%s=" % k):
				var v := arg.trim_prefix("--%s=" % k)
				opt[k] = v if opt[k] is String else int(v)
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE # sin ventana, el campo saldría cuadrado
	get_window().content_scale_factor = 1.0 # los ajustes guardados no deben cambiar la medida
	preload("res://_dev/checks/balance_sim.gd").apply_changes() # --cambio=, para medir una propuesta en campaña
	if opt.oficios:
		for id in SpecialtyProgression.DEFAULT_TREES:
			ProfileManager.specialty_ranks[id] = int(opt.rango)
	await get_tree().process_frame
	var grid := DeploymentGrid.new()
	add_child(grid)
	cells.assign(grid.grid_cells)
	if not grid._screen_size.is_equal_approx(Vector2(1152, 648)):
		print('SCRIPT ERROR: campo ', grid._screen_size, ' ventana ', get_window().size, ' ', get_window().content_scale_size, ' ', get_window().content_scale_mode)
		get_tree().quit(1)
		return

	grid.free()
	for i in int(opt.peleas):
		await _battle(i)
	var n := float(opt.peleas)
	print("WAVE_SIM %s modo=%s ronda=%d sinergia=%s refuerzo=%s peleas=%d victorias=%.1f empates=%.1f sin_decidir=%d vida=%.2f segundos=%.1f avance4s=%.0f/%.0f final=%.0f/%.0f" % [
			opt.tipo, opt.modo, opt.ronda, synergy, early, opt.peleas, 100.0 * wins / n, 100.0 * draws / n, stuck, health_left / n, seconds / n,
			_mean(advance[0]), _mean(advance[1]), _mean(final_x[0]), _mean(final_x[1])])
	get_tree().quit()


func _mean(list: Array) -> float:
	return list.reduce(func(a, b): return a + b, 0.0) / maxf(1.0, list.size())


## Pelotón de un jugador que compra reclutas y sube de nivel con lo que da la economía, sin medallas.
func _squad(until: int) -> Array[TroopCard]:
	var squad: Array[TroopCard] = [UnitFactory.make_recruit(rng, false, true)]
	var coins := float(Economy.STARTING_COINS)
	var points := Economy.STARTING_POINTS
	for r in range(1, until + 1):
		if squad.size() < 6:
			var c := UnitFactory.make_recruit(rng) # sin especialidad: dependería de este perfil
			var price := Economy.recruit_price(c)
			if coins >= price:
				coins -= price
				squad.append(c)
		while true:
			var pick: TroopCard = null
			for c in squad:
				if c.can_level_up() and c.get_level_up_cost() <= points and (pick == null or c.level < pick.level):
					pick = c
			if pick == null:
				break
			points -= pick.get_level_up_cost()
			var offers := LevelUpSystem.roll_offers(pick, rng)
			if not offers.is_empty():
				LevelUpSystem.apply_offer(pick, offers[0])
			pick.level += 1
		if r < until:
			var diff: Dictionary = Battle.difficulty_for(r)
			coins += Economy.WIN_BONUS_COINS + (diff.min_enemies + diff.max_enemies) * 0.5 * Economy.COINS_PER_KILL
			coins += mini(int(coins / Economy.INTEREST_STEP), Economy.INTEREST_MAX)
			points += Economy.POINTS_PER_WIN
	if opt.oficios:
		var roles: PackedStringArray = opt.oficios.split("+")
		var k := 0
		for c in squad:
			if c.level >= 5:
				c.specialty = GameContent.find_specialty(roles[k % roles.size()])
				k += 1
	return squad


func _wave(count: int, kit := -1.0) -> Array[TroopCard]:
	var out: Array[TroopCard] = []
	var diff: Dictionary = Battle.difficulty_for(opt.ronda, opt.tipo == "Batalla Élite")
	var base := rng.randi()
	for i in count:
		rng.seed = base + i # la tropa i sale igual en los dos bandos hasta donde cambie la regla medida
		var leader: bool = opt.tipo == "Jefe de Sector" and i == 0
		var c := UnitFactory.make_enemy(opt.ronda, opt.tipo == "Batalla Élite", leader, rng, kit if synergy else 0.0)
		if leader:
			Battle.apply_subboss(c, diff, opt.ronda)
		else:
			Battle.apply_difficulty(c, diff)
		out.append(c)
	Battle.normalize_wave(out, Battle.power_budget(opt.ronda, opt.tipo) / (1.0 if early else _boost()),
			opt.ronda if opt.tipo == "Jefe de Sector" else 0)
	return out


func _boost() -> float:
	match opt.tipo:
		"Batalla Normal": return Battle.early_boost(opt.ronda)
		"Batalla Élite": return lerpf(1.0, Battle.early_boost(opt.ronda), 0.5)
	return 1.0


func _places(cards: Array) -> Array[int]:
	var out: Array[int] = []
	while out.size() < cards.size():
		var k := rng.randi() % cells.size()
		if not k in out:
			out.append(k)
	return out


func _battle(i: int) -> void:
	@warning_ignore("integer_division")
	var s := int(opt.semilla) * 100003 + i / 2
	rng.seed = s
	seed(s)
	var diff: Dictionary = Battle.difficulty_for(opt.ronda, opt.tipo == "Batalla Élite")
	var count: int = diff.boss_count if opt.tipo == "Jefe de Sector" else rng.randi_range(diff.min_enemies, diff.max_enemies)
	var cards := []
	var state := rng.state # en espejo y sinergia, los dos bandos parten de las mismas tiradas
	match opt.modo:
		"campana": cards = [_squad(opt.ronda), _wave(count)]
		"sinergia": cards = [_wave(count, 1.0), []]
		_: cards = [_wave(count), []]
	if opt.modo != "campana":
		rng.state = state
		cards[1] = _wave(count, 0.0 if opt.modo == "sinergia" else -1.0)
	var side := i % 2
	var teams := [[], []]
	for who in 2: # 0 = medido, 1 = rival
		var places := _places(cards[who])
		for k in cards[who].size():
			var t := TROOP.instantiate()
			t.set_meta("no_snap", true)
			t.team = side if who == 0 else 1 - side
			cards[who][k].is_enemy = who == 1 or opt.modo != "campana"
			t.card = cards[who][k]
			var at: Vector2 = cells[places[k]]
			t.position = at if t.team == 0 else Vector2(1152.0 - at.x, at.y)
			add_child(t)
			teams[who].append(t)
	await get_tree().physics_frame
	seed(s)
	EventBus.battle_fight_started.emit()
	var clock := 0.0
	var from := {}
	var where := {}
	for who in 2:
		for t in teams[who]:
			from[t] = t.global_position.x
	var sampled := false
	while clock < LIMIT:
		await get_tree().physics_frame
		clock += 1.0 / Engine.physics_ticks_per_second
		for who in 2:
			for t in teams[who]:
				if is_instance_valid(t) and not t.is_dead:
					where[[who, t]] = (t.global_position.x - 576.0) * -t.back_dir()
					if clock >= 4.0 and not sampled:
						advance[who].append((t.global_position.x - from[t]) * -t.back_dir())
		sampled = clock >= 4.0
		if _alive(teams[0]) == 0 or _alive(teams[1]) == 0:
			break
	for key in where:
		final_x[key[0]].append(where[key])
	seconds += clock
	stuck += int(clock >= LIMIT)
	if clock >= LIMIT and "--detalle" in OS.get_cmdline_user_args():
		for t in teams[0] + teams[1]:
			if is_instance_valid(t) and not t.is_dead:
				print('  ', t.team, ' ', t.stats.get('weapon_id', t.get_active_weapon().id if t.has_method('get_active_weapon') else '?'), ' ', t.global_position.round(), ' vida ', roundi(t.health), ' alcance ', t.get_attack_range(), ' balas ', t.get('ammo_left'), ' recarga ', t.reloading)
	var a := _alive(teams[0])
	var b := _alive(teams[1])
	wins += int(a > 0 and b == 0)
	draws += int((a > 0) == (b > 0))
	for t in teams[0]:
		if is_instance_valid(t) and not t.is_dead:
			health_left += t.health / t.get_max_health() / teams[0].size()
	for child in get_children():
		child.free()
	await get_tree().physics_frame


func _alive(list: Array) -> int:
	return list.filter(func(t): return is_instance_valid(t) and not t.is_dead).size()
