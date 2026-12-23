extends Node2D
## Activa cada rango de cada oficio en un combate mínimo y comprueba su efecto con números. Comprueba también
## que un enemigo con esa especialidad no recibe rangos, los frenos comunes y los desbloqueos de perfiles viejos.
##   --headless --fixed-fps 60 res://_dev/checks/specialty_ranks.tscn   →  SPECIALTY_RANKS OK / FALLO
## No guarda perfil ni partida.

const TROOP := preload("res://Scenes/Troops/troop.tscn")
const IDS := ["soldado", "medico", "comunicaciones", "vigia", "infiltrado", "saboteador", "mecanico"]
var failed := 0
var passed := 0
var grid: DeploymentGrid


func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	get_window().content_scale_factor = 1.0
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	await get_tree().process_frame
	grid = DeploymentGrid.new()
	add_child(grid)
	_data()
	_unlocks()
	for id in IDS:
		await call("_" + id)
	await _brakes()
	print("SPECIALTY_RANKS %s (%d comprobaciones, %d fallos)" % ["OK" if failed == 0 else "FALLO", passed + failed, failed])
	get_tree().quit(1 if failed else 0)


# ================================================================ utilidades

func _is(what: String, got, want, tol := 0.02) -> void:
	var ok: bool = absf(float(got) - float(want)) <= tol
	passed += int(ok)
	failed += int(not ok)
	if not ok:
		print("  FALLO %s: %s, se esperaba %s" % [what, got, want])


func _yes(what: String, ok: bool) -> void:
	_is(what, int(ok), 1)


func _rank(n: int) -> void:
	for id in IDS:
		ProfileManager.specialty_ranks[id] = n


## Tropa quieta sin azar: [casilla, bando, especialidad, arma]. `skills` = habilidades que lleva.
func _unit(cell: int, team: int, spec := "", weapon := "pistola", skills: Array = []) -> Node:
	var c := TroopCard.new()
	c.look_id = 1000 + cell
	c.level = 1
	c.is_enemy = team == 1
	c.weapons.assign([GameContent.find_weapon(weapon)])
	if spec != "":
		c.specialty = GameContent.find_specialty(spec)
	for s in skills:
		c.skills.append(GameContent.find_skill(s))
	var t := TROOP.instantiate()
	t.set_meta("no_snap", true)
	t.team = team
	t.card = c
	t.ai_enabled = false
	t.force_dodge = 0
	t.force_lethal = 0
	t.force_hit = 1
	t.position = (grid.grid_cells if team == 0 else grid.enemy_cells)[cell]
	add_child(t)
	return t


func _start() -> void:
	await get_tree().physics_frame
	seed(7)
	EventBus.battle_fight_started.emit()
	grid.show()
	await _steps(2)


func _steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(t: float) -> void:
	await _steps(roundi(t * 60.0))


func _clear() -> void:
	for ch in get_children():
		if ch != grid:
			ch.free()
	TroopRegistry.invalidate()
	await get_tree().physics_frame


func _hit(attacker: Node, victim: Node, damage := 1.0) -> void:
	CombatFX.apply_hit(victim, {"damage": damage, "attacker": attacker, "bullet": true})


func _machines() -> Array:
	return get_children().filter(func(t): return is_instance_valid(t) and t.has_meta("machine") and not t.is_dead)


# ================================================================ datos

func _data() -> void:
	for id: String in IDS:
		_yes(id + " en el catálogo", GameContent.find_specialty(id) != null)
		_yes(id + " sin textos pendientes", not "endiente" in GameContent.find_specialty(id).passive_description + GameContent.find_specialty(id).synergy_text)
		for r in range(1, 5):
			var n := SpecialtyProgression.node(id, r)
			_yes("%s %d se puede comprar" % [id, r], SpecialtyProgression.has_upgrade(id, r))
			_yes("%s %d tiene textos" % [id, r], n.name != "" and n.description.length() > 20 and n.passive.length() > 40)
			_is("%s %d coste" % [id, r], n.cost, SpecialtyProgression.DEFAULT_COSTS[r - 1])
		# Un enemigo con la especialidad es igual con el perfil a cero y al máximo
		var c := TroopCard.new()
		c.is_enemy = true
		c.specialty = GameContent.find_specialty(id)
		c.weapons.assign([GameContent.find_weapon("pistola")])
		_rank(0)
		var base := [Effects.collect(c), TroopStats.collect_modifiers(c)]
		_rank(4)
		_yes(id + ": el enemigo no recibe rangos", str(base) == str([Effects.collect(c), TroopStats.collect_modifiers(c)]))
		c.is_enemy = false
		_yes(id + ": el jugador sí", str(base) != str([Effects.collect(c), TroopStats.collect_modifiers(c)]))


