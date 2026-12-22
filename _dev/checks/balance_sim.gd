extends Node2D
## Mide UNA pieza (arma, habilidad, objeto, especialidad o reparto) con las reglas reales: 4 contra 4,
## semillas repetidas y lados cambiados. Los dos bandos llevan las mismas armas, el mismo sitio y el mismo
## nivel; solo el medido lleva la pieza, en sus cuatro tropas. 50 % = no cambia nada.
##   -- --casos=skill:trampas,item:granada,spec:vigia,arma:pistola,duelo:pistola/bazuca,reparto:115,control:x
##      --nivel=4 --peleas=80 --semilla=1 [--solo=1  (una tropa por bando)]
##      [--llevan=1]  solo una de las cuatro lleva la pieza, como suele pasar en partida
##      [--cambio=pistola.attack_range=300,esquiva.params.max=30]  prueba valores en memoria, sin guardar nada
## arma:X = cuatro X contra una mezcla al azar · duelo:X/Y = cuatro X contra cuatro Y.
## Que la lleven las cuatro exagera el efecto respecto a una partida. No guarda perfil ni partida.

const TROOP := preload("res://Scenes/Troops/troop.tscn")
const LIMIT := 60.0
## Sus trampas se colocan mejor en el lado del jugador (SkillEffects.ENEMY_TRAPS_ON_PATH): sin cambiar de lado.
const PLAYER_SIDE := ["trampas", "cable_trampa"]
var opt := {"casos": "control:x", "nivel": 4, "peleas": 80, "semilla": 1, "solo": 0, "llevan": 4}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	for arg in OS.get_cmdline_user_args():
		for k in opt:
			if arg.begins_with("--%s=" % k):
				var v := arg.trim_prefix("--%s=" % k)
				opt[k] = v if opt[k] is String else int(v)
	apply_changes()
	for case in opt.casos.split(",", false):
		var r := {"win": 0, "draw": 0, "life": 0.0, "rival": 0.0, "time": 0.0}
		for i in int(opt.peleas):
			await _battle(case.get_slice(":", 0), case.get_slice(":", 1), i, r)
		var n := float(opt.peleas)
		print("BALANCE\t%s\tnivel=%d\tllevan=%d\tpeleas=%d\tvictorias=%.1f\tempates=%.1f\tvida=%.3f\trival=%.3f\tsegundos=%.1f" % [
				case, opt.nivel, opt.llevan, opt.peleas, 100.0 * r.win / n, 100.0 * r.draw / n, r.life / n, r.rival / n, r.time / n])
	get_tree().quit()


## Cambia en memoria armas, habilidades u objetos: id.propiedad=valor o id.diccionario.clave=valor.
static func apply_changes() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--cambio="):
			continue
		for one in arg.trim_prefix("--cambio=").split(",", false):
			var path := one.get_slice("=", 0).split(".")
			var value := float(one.get_slice("=", 1))
			var found := false
			for r in [GameContent.find_weapon(path[0]), GameContent.find_skill(path[0]), GameContent.find_item(path[0])]:
				if r == null or r.get(path[1]) == null:
					continue
				if path.size() == 2:
					r.set(path[1], value)
				else:
					var d: Dictionary = r.get(path[1]).duplicate()
					if not d.has(path[2]):
						continue
					d[path[2]] = value
					r.set(path[1], d)
				found = true
			print("CAMBIO %s %s" % [one, "aplicado" if found else "SCRIPT ERROR: no existe"])


func _pool(kind: String, id: String) -> Array[WeaponData]:
	var bullets := false
	var magazine := false
	if kind == "skill":
		var needs: String = GameContent.find_skill(id).needs
		bullets = needs == "bullets"
		magazine = needs == "magazine"
	elif kind == "item":
		bullets = GameContent.find_item(id).slot == ItemData.Slot.MUNICION
	return UnitFactory.recruit_weapon_options().filter(func(w: WeaponData) -> bool:
			return (not bullets or TroopStats.uses_ammo(w)) and (not magazine or w.magazine > 0))


func _battle(kind: String, id: String, i: int, r: Dictionary) -> void:
	@warning_ignore("integer_division")
	var s := int(opt.semilla) * 100003 + i / 2
	var side := 0 if id in PLAYER_SIDE else i % 2
	if id in PLAYER_SIDE:
		s = int(opt.semilla) * 100003 + i
	rng.seed = s
	var pool := _pool(kind, id)
	var teams := [[], []]
	var used := []
	var carrier := s % 4 # con --llevan=1, quién la lleva
	for k in (1 if opt.solo else 4):
		var w: WeaponData = pool[rng.randi() % pool.size()]
		var cell := Vector2(rng.randi() % 4, rng.randi() % 6)
		while cell in used:
			cell = Vector2(rng.randi() % 4, rng.randi() % 6)
		used.append(cell)
		for who in 2: # 0 = medido, 1 = control
			var c := TroopCard.new()
			c.look_id = rng.randi() % 1000000
			c.level = int(opt.nivel)
			var mine := w
			var has: bool = who == 0 and (int(opt.llevan) >= 4 or posmod(k - carrier, 4) < int(opt.llevan))
			match kind:
				"arma": if has: mine = GameContent.find_weapon(id)
				"duelo": mine = GameContent.find_weapon(id.get_slice("/", who))
			c.weapons.assign([mine])
			if has:
				match kind:
					"skill": c.skills.append(GameContent.find_skill(id))
					"item": c.add_item(GameContent.find_item(id))
					"spec": c.specialty = GameContent.find_specialty(id)
					"reparto":
						c.base_health = float(id)
						c.base_damage = 2.0 - float(id) / 100.0
			var t := TROOP.instantiate()
			t.set_meta("no_snap", true)
			t.team = side if who == 0 else 1 - side
			c.is_enemy = t.team == 1
			t.card = c
			var x := 400.0 - cell.x * 82.0
			t.position = Vector2(x if t.team == 0 else 1152.0 - x, 80.0 + cell.y * 72.0)
			add_child(t)
			teams[who].append(t)
	await get_tree().physics_frame
	seed(s)
	EventBus.battle_fight_started.emit()
	var clock := 0.0
	while clock < LIMIT and _alive(teams[0]) > 0 and _alive(teams[1]) > 0:
		await get_tree().physics_frame
		clock += 1.0 / Engine.physics_ticks_per_second
	var a := _alive(teams[0])
	var b := _alive(teams[1])
	r.win += int(a > 0 and b == 0)
	r.draw += int((a > 0) == (b > 0))
	r.time += clock
	r.life += _life(teams[0])
	r.rival += _life(teams[1])
	for child in get_children():
		child.free()
	await get_tree().physics_frame


func _alive(list: Array) -> int:
	return list.filter(func(t): return is_instance_valid(t) and not t.is_dead).size()


func _life(list: Array) -> float:
	var sum := 0.0
	for t in list:
		if is_instance_valid(t) and not t.is_dead:
			sum += t.health / t.get_max_health() / list.size()
	return sum
