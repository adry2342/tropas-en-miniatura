extends RefCounted
## Especialidades con lógica propia: rangos I–IV de todas y base de Infiltrado, Saboteador y Mecánico (v0.8).
## Cada tropa tiene la suya en effects.sp. Las cifras vienen de los .tres (base) y de
## SpecialtyProgression.DEFAULT_TREES (rangos, solo del jugador); aquí nunca se mira el rango.
##   supresion / rafaga / ultima_linea (Soldado) · infiltrado (Infiltrado) · sabotaje (Saboteador) · taller (Mecánico)
## Doctor, Radioperador y Vigía siguen en effects.gd con parámetros nuevos.

const MINE_SCRIPT := preload("res://Scripts/Battle/mine.gd")
const TURRET_PATH := "res://Scripts/Battle/field_turret.gd" # se carga al usarla: hereda de troop.gd
const MAX_GROUND_ITEMS := 3      # cepos, minas y cables con los que puede empezar un Saboteador
const ENTRY_TIME := 0.5          # aviso en el suelo antes de aparecer tras las líneas
const CLEARANCE := 46.0          # hueco libre alrededor de quien aparece
const SPARE_DELAY := 1.6         # lo que tarda en montar la torreta de emergencia
const SABOTAGE_CHECK := 0.25

var _effects: WeakRef
var e: Effects:
	get:
		return _effects.get_ref() as Effects
var troop: Node

var _first := true
var _pinned: Dictionary = {}     # Soldado: a quién suprimió y hasta cuándo (instance_id → reloj)
var _clock := 0.0
var _last_line_used := false
var _escape_used := false
var _entry_left := 0.0           # Infiltrado IV: segundos hasta aparecer
var _entry_mark: Node2D = null
var _shield_left := 0.0          # escudo con caducidad
var _entry_shield := 0.0
var _targets: Array = []         # Saboteador: armas ya preparadas
var _pick_t := 0.0
var turret: Node2D = null
var _spare_used := false
var _spare_t := -1.0


func _init(effects: Effects, t: Node) -> void:
	_effects = weakref(effects)
	troop = t


func has(id: String) -> bool:
	return e.has(id)


func p(id: String, key: String, def: float) -> float:
	return e.p(id, key, def)


func _alive(n) -> bool:
	return n != null and is_instance_valid(n) and not n.is_queued_for_deletion() and not n.is_dead


## Compañeros de verdad, del más cercano al más lejano.
func _near_allies(radius := INF) -> Array:
	var out: Array = e.sk._real_allies(false).filter(func(a): return a.global_position.distance_to(troop.global_position) <= radius)
	out.sort_custom(func(a, b): return a.global_position.distance_squared_to(troop.global_position) < b.global_position.distance_squared_to(troop.global_position))
	return out


# ================================================================ ganchos

func on_fight_start() -> void:
	if has("infiltrado"):
		troop.unseen_left = p("infiltrado", "stealth", 1.5)
		if p("infiltrado", "rush", 0.0) > 0.0:
			troop.add_buff("infiltrado_mov", "move_speed", p("infiltrado", "rush", 0.0), p("infiltrado", "rush_time", 2.5))
		if p("infiltrado", "behind", 0.0) > 0.0:
			_cross_lines()


func on_process(delta: float) -> void:
	_clock += delta
	if _first: # todas las tropas han hecho ya su propio arranque
		_first = false
		if has("taller") and not troop.chose_bike:
			_open_workshop()
		if has("sabotaje"):
			_place_tools()
	if _entry_left > 0.0:
		_entry_left -= delta
		if _entry_left <= 0.0:
			_arrive()
	if _shield_left > 0.0:
		_shield_left -= delta
		if _shield_left <= 0.0:
			troop.shield = maxf(0.0, troop.shield - _entry_shield)
			_entry_shield = 0.0
			troop.update_health_bar()
	if has("sabotaje"):
		_pick_t -= delta
		if _pick_t <= 0.0:
			_pick_t = SABOTAGE_CHECK
			_rig_weapons()
	if has("taller") and not troop.chose_bike:
		_watch_turret(delta)


func before_shot(b: Dictionary) -> void:
	var extra := p("infiltrado", "backstab", 0.0)
	var t = troop.target
	if extra > 0.0 and _alive(t) and t.get("target") != troop and _alive(t.get("target")):
		b.damage_pct += extra / TroopStats.PTS