func _unlocks() -> void:
	for u in SpecialtyProgression.UNLOCKS:
		_yes("texto de desbloqueo de " + u.id, u.text.length() > 10)
		_yes("hito conseguible de " + u.id, u.milestone in ["", "sector_1", "sector_2", "sector_3", "beat_sector_2", "beat_sector_3", "final_boss"])
	var met := func(id: String, list: Array) -> bool: return SpecialtyProgression.milestone_met(id, list)
	_yes("perfil antiguo con sector_4 conserva Mecánico", met.call("mecanico", ["sector_4"]))
	_yes("perfil antiguo con infinite_mode conserva Saboteador", met.call("saboteador", ["infinite_mode"]))
	_yes("sector_3 prueba que derrotó al 2.º", met.call("mecanico", ["sector_1", "sector_2", "sector_3"]))
	_yes("sector_2 no basta", not met.call("mecanico", ["sector_1", "sector_2"]))
	_yes("sector_3 no da el Saboteador", not met.call("saboteador", ["sector_3"]))
	ProfileManager.clear_profile()
	ProfileManager.reach_milestone("beat_sector_3")
	_yes("reclamar Saboteador", ProfileManager.claim_specialty("saboteador") and ProfileManager.is_specialty_unlocked("saboteador"))
	ProfileManager.clear_profile()


# ================================================================ oficios

func _soldado() -> void:
	for r in 5:
		_rank(r)
		var a := _unit(3, 0, "soldado")
		var near := _unit(7, 0)
		var other := _unit(11, 0)
		var far := _unit(16, 0)
		var foe := _unit(3, 1, "", "cuchillo")
		var bystander := _unit(7, 1)
		await _start()
		_hit(a, foe)
		_is("soldado %d supresión" % r, foe.suppressed_left, 1.5 if r == 0 else 2.0, 0.03)
		# El suprimido pega menos (cuchillo: golpe instantáneo)
		foe.target = near
		var before: float = near.health
		foe.attack()
		_is("soldado %d daño del suprimido" % r, before - near.health, foe.get_damage() * (0.94 if r >= 2 else 1.0), 0.05)
		foe.take_damage(9999.0)
		_is("soldado %d ráfaga propia" % r, a.get_buff_total("fire_rate"), 12.0 if r >= 3 else 0.0)
		_is("soldado %d ráfaga del aliado" % r, near.get_buff_total("fire_rate"), 12.0 if r >= 3 else 0.0)
		_is("soldado %d solo un aliado" % r, other.get_buff_total("fire_rate"), 0.0)
		a.buffs.clear()
		bystander.take_damage(9999.0)
		_is("soldado %d baja ajena" % r, a.get_buff_total("fire_rate"), 0.0)
		a.take_damage(a.get_max_health() * 0.7)
		var want: float = 0.12 if r >= 4 else 0.0
		_is("soldado %d escudo propio" % r, a.shield / a.get_max_health(), want)
		_is("soldado %d escudo de los dos cercanos" % r, near.shield / near.get_max_health() + other.shield / other.get_max_health(), want * 2.0)
		_is("soldado %d el lejano no" % r, far.shield, 0.0)
		a.shield = 0.0
		a.take_damage(1.0)
		_is("soldado %d una sola vez" % r, a.shield, 0.0)
		await _clear()


