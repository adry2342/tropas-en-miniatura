class_name Effects
extends RefCounted
## Comportamientos especiales de especialidades, habilidades y objetos (se despachan por effect_id).
## Cada tropa crea su propio Effects al empezar el combate; troop.gd llama a los ganchos.
##   on_fight_start · on_process(delta) · on_before_shot · on_hit · on_damaged · on_ally_died · on_kill
## v4 — mecánicas de especialidad (con sinergias entre ellas):
##   supresion (Soldado) · tirador_elite + guardia (Vigía) · primeros_auxilios + estabilizar (Médico)
##   radio (Radioperador: marcar y artillería)
## v0.8: Infiltrado, Saboteador, Mecánico y los rangos I–IV de todos están en specialty_effects.gd (`sp`).
## v6: Municionero y Zapador retirados; su código (reparto_municion, minas, carga_hueca) queda sin uso
##   por si se reaprovecha.

## Granada (objeto): solo se lanza a media distancia tirando a cerca. Más cerca o más lejos, no.
const GRENADE_MIN_RANGE := 70.0
const GRENADE_MAX_RANGE := 210.0
const GRENADE_FIRST_DELAY := 0.5  # la primera granada sale a la mitad del cooldown
const OFFICER_TICK := 0.25
const MINE_SCRIPT := preload("res://Scripts/Battle/mine.gd")
const SPECIALTY_SCRIPT := preload("res://Scripts/Systems/specialty_effects.gd")
const FIELD_KIT_SCRIPT := preload("res://Scripts/Battle/field_kit.gd")
const MINE_SPACING := 44.0
const ARTILLERY_CLUSTER_RADIUS := 90.0
const ARTILLERY_SPREAD := 34.0
const ANTI_ARMOR_BOSS_MULT := 1.3
## Granadas (objetos): effect_id -> aspecto de la explosión ("fire" normal, "flash" cegadora, "gas").
const GRENADE_KINDS := {"granada": "fire", "granada_cegadora": "flash", "granada_gas": "gas"}

var troop: Node = null
var active: Dictionary = {}       # effect_id -> params (fusionados)
var botiquin_used: bool = false
var stabilize_used: bool = false
var artillery_done: bool = false
var marks_done: int = 0
var mines_placed: int = 0
var suppressions: int = 0
var grenades_thrown: int = 0
# Vigía (En guardia)
var in_guard: bool = false
var reaction_pending: bool = false
var reactions: int = 0
var _react_cd: float = 0.0
var _guard_moved: float = 0.0   # s seguidos andando (rango II: no pierde la guardia enseguida)
var _seen: Dictionary = {}   # enemigos que ya entraron en su alcance (instance_id → true)
var heal_done: float = 0.0        # total curado por esta tropa (a sí misma o a aliados)
var _timers: Dictionary = {}
var _regen_shown: float = 0.0
var _regen_text_t: float = 0.0
## Habilidades generales con mecánica propia (Scripts/Systems/skill_effects.gd).
var sk: SkillEffects = null
## Rangos y especialidades con lógica propia.
var sp: RefCounted = null
## Objetos que se plantan en el suelo (Scripts/Battle/field_kit.gd).
var tactics: RefCounted
var kit: RefCounted = null


func _init(t: Node) -> void:
	troop = t
	active = collect(t.card if t else null)
	sk = SkillEffects.new(self, t)
	sp = SPECIALTY_SCRIPT.new(self, t)
	kit = FIELD_KIT_SCRIPT.new(self, t)
	tactics = preload("res://Scripts/Systems/field_tactics.gd").new(t)


## Reúne los efectos de la especialidad, habilidades y objetos con sus parámetros.
## Si un efecto aparece dos veces (camuflaje + traje ghillie), se queda el mayor de cada parámetro.
static func collect(card: TroopCard) -> Dictionary:
	var out := {}
	if card == null:
		return out
	if card.specialty and card.specialty.passive_effect_id != "":
		_merge(out, card.specialty.passive_effect_id, card.specialty.passive_params)
	if card.specialty:
		for eid in card.specialty.extra_effects:
			_merge(out, String(eid), card.specialty.extra_effects[eid])
		# Mejoras de especialidad del perfil (meta-progresión): solo tropas del jugador
		if not card.is_enemy:
			var rank := SpecialtyProgression.current_rank(card.specialty.id)
			if rank > 0:
				var pe := SpecialtyProgression.effects_for(card.specialty.id, rank)
				for eid in pe:
					_merge(out, String(eid), pe[eid])
	for s in card.skills:
		if s and s.effect_id != "":
			_merge(out, s.effect_id, s.params)
	for it in card.items:
		if it and it.effect_id != "":
			_merge(out, it.effect_id, it.params)
	return out