func on_hit(victim: Node, info: Dictionary) -> void:
	if not is_instance_valid(victim) or victim.is_dead or info.get("friendly_fire", false):
		return
	if has("supresion"):
		_pinned[victim.get_instance_id()] = _clock + p("supresion", "duration", 1.5)
	if info.get("reaction", false) and p("guardia", "slow", 0.0) > 0.0:
		victim.add_buff("vigia_freno", "move_speed", -p("guardia", "slow", 0.0), p("guardia", "slow_time", 1.5))


func on_damaged() -> void:
	var ratio: float = troop.health / maxf(1.0, troop.get_max_health())
	if has("ultima_linea") and not _last_line_used and ratio < p("ultima_linea", "threshold", 0.35):
		_last_line_used = true
		var saved: Array = [troop] + _near_allies(p("ultima_linea", "radius", 220.0)).slice(0, int(p("ultima_linea", "allies", 2.0)))
		for a in saved:
			_shield(a, p("ultima_linea", "shield", 0.12))
		troop.show_text("🛡️ ¡Última línea!", Color(0.6, 0.85, 1.0), 13, -12.0)
	var escape := p("infiltrado", "escape", 0.0)
	if escape > 0.0 and not _escape_used and ratio < escape and not troop.is_busy() and _entry_left <= 0.0:
		_escape_used = true
		_smoke_out()


func on_unit_died(dead: Node) -> void:
	if not has("rafaga") or dead.team == troop.team:
		return
	if dead.get("last_attacker") != troop and float(_pinned.get(dead.get_instance_id(), -1.0)) < _clock:
		return
	for a in [troop] + _near_allies(p("rafaga", "radius", 200.0)).slice(0, 1):
		a.add_buff("rafaga", "fire_rate", p("rafaga", "fire_rate", 12.0), p("rafaga", "duration", 3.0))
		CombatFX.flash(troop._fx_parent(), a.global_position, Color(1.0, 0.8, 0.3, 0.45), 22.0, 0.3)
	troop.show_text("🔥 ¡Ahora!", Color(1.0, 0.8, 0.35), 12, -6.0)


# Se consume primero la parte temporal. Al caducar se conserva lo ganado después.
func on_shield_absorbed(amount: float) -> void:
	_entry_shield = maxf(0.0, _entry_shield - amount)


func _shield(unit: Node, share: float) -> void:
	if unit.add_shield(unit.get_max_health() * share) > 0.0:
		CombatFX.flash(troop._fx_parent(), unit.global_position, Color(0.55, 0.8, 1.0, 0.5), 26.0, 0.35)


# ================================================================ Infiltrado

## Rango IV: se esfuma y a los ENTRY_TIME s aparece en la retaguardia rival. Hasta entonces sigue en su
## casilla (así el despliegue guardado no cambia), sin disparar y sin que nadie le apunte.
func _cross_lines() -> void:
	var spot := _rear_spot()
	if spot == Vector2.INF:
		return
	_entry_left = ENTRY_TIME
	troop.hold_action(ENTRY_TIME)
	troop.camo_left = maxf(troop.camo_left, ENTRY_TIME)
	troop.set_meta("ghosting", true)
	troop._drop_aggro()
	troop.update_visuals()
	SkillFX.smoke(troop._fx_parent(), troop.global_position + Vector2(0, 20), 26.0)
	_entry_mark = SkillFX.EntryMark.new()
	_entry_mark.life = ENTRY_TIME
	_entry_mark.set_meta("spot", spot)
	_entry_mark.add_to_group("infiltration_marks")
	troop._fx_parent().add_child(_entry_mark)
	_entry_mark.global_position = spot + Vector2(0, DeploymentGrid.FOOT_OFFSET)


func _arrive() -> void:
	var spot: Vector2 = _entry_mark.get_meta("spot") if is_instance_valid(_entry_mark) else Vector2.INF
	if is_instance_valid(_entry_mark):
		_entry_mark.remove_from_group("infiltration_marks")
	if spot == Vector2.INF or not _is_free(spot):
		spot = _rear_spot() # alguien se ha metido en medio: otra casilla
	troop.remove_meta("ghosting")
	if not has("camuflaje"):
		troop.camo_left = 0.0
	if spot != Vector2.INF:
		troop.global_position = spot
		troop.home_y = spot.y
		troop.velocity = Vector2.ZERO
		troop.reset_physics_interpolation()
		troop.target = null
		SkillFX.smoke(troop._fx_parent(), spot + Vector2(0, 20), 32.0)
		troop.show_text("🗡️ ¡Tras las líneas!", Color(0.85, 0.7, 1.0), 13, -8.0)
	troop.unseen_left = p("infiltrado", "ambush", 2.5)
	troop.cover_holds = true
	var previous_shield: float = troop.shield
	_shield_left = p("infiltrado", "shield_time", 2.5)
	_shield(troop, p("infiltrado", "shield", 0.12))
	_entry_shield = troop.shield - previous_shield
	troop.update_visuals()