func _medico() -> void:
	for r in 5:
		_rank(r)
		var doc := _unit(3, 0, "medico")
		var doc2 := _unit(6, 0, "medico")
		var hurt := _unit(7, 0)
		var second := _unit(2, 0)
		_unit(3, 1)
		await _start()
		doc2.effects._timers["primeros_auxilios"] = -99.0
		hurt.health = 30.0
		second.health = 50.0
		hurt.apply_suppression(5.0)
		hurt.apply_poison(6.0, 3.0)
		doc.effects._first_aid()
		var heal := 6.0 * (1.3 if r >= 1 else 1.0)
		_is("medico %d cura" % r, hurt.health - 30.0, heal if r >= 2 else heal * 0.5, 0.05) # el veneno la parte por la mitad
		_yes("medico %d limpieza" % r, (hurt.suppressed_left <= 0.0 and not hurt.statuses.has("poison")) == (r >= 2))
		_is("medico %d segundo herido" % r, second.health - 50.0, heal * 0.7 if r >= 3 else 0.0, 0.05)
		hurt.statuses.clear()
		hurt.take_damage(999.0)
		_is("medico %d estabilizar" % r, hurt.health, 1.0 + 100.0 * (0.45 if r >= 4 else 0.25) * (1.3 if r >= 1 else 1.0), 0.05)
		var before: float = hurt.health
		_hit(null, hurt, 10.0)
		_is("medico %d protección" % r, before - hurt.health, 5.0 if r >= 4 else 10.0)
		await _seconds(1.0)
		before = hurt.health
		_hit(null, hurt, 4.0)
		_is("medico %d la protección se acaba" % r, before - hurt.health, 4.0)
		hurt.take_damage(999.0)
		_yes("medico %d un solo rescate aunque haya dos doctores" % r, hurt.is_dead)
		await _clear()


func _comunicaciones() -> void:
	for r in [0, 3, 4]:
		_rank(r)
		var radio := _unit(3, 0, "comunicaciones")
		var foe := _unit(3, 1)
		_unit(7, 1, "", "cuchillo")
		await _start()
		_is("radio %d rango del radar" % r, radio.effects.p("radar", "rank", 0.0), r)
		await _seconds(1.1)
		_yes("radio %d primera marca a 1 s" % r, (foe.marked_left > 0.0) == (r >= 4))
		await _seconds(1.1)
		_is("radio %d marca de +15" % r, foe.marked_bonus, 0.15)
		await _seconds(3.5)
		_yes("radio %d artillería a 5,5 s" % r, radio.effects.artillery_done == (r >= 4))
		await _seconds(0.6)
		_yes("radio %d artillería antes de 6,3 s" % r, radio.effects.artillery_done)
		await _clear()


func _vigia() -> void:
	await _seconds(2.0) # que acabe de caer la artillería de la prueba del Radioperador
	for r in 5:
		_rank(r)
		var v := _unit(3, 0, "vigia")
		var foe := _unit(0, 1)
		var marked := _unit(12, 1)
		foe.position = Vector2(1100, 300)
		marked.position = Vector2(1100, 420)
		await _start()
		v.still_time = 0.85 # sin IA nadie cuenta el tiempo quieto
		await _steps(2)
		_yes("vigia %d guardia a los 0,85 s" % r, v.effects.in_guard == (r >= 1))
		v.still_time = 1.25
		await _steps(2)
		_yes("vigia %d en guardia" % r, v.effects.in_guard)
		v.still_time = 0.0
		v.set_physics_process(false) # se simula que camina: still_time sigue en 0
		v.effects._tick_guard(0.5)
		_yes("vigia %d guardia a los 0,5 s de andar" % r, v.effects.in_guard == (r >= 2))
		v.effects._tick_guard(0.4)
		_yes("vigia %d guardia perdida a los 0,9 s" % r, not v.effects.in_guard)
		v.still_time = 5.0
		v.effects._tick_guard(0.01)
		v.set_physics_process(true)
		foe.global_position = v.global_position + Vector2(200, 0)
		await _seconds(0.7)
		_is("vigia %d reacción" % r, v.effects.reactions, 1)
		_is("vigia %d daño de la reacción" % r, foe.last_damage, v.get_damage() * 1.5, 0.05)
		_is("vigia %d freno" % r, foe.get_buff_total("move_speed"), -35.0 if r >= 3 else 0.0)
		v.effects._react_cd = 0.0
		marked.marked_left = 5.0
		marked.global_position = v.global_position + Vector2(180, 60)
		await _steps(2)
		_is("vigia %d espera tras reaccionar a un marcado" % r, v.effects._react_cd, 0.25 if r >= 4 else 0.8, 0.05)
		await _seconds(0.6)
		# +50 de reacción, +20 de tirador de élite y, en el IV, otros +30
		_is("vigia %d daño a un marcado" % r, marked.last_damage, v.get_damage() * (2.0 if r >= 4 else 1.7), 0.05)
		await _clear()