static func _merge(out: Dictionary, id: String, params: Dictionary) -> void:
	if not out.has(id):
		out[id] = params.duplicate()
		return
	var cur: Dictionary = out[id]
	for k in params:
		var v = params[k]
		if (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) and cur.has(k):
			cur[k] = maxf(float(cur[k]), float(v))
		else:
			cur[k] = v


func has(id: String) -> bool:
	return active.has(id)


func p(id: String, key: String, default: float) -> float:
	return float(active.get(id, {}).get(key, default))


func has_param(id: String, key: String) -> bool:
	return p(id, key, 0.0) > 0.0


func _heal_mult() -> float:
	return float(troop.stats.get("heal_mult", 1.0))


func _allies(include_self: bool = false) -> Array:
	var out: Array = []
	for t in troop.get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(t) or t.is_queued_for_deletion() or t.has_meta("is_drag_preview"):
			continue
		if not ("team" in t) or t.team != troop.team or t.is_dead:
			continue
		if t == troop and not include_self:
			continue
		out.append(t)
	return out


# ---------------------------------------------------------------- ganchos

func on_fight_start() -> void:
	if has("camuflaje"):
		troop.camo_left = p("camuflaje", "duration", 3.0)
	if has("adrenalina"):
		var dur := p("adrenalina", "duration", 5.0)
		troop.add_buff("adrenalina", "fire_rate", p("adrenalina", "fire_rate", 40.0), dur)
		troop.add_buff("adrenalina_mov", "move_speed", p("adrenalina", "move_speed", 27.0), dur)
		troop.show_text("💉 ¡Adrenalina!", Color(1.0, 0.45, 0.3), 12, -6.0)
	for gk in GRENADE_KINDS:
		if has(gk):
			_timers[gk] = p(gk, "cooldown", 6.0) * (1.0 - GRENADE_FIRST_DELAY)
	if has("primeros_auxilios"):
		_timers["primeros_auxilios"] = 0.0
	if has("oficial"):
		_timers["oficial"] = 0.0
	if has("reparto_municion"):
		_timers["municion"] = 0.0
	if has("radio"):
		var every := p("radio", "mark_interval", 4.0)
		_timers["radio_mark"] = every - p("radio", "first_mark", every * 0.5)
		_timers["artillery"] = 0.0
	if has("minas"):
		_place_mines()
	sk.on_fight_start()
	tactics.start()
	sp.on_fight_start()
	troop.update_visuals()


func on_process(delta: float) -> void:
	tactics.step(delta)
	if troop.is_dead:
		return
	if has("primeros_auxilios"):
		_timers["primeros_auxilios"] += delta
		if _timers["primeros_auxilios"] >= p("primeros_auxilios", "interval", 4.0):
			if _first_aid():
				_timers["primeros_auxilios"] = 0.0
	if has("autocuracion"):
		_self_regen(delta)
	if has("oficial"):
		_timers["oficial"] += delta
		if _timers["oficial"] >= OFFICER_TICK:
			_timers["oficial"] = 0.0
			var r := p("oficial", "radius", 180.0)
			for a in _allies(false):
				if a.global_position.distance_to(troop.global_position) <= r:
					a.add_buff("oficial", "fire_rate", p("oficial", "fire_rate", 15.0), OFFICER_TICK * 2.0)
	for gk in GRENADE_KINDS:
		if has(gk):
			_timers[gk] += delta
			# Sinergia: un Zapador lanza las granadas un 30 % más a menudo
			var gcd := p(gk, "cooldown", 6.0) * (0.7 if has("minas") else 1.0)
			if _timers[gk] >= gcd:
				if _throw_grenade(gk):
					_timers[gk] = 0.0
	if has("reparto_municion"):
		_timers["municion"] += delta
		if _timers["municion"] >= OFFICER_TICK:
			_timers["municion"] = 0.0
			var rr := p("reparto_municion", "radius", 170.0)
			for a in _allies(false):
				if a.global_position.distance_to(troop.global_position) <= rr:
					a.add_buff("municion", "reload", p("reparto_municion", "reload", -0.6), OFFICER_TICK * 2.0)
	if has("guardia"):
		_tick_guard(delta)
	sk.on_process(delta)
	sp.on_process(delta)
	kit.on_process(delta)
	if has("radio"):
		_timers["radio_mark"] += delta
		if _timers["radio_mark"] >= p("radio", "mark_interval", 4.0):
			if _radio_mark():
				_timers["radio_mark"] = 0.0
		if not artillery_done:
			_timers["artillery"] += delta
			if _timers["artillery"] >= p("radio", "artillery_delay", 6.0) - p("radio", "artillery_rush", 0.0) and _call_artillery():
				artillery_done = true