## Casilla rival libre más atrasada de su misma fila; si las dos del fondo están ocupadas, la fila vecina.
func _rear_spot() -> Vector2:
	var cells := _enemy_cells()
	var row := 0
	var best := INF
	for r in 5:
		var gap: float = absf(cells[r * 4].y - troop.home_y)
		if gap < best:
			best = gap
			row = r
	for cols in [[0, 1], [2, 3]]:
		for step in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
			if row + step < 0 or row + step > 4:
				continue
			for c in cols:
				var at: Vector2 = cells[(row + step) * 4 + c]
				if _is_free(at):
					return at
	return Vector2.INF


func _is_free(at: Vector2) -> bool:
	for t in TroopRegistry.troops(troop.get_tree()):
		if t != troop and is_instance_valid(t) and not t.has_meta("is_drag_preview") and t.global_position.distance_to(at) < CLEARANCE:
			return false
	for m in troop.get_tree().get_nodes_in_group("infiltration_marks"):
		if m != _entry_mark and m.get_meta("spot", Vector2.INF).distance_to(at) < CLEARANCE:
			return false
	return true


## Casillas del bando contrario (índice = fila*4+columna; la columna 0 es su retaguardia).
func _enemy_cells() -> Array[Vector2]:
	var grid: DeploymentGrid = troop.get_tree().get_first_node_in_group("deployment_grid")
	if grid:
		return grid.enemy_cells if troop.team == 0 else grid.grid_cells
	grid = DeploymentGrid.new() # simuladores: sin tablero en la escena
	var out: Array[Vector2] = []
	for i in 20:
		out.append(grid._body_at(i, troop.team == 0))
	grid.free()
	return out


## Rango III: bomba de humo, un segundo sin ser objetivo y un salto lejos del rival más cercano.
func _smoke_out() -> void:
	var near: Node = null
	var bd := INF
	for t in e.sk._enemies():
		var d: float = t.global_position.distance_to(troop.global_position)
		if d < bd:
			bd = d
			near = t
	SkillFX.smoke(troop._fx_parent(), troop.global_position + Vector2(0, 10), 34.0)
	troop.show_text("💨 ¡Humo!", Color(0.85, 0.8, 0.95), 13, -8.0)
	troop.camo_left = maxf(troop.camo_left, p("infiltrado", "vanish", 1.0))
	troop.set_meta("ghosting", true)
	troop._drop_aggro()
	troop.update_visuals()
	if troop.root_left > 0.0:
		return # clavado en un cepo: desaparece, pero no salta
	var dir: Vector2 = near.global_position.direction_to(troop.global_position) if near else Vector2(troop.back_dir(), 0.0)
	var f: Rect2 = troop.field_rect(troop.get_tree())
	troop.hop_to((troop.global_position + dir * p("infiltrado", "jump", 70.0)).clamp(f.position + Vector2(8, 8), f.end - Vector2(8, 8)))


# ================================================================ Saboteador

## Prepara el arma de los enemigos más peligrosos. El sabotaje salta con su primer ataque; si el elegido
## cae antes de usarla, pasa al siguiente.
func _rig_weapons() -> void:
	_targets = _targets.filter(func(t): return is_instance_valid(t) and (not t.is_dead or t.sabotage.is_empty()))
	while _targets.size() < int(p("sabotaje", "targets", 1.0)):
		var best: Node = null
		var top := -1.0
		for t in e.sk._enemies():
			if t.has_meta("summon") or t.was_sabotaged:
				continue
			var v: float = t.threat_value()
			if v > top:
				top = v
				best = t
		if best == null:
			return
		var share := 1.0 if _targets.is_empty() else p("sabotaje", "second", 0.5) # al segundo, la mitad de efecto y de tiempo
		best.was_sabotaged = true
		best.sabotage = {
			"fire_rate": p("sabotaje", "fire_rate", 25.0) * share, "accuracy": p("sabotaje", "accuracy", 15.0) * share,
			"duration": p("sabotaje", "duration", 3.5) * share, "exposed": p("sabotaje", "exposed", 0.0) * share,
			"jam": p("sabotaje", "jam", 0.0), "jam_max": p("sabotaje", "jam_max", 2.0), "block": p("sabotaje", "block", 0.0),
		}
		_targets.append(best)