func _infiltrado() -> void:
	for r in 5:
		_rank(r)
		var spy := _unit(7, 0, "infiltrado", "cuchillo")
		var mate := _unit(11, 0)
		var foe := _unit(6, 1)
		var blocker := _unit(4, 1) # ocupa la casilla del fondo de su fila
		var origin: Vector2 = spy.global_position
		await _start()
		_yes("infiltrado %d nadie le apunta" % r, not foe._is_valid_target(spy))
		_is("infiltrado %d movilidad inicial" % r, spy.get_buff_total("move_speed"), 35.0 if r >= 2 else 0.0)
		if r >= 4:
			_is("infiltrado 4 aviso en el suelo", get_tree().get_nodes_in_group("infiltration_marks").size(), 1)
			_yes("infiltrado 4 no dispara mientras entra", spy.is_busy())
			_is("infiltrado 4 sigue en su casilla durante el aviso", spy.global_position.distance_to(origin), 0.0)
		await _seconds(0.6)
		if r >= 4:
			_is("infiltrado 4 aparece en la casilla libre más atrasada", spy.global_position.distance_to(grid.enemy_cells[5]), 0.0, 1.0)
			_yes("infiltrado 4 dentro del campo", spy.field_rect(get_tree()).has_point(spy.global_position))
			_yes("infiltrado 4 sin solaparse", spy.global_position.distance_to(blocker.global_position) > 40.0)
			_is("infiltrado 4 escudo", spy.shield / spy.get_max_health(), 0.12)
			_yes("infiltrado 4 pasa desapercibido", not foe._is_valid_target(spy))
			spy.target = foe
			spy.attack()
			_yes("infiltrado 4 atacar no le delata", not foe._is_valid_target(spy))
			await _seconds(2.6)
			_is("infiltrado 4 el escudo caduca", spy.shield, 0.0)
			await _seconds(1.0)
			_yes("infiltrado 4 la emboscada se acaba", foe._is_valid_target(spy))
			spy.attack_cooldown = 0.0
		else:
			_is("infiltrado %d se queda en su sitio" % r, spy.global_position.distance_to(origin), 0.0)
			_is("infiltrado %d sin escudo" % r, spy.shield, 0.0)
		spy.unseen_left = 1.0
		foe.target = mate
		foe.global_position = spy.global_position + Vector2(38, 0)
		spy.target = foe
		var before: float = foe.health
		spy.attack()
		_is("infiltrado %d golpe a quien mira a otro" % r, before - foe.health, spy.get_damage() * (1.25 if r >= 1 else 1.0), 0.05)
		_yes("infiltrado %d se descubre al atacar" % r, foe._is_valid_target(spy))
		foe.target = spy
		spy.attack_cooldown = 0.0
		before = foe.health
		spy.attack()
		_is("infiltrado %d golpe a quien le mira" % r, before - foe.health, spy.get_damage(), 0.05)
		foe.global_position = spy.global_position + Vector2(60, 0)
		var from: Vector2 = spy.global_position
		spy.shield = 0.0
		spy.take_damage(spy.get_max_health() * 0.7)
		_yes("infiltrado %d humo" % r, (spy.camo_left > 0.9) == (r >= 3))
		await _seconds(0.4)
		_yes("infiltrado %d salto" % r, (spy.global_position.distance_to(from) > 30.0) == (r >= 3))
		await _seconds(0.8)
		_yes("infiltrado %d vuelve a ser objetivo" % r, foe._is_valid_target(spy))
		mate.take_damage(9999.0)
		spy.unseen_left = 1.0
		TroopRegistry.invalidate()
		_yes("infiltrado %d solo se le ve" % r, foe._is_valid_target(spy))
		await _clear()
	# Todo el fondo de su fila ocupado: pasa a la fila vecina; dos infiltrados no comparten casilla
	_rank(4)
	var one := _unit(0, 0, "infiltrado")
	var two := _unit(1, 0, "infiltrado")
	for c in [0, 1]:
		_unit(c, 1)
	await _start()
	await _seconds(0.7)
	_yes("infiltrado 4 fila vecina", one.global_position.x > 800.0 and two.global_position.x > 800.0)
	_yes("infiltrado 4 dos no se pisan", one.global_position.distance_to(two.global_position) > 40.0)
	await _clear()