## Vigía · En guardia: quieto still_time → más alcance y precisión; cada enemigo que ENTRA en su
## alcance estando en guardia recibe un disparo de reacción inmediato (uno por enemigo y combate).
func _tick_guard(delta: float) -> void:
	# Los efectos se combinan por máximo. El ahorro se aplica tras la fusión.
	var delay := p("guardia", "still_time", 1.2) - p("guardia", "still_time_bonus", 0.0)
	_guard_moved = _guard_moved + delta if troop.still_time <= 0.0 else 0.0
	var g: bool = troop.still_time >= maxf(0.0, delay) or (in_guard and _guard_moved < p("guardia", "grace", 0.0))
	if g != in_guard:
		in_guard = g
		if g:
			troop.show_text("🔭 En guardia", Color(0.6, 0.8, 1.0), 11, 8.0)
		troop.queue_redraw()
	if g:
		troop.add_buff("guardia", "range", p("guardia", "range", 50.0), 0.3)
	_react_cd -= delta
	var r: float = troop.get_attack_range()
	for e in troop.get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(e) or e.is_dead or not ("team" in e) or e.team == troop.team:
			continue
		var id: int = e.get_instance_id()
		if _seen.has(id) or troop.global_position.distance_to(e.global_position) > r:
			continue
		var shot: bool = g and _react_cd <= 0.0 and troop.reaction_shot(e)
		if shot or p("guardia", "hold", 0.0) <= 0.0: # rango III: la reacción no se pierde, espera a poder disparar
			_seen[id] = true
		if shot:
			_react_cd = p("guardia", "reaction_cd", 0.8)
			if p("guardia", "pinned_damage", 0.0) > 0.0 and _is_pinned(e):
				_react_cd = p("guardia", "pinned_cd", 0.8)
			reactions += 1


## Bonos para el disparo que va a salir: {accuracy, damage_pct}.
func on_before_shot() -> Dictionary:
	var b := {"accuracy": 0.0, "damage_pct": 0.0}
	if has("guardia") and in_guard:
		b.accuracy += p("guardia", "accuracy", 0.1)
	if reaction_pending:
		reaction_pending = false
		b.damage_pct += p("guardia", "reaction_damage", 0.5)
		b["reaction"] = true
		if _is_pinned(troop.target):
			b.damage_pct += p("guardia", "pinned_damage", 0.0)
	if has("paciencia") and troop.still_time >= p("paciencia", "still_time", 1.0):
		b.accuracy += p("paciencia", "accuracy", 0.15)
	# Coordenadas precisas (cualquiera): más daño contra blancos marcados
	if has("coordenadas"):
		var tm = troop.target
		if tm != null and is_instance_valid(tm) and tm.marked_left > 0.0:
			b.damage_pct += p("coordenadas", "vs_marked", 0.2)
	# Sinergia: el Vigía remata a quien está suprimido (Soldado) o marcado (Radioperador)
	if has("tirador_elite"):
		var t = troop.target
		if _is_pinned(t):
			b.damage_pct += p("tirador_elite", "damage_vs_pinned", 0.2)
	tactics.before(b)
	sk.before_shot(b)
	sp.before_shot(b)
	return b


## Suprimido (Soldado) o marcado (Radioperador).
func _is_pinned(t) -> bool:
	return t != null and is_instance_valid(t) and (t.suppressed_left > 0.0 or t.marked_left > 0.0)