## Cepo y mina gratis, sin pasar de MAX_GROUND_ITEMS con los de sus habilidades.
func _place_tools() -> void:
	var room := MAX_GROUND_ITEMS
	for m in troop.get_tree().get_nodes_in_group("mines") + troop.get_tree().get_nodes_in_group("tripwires"):
		if is_instance_valid(m) and m.owner_troop == troop:
			room -= 1
	var mult := float(troop.stats.get("damage_mult", 1.0))
	for kind in ["mina", "cepo"]:
		if room <= 0 or p("sabotaje", kind, 0.0) <= 0.0:
			continue
		room -= 1
		var m = MINE_SCRIPT.new()
		m.team = troop.team
		m.owner_troop = troop
		m.visible_to_player = troop.team == 0
		m.trap_mode = kind == "cepo"
		m.damage = p("sabotaje", kind, 0.0) * mult
		m.radius = 65.0
		m.trigger_radius = 26.0 if m.trap_mode else 34.0
		m.root_time = p("sabotaje", "root", 1.5)
		empower(m)
		m.position = e.sk._trap_spots(1)[0]
		troop._fx_parent().add_child(m)


## Rango III: sus cepos, minas, cebos y cables son más fuertes y frenan. Lo llama quien los coloca.
func empower(item: Node) -> void:
	var extra := p("sabotaje", "power", 0.0)
	if extra <= 0.0:
		return
	if "damage" in item:
		item.damage *= 1.0 + extra
	else: # cable
		item.stun *= 1.0 + extra
		item.downed *= 1.0 + extra
	item.slow = p("sabotaje", "trap_slow", 25.0)
	item.slow_time = p("sabotaje", "trap_slow_time", 2.0)


# ================================================================ Mecánico

func dismount_workshop() -> void:
	if has("taller") and not troop.card.is_enemy:
		turret = _deploy(int(p("taller", "level", 0.0)), 1.0)


func _open_workshop() -> void:
	var near := _near_allies()
	var who: Node = near[0] if not near.is_empty() else troop
	_shield(who, p("taller", "shield", 0.08))
	who.show_text("🔧 Blindado", Color(0.75, 0.88, 1.0), 12, -4.0)
	if not troop.card.is_enemy: # el Mecánico rival no trae torreta
		turret = _deploy(int(p("taller", "level", 0.0)), 1.0)


func _deploy(level: int, health_share: float) -> Node2D:
	var t: Node2D = load("res://Scenes/Troops/troop.tscn").instantiate()
	t.set_script(load(TURRET_PATH))
	t.prepare(troop, level, health_share, p("taller", "bullet_slow", 0.0))
	var f: Rect2 = troop.field_rect(troop.get_tree())
	var at := Vector2.INF
	for side: Vector2 in [Vector2(62, 0), Vector2(50, 44), Vector2(50, -44), Vector2(0, 58), Vector2(0, -58), Vector2(-60, 0)]:
		var spot: Vector2 = troop.global_position + Vector2(-troop.back_dir() * side.x, side.y)
		if f.has_point(spot) and (at == Vector2.INF or _is_free(spot)):
			at = spot
			if _is_free(spot):
				break
	t.position = at if at != Vector2.INF else troop.global_position
	troop._fx_parent().add_child(t)
	t.reset_physics_interpolation()
	t.start_as_summon(0.0, 1.0)
	SkillFX.smoke(troop._fx_parent(), t.global_position + Vector2(0, 34), 18.0)
	return t


## Rango IV: si le destruyen la máquina, monta una torreta de emergencia. Una vez por combate.
func _watch_turret(delta: float) -> void:
	if _spare_used or p("taller", "spare", 0.0) <= 0.0 or troop.card.is_enemy or _alive(turret):
		return
	if _spare_t < 0.0:
		_spare_t = SPARE_DELAY
	_spare_t -= delta
	if _spare_t <= 0.0:
		_spare_used = true
		turret = _deploy(2, p("taller", "spare", 0.6))
		troop.show_text("🔧 ¡Otra torreta!", Color(0.8, 0.9, 1.0), 12, -6.0)