func _saboteador() -> void:
	for r in 5:
		_rank(r)
		var s := _unit(3, 0, "saboteador")
		var foe := _unit(3, 1, "", "ametralladora")
		var knife := _unit(11, 1, "", "cuchillo")
		await _start()
		_yes("saboteador %d elige al más peligroso" % r, foe.was_sabotaged)
		_yes("saboteador %d segundo objetivo" % r, knife.was_sabotaged == (r >= 4))
		_is("saboteador %d espera al primer ataque" % r, foe.get_buff_total("fire_rate"), 0.0)
		foe.target = s
		foe.attack()
		_is("saboteador %d cadencia" % r, foe.get_buff_total("fire_rate"), -25.0)
		_is("saboteador %d precisión" % r, foe.get_buff_total("accuracy"), -15.0)
		_is("saboteador %d duración" % r, foe.sabotage_left, 4.5 if r >= 1 else 3.5, 0.05)
		var before: float = foe.health
		_hit(s, foe, 10.0)
		_is("saboteador %d daño extra" % r, before - foe.health, 10.5 if r >= 1 else 10.0)
		foe.ammo = 0
		foe._start_reload()
		_is("saboteador %d recarga encasquillada" % r, foe.reload_left, 4.0 + (1.2 if r >= 4 else 0.0), 0.05)
		foe.reloading = false
		foe._start_reload()
		_is("saboteador %d solo la primera" % r, foe.reload_left, 4.0, 0.05)
		s.global_position = knife.global_position + Vector2(-38, 0)
		knife.target = s
		before = s.health
		knife.attack()
		_yes("saboteador %d bloquea el primer golpe" % r, is_equal_approx(before, s.health) == (r >= 4))
		if r >= 4:
			_is("saboteador 4 al segundo, la mitad", knife.get_buff_total("fire_rate"), -12.5)
			_is("saboteador 4 bloqueo de 0,6 s", knife.attack_cooldown, 0.6)
		var items := get_tree().get_nodes_in_group("mines")
		_is("saboteador %d artefactos" % r, items.size(), [0, 0, 1, 2, 2][r])
		for m in items:
			if m.trap_mode:
				_is("saboteador %d daño del cepo" % r, m.damage, 8.0 * (1.15 if r >= 3 else 1.0))
				_is("saboteador %d freno del cepo" % r, m.slow, 20.0 if r >= 3 else 0.0)
				knife.buffs.clear()
				m._bite(knife)
				_yes("saboteador %d cepo clava" % r, knife.root_left > 0.5)
				_is("saboteador %d cepo frena" % r, knife.get_buff_total("move_speed"), -20.0 if r >= 3 else 0.0)
		await _clear()
	# Con Trampas y Cable trampa: más fuertes y nunca más de tres al empezar
	for i in 6:
		_rank(4)
		var s := _unit(3, 0, "saboteador", "pistola", ["trampas", "cable_trampa", "cebo_explosivo"])
		_unit(3, 1)
		_unit(7, 1)
		await _start()
		var wires := get_tree().get_nodes_in_group("tripwires")
		_yes("saboteador: tres artefactos como mucho", get_tree().get_nodes_in_group("mines").size() + wires.size() <= 3)
		_is("saboteador: cable reforzado", wires[0].stun, 1.5 * 1.15)
		s.effects.sk._drop_bait()
		_is("saboteador: cebo reforzado", get_tree().get_nodes_in_group("mines")[-1].damage, 25.0 * 1.15)
		await _clear()