func on_hit(victim: Node, info: Dictionary) -> void:
	sk.on_hit(victim, info)
	sp.on_hit(victim, info)
	# Enlace táctico (cualquiera): sus impactos marcan al blanco un momento (+daño recibido de todos)
	if has("enlace") and is_instance_valid(victim) and not victim.is_dead and not info.get("friendly_fire", false):
		victim.marked_left = maxf(victim.marked_left, p("enlace", "hit_mark", 2.0))
		victim.marked_bonus = maxf(victim.marked_bonus, p("enlace", "mark_bonus", 0.1))
	# Soldado: fuego de supresión — el blanco pierde precisión, velocidad y cadencia un momento
	if has("supresion") and is_instance_valid(victim) and not victim.is_dead and not info.get("friendly_fire", false):
		victim.apply_suppression(p("supresion", "duration", 1.5), p("supresion", "weaken", 0.0))
		suppressions += 1


func on_damaged(_amount: float) -> void:
	sk.on_damaged(_amount)
	sp.on_damaged()
	kit.on_damaged()
	tactics.damaged(_amount)
	if has("botiquin") and not botiquin_used and troop.health > 0.0 \
			and troop.health < troop.get_max_health() * p("botiquin", "threshold", 0.4):
		botiquin_used = true
		var healed: float = troop.heal(troop.get_max_health() * p("botiquin", "heal_pct", 0.35) * _heal_mult())
		heal_done += healed
		CombatFX.text(troop.get_parent(), troop.global_position + Vector2(0, -troop.overlay_top() - 30), "🩹 Botiquín", Color(0.5, 1.0, 0.6), 12)


func on_ally_died(_ally: Node) -> void:
	sk.on_ally_died(_ally)
	if has("venganza"):
		troop.add_buff("venganza", "fire_rate", p("venganza", "fire_rate", 30.0), p("venganza", "duration", 4.0))
		troop.add_buff("venganza_mov", "move_speed", 14.0, p("venganza", "duration", 4.0))
		CombatFX.text(troop.get_parent(), troop.global_position + Vector2(0, -troop.overlay_top() - 30), "¡Venganza!", Color(1.0, 0.4, 0.3), 12)


## Cae cualquier tropa de verdad, de los dos bandos.
func on_unit_died(dead: Node) -> void:
	sk.on_unit_died(dead)
	sp.on_unit_died(dead)


func on_kill(_victim: Node) -> void:
	sk.on_kill(_victim)


# ---------------------------------------------------------------- efectos con lógica propia

## Médico: cura al aliado más herido (proporción de vida) dentro del radio. Devuelve true si curó.
func _first_aid() -> bool:
	var r := p("primeros_auxilios", "radius", 220.0)
	var best: Node = null
	var best_ratio := 1.0
	var second: Node = null # rango III: el siguiente más herido recibe una parte
	var second_ratio := 1.0
	for a in _allies(true):
		if a.has_meta("machine") or a.global_position.distance_to(troop.global_position) > r:
			continue
		var ratio: float = a.health / maxf(1.0, a.get_max_health())
		if ratio < best_ratio - 0.001:
			second = best
			second_ratio = best_ratio
			best_ratio = ratio
			best = a
		elif ratio < second_ratio - 0.001:
			second_ratio = ratio
			second = a
	if best == null:
		return false
	_treat(best, 1.0)
	var share := p("primeros_auxilios", "second", 0.0)
	if second != null and share > 0.0:
		_treat(second, share)
	return true


## Una cura del Doctor. Desde el rango II quita antes el veneno y la supresión.
func _treat(a: Node, share: float) -> void:
	if has_param("primeros_auxilios", "cleanse") and (a.statuses.has("poison") or a.suppressed_left > 0.0):
		a.statuses.erase("poison")
		a.suppressed_left = 0.0
		a.weaken_pts = 0.0
		a.update_visuals()
		a.show_text("🩺 Limpio", Color(0.6, 1.0, 0.85), 11, 8.0)
	heal_done += a.heal(a.get_max_health() * p("primeros_auxilios", "heal_pct", 0.06) * _heal_mult() * share)
	if a != troop:
		CombatFX.flash(troop.get_parent(), a.global_position, Color(0.4, 1.0, 0.5, 0.5), 22.0, 0.35)


func _self_regen(delta: float) -> void:
	var amount: float = troop.get_max_health() * p("autocuracion", "pct_per_sec", 0.02) * _heal_mult() * delta
	var healed: float = troop.heal(amount, false)
	heal_done += healed
	_regen_shown += healed
	_regen_text_t += delta
	if _regen_text_t >= 1.0:
		_regen_text_t = 0.0
		if _regen_shown >= 0.5:
			troop.show_heal_text(_regen_shown)
		_regen_shown = 0.0


## Lanza la granada si hay un enemigo a media distancia (GRENADE_MIN..MAX_RANGE): primero su
## objetivo, si no el enemigo más cercano dentro de esa franja. Devuelve true si la lanzó.
func _throw_grenade(kind: String = "granada") -> bool:
	if troop.is_throwing():
		return false
	var tgt = troop.target
	if not _grenade_ok(tgt):
		tgt = null
		var best := INF
		for e in troop.get_tree().get_nodes_in_group("troops"):
			if _grenade_ok(e):
				var d: float = troop.global_position.distance_to(e.global_position)
				if d < best:
					best = d
					tgt = e
	if tgt == null:
		return false
	var dmg: float = p(kind, "damage", 30.0) * float(troop.stats.get("damage_mult", 1.0))
	var extra := {"blast": GRENADE_KINDS.get(kind, "fire")}
	if kind == "granada_cegadora":
		extra["suppress"] = p(kind, "blind", 3.0)
	elif kind == "granada_gas":
		extra["poison_pct"] = p(kind, "poison", 36.0) * float(troop.stats.get("damage_mult", 1.0)) / maxf(0.1, dmg)
		extra["poison_duration"] = p(kind, "poison_time", 4.0)
	troop.throw_grenade(tgt, dmg, p(kind, "radius", 70.0), extra)
	grenades_thrown += 1
	return true


func _grenade_ok(t) -> bool:
	if t == null or not is_instance_valid(t) or t.is_dead or not ("team" in t) or t.team == troop.team:
		return false
	var d: float = troop.global_position.distance_to(t.global_position)
	return d >= GRENADE_MIN_RANGE and d <= GRENADE_MAX_RANGE


# ---------------------------------------------------------------- v4: especialidades

## Médico (Estabilizar): la primera vez en el combate que un aliado cercano iba a caer, queda a
## 1 PV y recibe una cura grande. Lo llama troop.take_damage antes de morir. Devuelve true si salvó.
static func try_stabilize(victim: Node) -> bool:
	# Uno por aliado y combate, aunque haya varios Doctores. Los señuelos y las máquinas no cuentan.
	if victim == null or not is_instance_valid(victim) or victim.has_meta("stabilized") or victim.has_meta("summon"):
		return false
	for t in victim.get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(t) or t.is_dead or t == victim or not ("team" in t) or t.team != victim.team:
			continue
		var e: Effects = t.effects
		if e == null or not e.has("estabilizar") or e.stabilize_used:
			continue
		if t.global_position.distance_to(victim.global_position) > e.p("estabilizar", "radius", 220.0):
			continue
		e.stabilize_used = true
		victim.set_meta("stabilized", true)
		victim.guard_left = e.p("estabilizar", "guard_time", 0.0)
		victim.guard_mult = 1.0 - e.p("estabilizar", "guard", 0.0)
		victim.health = 1.0
		var healed: float = victim.heal(victim.get_max_health() * e.p("estabilizar", "heal_pct", 0.25) * e._heal_mult())
		e.heal_done += healed
		victim.show_text("🩺 ¡Estabilizado!", Color(0.5, 1.0, 0.6), 13, -16.0)
		CombatFX.flash(victim.get_parent(), victim.global_position, Color(0.4, 1.0, 0.5, 0.6), 30.0, 0.4)
		return true
	return false


## Zapador: coloca sus minas delante de su casilla (hacia el enemigo), en su carril.
func _place_mines() -> void:
	var n: int = int(p("minas", "count", 1.0)) + int(p("mas_minas", "extra", 0.0))
	# v4.1: la mina va en MITAD del campo, en la fila (carril) del zapador: es por donde pasan
	# los dos bandos al chocar, no delante de su casilla (allí casi nunca llega el enemigo)
	var mid_x: float = troop.field_rect(troop.get_tree()).get_center().x
	var parent: Node = troop.get_parent()
	if parent == null:
		return
	for i in n:
		var m = MINE_SCRIPT.new()
		m.team = troop.team
		m.owner_troop = troop
		m.damage = p("minas", "damage", 45.0) * float(troop.stats.get("damage_mult", 1.0))
		m.radius = p("minas", "radius", 70.0)
		m.trigger_radius = p("minas", "trigger", 30.0)
		m.visible_to_player = troop.team == 0
		var off_y := (float(i) - (n - 1) * 0.5) * MINE_SPACING
		m.position = Vector2(mid_x, troop.global_position.y + off_y)
		parent.add_child(m)
		mines_placed += 1