func _mecanico() -> void:
	for r in 5:
		_rank(r)
		var m := _unit(2, 0, "mecanico")
		var near := _unit(6, 0)
		var far := _unit(18, 0)
		var foe := _unit(2, 1)
		foe.position = Vector2(m.position.x + 230.0, m.position.y)
		await _start()
		_is("mecanico %d escudo" % r, near.shield / near.get_max_health(), 0.1 if r >= 4 else 0.08)
		_is("mecanico %d solo al más cercano" % r, far.shield, 0.0)
		var list := _machines()
		_is("mecanico %d una máquina" % r, list.size(), 1)
		var t: Node = list[0]
		var spec: Dictionary = t.LEVELS[mini(r, 3)]
		_is("mecanico %d vida de la máquina" % r, t.get_max_health(), m.get_max_health() * spec.health)
		_yes("mecanico %d es invocación" % r, t.has_meta("summon") and t.is_in_group("troops"))
		_yes("mecanico %d el enemigo puede atacarla" % r, foe._is_valid_target(t))
		_yes("mecanico %d mini tanque" % r, t.is_tank() == (r >= 3))
		var before: float = t.health
		_hit(foe, t, 10.0)
		_is("mecanico %d armadura" % r, before - t.health, 10.0 * (1.0 - spec.armor / 100.0))
		t.since_hit = 99.0
		before = t.health
		await _seconds(1.0)
		_is("mecanico %d reparación" % r, t.health - before, minf(t.get_max_health() - before, t.get_max_health() * 0.03) if r >= 1 else 0.0, 0.3)
		_yes("mecanico %d dispara" % r, t.shots_fired > 0)
		await _seconds(0.5)
		_is("mecanico %d disparos que frenan" % r, foe.get_buff_total("move_speed"), -15.0 if r >= 4 else 0.0)
		# El tanque avanza, la torreta no
		foe.global_position = Vector2(1080, t.global_position.y)
		var from: Vector2 = t.global_position
		await _seconds(0.8)
		_yes("mecanico %d avanza" % r, (t.global_position.distance_to(from) > 15.0) == (r >= 3))
		_yes("mecanico %d no sale del campo" % r, t.field_rect(get_tree()).has_point(t.global_position))
		# Explota al caer
		foe.global_position = t.global_position + Vector2(40, 0)
		foe.buffs.clear()
		before = foe.health
		t.take_damage(9999.0)
		_yes("mecanico %d explosión" % r, (before - foe.health > 5.0) == (r >= 2))
		_yes("mecanico %d el Doctor no la rescata" % r, t.is_dead)
		await _seconds(2.0)
		_is("mecanico %d torreta de emergencia" % r, _machines().size(), 1 if r >= 4 else 0)
		if r >= 4:
			_machines()[0].take_damage(9999.0)
			await _seconds(2.0)
			_is("mecanico 4 solo una de emergencia", _machines().size(), 0)
		await _clear()
	# Muere el dueño: se apaga. Enemigo: solo escudo.
	_rank(4)
	var boss := _unit(2, 0, "mecanico")
	_unit(6, 0)
	_unit(2, 1, "mecanico")
	var ally := _unit(6, 1)
	await _start()
	_is("mecanico enemigo sin torreta", _machines().filter(func(t): return t.team == 1).size(), 0)
	_is("mecanico enemigo con el escudo base", ally.shield / ally.get_max_health(), 0.08)
	boss.take_damage(9999.0)
	await _steps(3)
	_is("mecanico: sin dueño se apaga", _machines().size(), 0)
	await _clear()


# ================================================================ frenos comunes

func _brakes() -> void:
	_rank(4)
	var a := _unit(3, 0, "", "pistola", ["segunda_piel"])
	_unit(3, 1)
	await _start()
	for i in 6:
		a.add_shield(a.get_max_health() * 0.12)
	_is("escudo total del 25 % como mucho", a.shield / a.get_max_health(), 0.25)
	a.root(1.0)
	await _seconds(1.1)
	a.root(1.0)
	_yes("3 s sin volver a quedar clavado", a.root_left <= 0.0)
	a.knockdown(1.0, 1.0, 0.0)
	_yes("ni tumbado por un cable", a.stun_left <= 0.0)
	await _seconds(3.1)
	a.root(1.0)
	_yes("pasados 3 s, sí", a.root_left > 0.9)
	await _clear()