## Radioperador: marca al enemigo más peligroso a su alcance de radio. Marcado = recibe más daño
## de todos, pierde el camuflaje y atrae el fuego (los aliados lo prefieren como objetivo).
func _radio_mark() -> bool:
	var rng_ := p("radio", "mark_range", 450.0)
	var best: Node = null
	var best_v := -1.0
	for t in troop.get_tree().get_nodes_in_group("troops"):
		if not is_instance_valid(t) or t.is_dead or t.has_meta("is_drag_preview") or not ("team" in t) or t.team == troop.team:
			continue
		if t.global_position.distance_to(troop.global_position) > rng_:
			continue
		var v: float = t.threat_value()
		if v > best_v:
			best_v = v
			best = t
	if best == null:
		return false
	best.marked_left = p("radio", "mark_duration", 4.0) + p("enlace", "mark_duration", 0.0)
	best.marked_bonus = maxf(best.marked_bonus, p("radio", "mark_bonus", 0.15) + p("enlace", "mark_bonus", 0.0))
	best.camo_left = 0.0
	best.unseen_left = 0.0
	best.update_visuals()
	marks_done += 1
	best.show_text("📡 Marcado", Color(1.0, 0.45, 0.35), 11, 8.0)
	CombatFX.flash(best.get_parent(), best.global_position, Color(1.0, 0.25, 0.2, 0.45), 26.0, 0.4)
	return true


## Radioperador: una vez por combate pide fuego de artillería sobre el grupo enemigo más denso.
## Los proyectiles caen tras un aviso y solo dañan al enemigo.
func _call_artillery() -> bool:
	var enemies: Array = []
	for t in troop.get_tree().get_nodes_in_group("troops"):
		if is_instance_valid(t) and not t.is_dead and not t.has_meta("is_drag_preview") and "team" in t and t.team != troop.team:
			enemies.append(t)
	if enemies.is_empty():
		return false
	var best: Node = enemies[0]
	var best_n := -1
	for e in enemies:
		var n := 0
		for o in enemies:
			if o.global_position.distance_to(e.global_position) <= ARTILLERY_CLUSTER_RADIUS:
				n += 1
		if n > best_n:
			best_n = n
			best = e
	var center: Vector2 = best.global_position
	var shells: int = int(p("radio", "shells", 3.0)) + int(p("coordenadas", "extra_shells", 0.0))
	var dmg: float = p("radio", "shell_damage", 26.0) * float(troop.stats.get("damage_mult", 1.0)) * (1.0 + p("coordenadas", "damage_pct", 0.0))
	var radius := p("radio", "shell_radius", 60.0)
	var parent: Node = troop.get_parent()
	var tree := troop.get_tree()
	var team: int = troop.team
	var radio_ref: WeakRef = weakref(troop)
	var battle_ref: WeakRef = weakref(parent)
	troop.show_text("📡 ¡Artillería en camino!", Color(1.0, 0.8, 0.35), 12, -6.0)
	CombatFX.flash(parent, center, Color(1.0, 0.3, 0.2, 0.25), 70.0, 0.9)
	for i in shells:
		var pos := center + Vector2(randf_range(-ARTILLERY_SPREAD, ARTILLERY_SPREAD), randf_range(-ARTILLERY_SPREAD, ARTILLERY_SPREAD))
		tree.create_timer(0.8 + 0.25 * i, false).timeout.connect(func():
			# El temporizador puede sobrevivir a la ronda y a quien pidió el fuego.
			var battle := battle_ref.get_ref() as Node
			if not is_instance_valid(battle) or not battle.is_inside_tree() or battle.is_queued_for_deletion():
				return
			var att := radio_ref.get_ref() as Node
			CombatFX.explosion(battle, pos, radius)
			for e in CombatFX.enemies_in_radius(tree, pos, radius, team):
				var f := clampf(e.global_position.distance_to(pos) / radius, 0.0, 1.0)
				CombatFX.apply_hit(e, {"damage": dmg * lerpf(1.0, 0.35, f), "lethal": false,
						"attacker": att if is_instance_valid(att) else null, "artillery": true}))
	return true
