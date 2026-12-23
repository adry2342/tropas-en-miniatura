extends RefCounted
## Equipo de campaña: objetos que la tropa planta en el suelo. Cada uno se gasta una vez por combate.
##   bote_humo · caja_municion · bengala · alambre_espino
## Effects crea uno por tropa. Aquí se decide cuándo se usa cada objeto; los nodos de abajo hacen el resto.

const TICK := 0.25
const FEET := DeploymentGrid.FOOT_OFFSET
const FLARE_FLIGHT := 150 ## Pasos de física que se reserva un blanco mientras la bengala le llega

var troop: Node = null
## Effects ya conserva este objeto: con otra referencia fuerte de vuelta, ninguno de los dos se liberaría.
var _effects: WeakRef
var e: Effects:
	get:
		return _effects.get_ref() as Effects
var used := {}            ## Objetos ya gastados en este combate
var crate_wait := 0.0     ## Segundos hasta poder volver a sacar munición de una caja
var _clock := 0.0


func _init(effects: RefCounted, t: Node) -> void:
	_effects = weakref(effects)
	troop = t


func on_process(delta: float) -> void:
	_clock += delta
	crate_wait = maxf(0.0, crate_wait - delta)
	if troop.is_busy(): # aturdida, haciéndose la muerta o lanzando otra cosa: se guarda para después
		return
	if _ready_to_use("caja_municion"):
		# En su sitio, no en la casilla de salida: espera a pararse para que no se quede atrás.
		if (_clock > 1.0 and troop.still_time > 0.4) or _clock > e.p("caja_municion", "latest", 5.0):
			_place_crate()
	if _ready_to_use("bengala") and _clock >= e.p("bengala", "delay", 2.0) and not troop.reloading:
		_throw_flare()
	if _ready_to_use("alambre_espino"):
		_watch_wire()


func on_damaged() -> void:
	if not _ready_to_use("bote_humo") or troop.health <= 0.0:
		return
	used["bote_humo"] = true
	var s := SmokeScreen.new()
	s.team = troop.team
	s.radius = e.p("bote_humo", "radius", 75.0)
	s.life = e.p("bote_humo", "duration", 4.0)
	s.dodge = e.p("bote_humo", "dodge", 20.0)
	_plant(s, troop.global_position)
	troop.show_text("💨 ¡Humo!", Color(0.92, 0.94, 1.0), 12, -6.0)


## Una recarga cerca de una caja aliada gasta una carga y se acorta. Devuelve lo que tardará.
func shorten_reload(seconds: float) -> float:
	if crate_wait > 0.0 or seconds <= AmmoCrate.WORTH_IT:
		return seconds
	for box in troop.get_tree().get_nodes_in_group("ammo_crates"):
		if box.team == troop.team and box.charges > 0 and box.global_position.distance_to(troop.global_position + Vector2(0, FEET)) <= box.radius:
			crate_wait = box.wait
			box.take(troop)
			return maxf(0.2, seconds - box.cut)
	return seconds


func _ready_to_use(id: String) -> bool:
	return e.has(id) and not used.has(id)


func _plant(node: Node2D, at: Vector2) -> void:
	troop.get_parent().add_child(node)
	node.global_position = at


func _place_crate() -> void:
	used["caja_municion"] = true
	var c := AmmoCrate.new()
	c.team = troop.team
	c.charges = int(e.p("caja_municion", "charges", 3.0))
	c.radius = e.p("caja_municion", "radius", 130.0)
	c.cut = e.p("caja_municion", "cut", 2.0)
	c.wait = e.p("caja_municion", "wait", 3.0)
	_plant(c, troop.global_position + Vector2(30.0 if troop.team else -30.0, FEET - 2.0))
	troop.show_text("📦 ¡Munición!", Color(1.0, 0.85, 0.4), 12, -6.0)


## Prefiere al más peligroso que esté parado: la bengala no se mueve de donde cae.
func _throw_flare() -> void:
	var best: Node = null
	var best_v := 0.0
	var hurry: bool = _clock >= e.p("bengala", "latest", 4.5)
	for t in TroopRegistry.troops(troop.get_tree()):
		if not is_instance_valid(t) or t.is_dead or t.team == troop.team or t.has_meta("summon"):
			continue
		if (t.is_moving and not hurry) or t.marked_left > 0.0: # dos bengalas en el mismo sitio no suman
			continue
		if int(t.get_meta("flare_due", 0)) > Engine.get_physics_frames(): # ya le va una por el aire
			continue
		var v: float = t.threat_value()
		if v > best_v:
			best_v = v
			best = t
	if best == null:
		return
	used["bengala"] = true
	best.set_meta("flare_due", Engine.get_physics_frames() + FLARE_FLIGHT)
	var parent: Node = troop.get_parent()
	var team: int = troop.team
	var f := {"radius": e.p("bengala", "radius", 80.0), "life": e.p("bengala", "duration", 5.0), "mark": e.p("bengala", "mark", 0.15)}
	troop.throw_grenade(best, 0.0, f.radius, {"look": "flare", "label": "🔦 ¡Bengala!", "on_land": func(pos: Vector2) -> void:
		if not is_instance_valid(parent):
			return
		var n := Flare.new()
		n.team = team
		n.radius = f.radius
		n.life = f.life
		n.mark = f.mark
		parent.add_child(n)
		n.global_position = pos})


## El rollo se guarda hasta que alguien se acerca: tendido a ciegas, casi nadie lo pisaba.
func _watch_wire() -> void:
	var reach: float = e.p("alambre_espino", "trigger", 175.0)
	for t in TroopRegistry.troops(troop.get_tree()):
		if not is_instance_valid(t) or t.is_dead or t.team == troop.team or t.has_meta("summon"):
			continue
		var to: Vector2 = t.global_position - troop.global_position
		if to.length() > reach or not t.is_moving or t.velocity.dot(to) >= 0.0: # solo quien viene hacia aquí
			continue
		used["alambre_espino"] = true
		var w := RazorWire.new()
		w.team = troop.team
		w.half = e.p("alambre_espino", "half", 45.0)
		w.life = e.p("alambre_espino", "duration", 8.0)
		w.slow = e.p("alambre_espino", "slow", 30.0)
		w.bite = e.p("alambre_espino", "damage", 6.0)
		# Justo delante de quien se acerca: a medio camino, los que disparan de lejos no llegaban a pisarlo.
		_plant(w, t.global_position - to.normalized() * minf(24.0, to.length() * 0.4) + Vector2(0, FEET))
		troop.show_text("🚧 ¡Alambrada!", Color(0.85, 0.9, 1.0), 12, -6.0)
		return


# ================================================================ lo que queda en el suelo

## Base: vive unos segundos y repite `beat` cada TICK sobre las tropas de un bando.
class Planted extends Node2D:
	var team := 0
	var life := 4.0
	var radius := 75.0
	var _t := 0.0
	var _next := 0.0

	func _ready() -> void:
		z_index = FxArt.GROUND_Z
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_to_group("battle_projectiles") # al perder, Battle los congela como a las balas

	func _physics_process(delta: float) -> void:
		_t += delta
		_next -= delta
		if _t > life:
			queue_free()
			return
		if _next <= 0.0:
			_next += TICK
			beat()
		queue_redraw()

	func beat() -> void:
		pass

	func inside(foes: bool) -> Array:
		return TroopRegistry.troops(get_tree()).filter(func(t: Node) -> bool:
			return is_instance_valid(t) and not t.is_dead and (t.team != team) == foes and not t.has_meta("summon") \
					and not t.has_meta("is_drag_preview") and t.global_position.distance_to(global_position) <= radius)

	## Entra rápido y se va despacio (0..1).
	func grow() -> float:
		return 1.0 - pow(1.0 - clampf(_t / 0.35, 0.0, 1.0), 3.0)

	func fade(seconds := 0.7) -> float:
		return clampf((life - _t) / seconds, 0.0, 1.0)


## Bote de humo: los aliados de dentro son más difíciles de acertar.
class SmokeScreen extends Planted:
	var dodge := 20.0
	var _puffs: Array = []

	func _ready() -> void:
		super()
		z_index = -1
		var rng := RandomNumberGenerator.new() # azar propio: no altera el del combate
		rng.randomize()
		for i in 13:
			var ring := 0.0 if i == 12 else (0.76 if i < 8 else 0.4)
			var dir := Vector2.from_angle(TAU * i / 8.0 if i < 8 else TAU * i / 4.0 + 0.4)
			_puffs.append([dir * ring * radius * Vector2(1.0, 0.72), radius * rng.randf_range(0.25, 0.36), rng.randf() * TAU,
					Color(["f3f1f7", "dfdbe8", "cfc9dc"][i % 3])])

	func beat() -> void:
		if _t < life - 0.2:
			for a in inside(false):
				a.add_buff("humo", "dodge", dodge, TICK + 0.1)

	func _draw() -> void:
		FxArt.stamp(self, "brillo", Vector2.ZERO, radius * 2.6 * grow(), Color(0.93, 0.92, 0.98, 0.55 * fade()))
		var list := []
		for p in _puffs:
			var sway := Vector2(sin(_t * 1.1 + p[2]) * 5.0, cos(_t * 0.9 + p[2]) * 3.0 - 5.0 * grow())
			list.append([p[0] * grow() + sway, p[1] * grow() * fade() * (1.0 + 0.07 * sin(_t * 2.0 + p[2])), p[3]])
		FxArt.puffs(self, list, 1.6, Color("6d6780"))
		FxArt.stamp(self, "bote_humo_suelo", Vector2(0, FEET - 8.0), 17.0, Color(1, 1, 1, fade()))


## Bengala: arde clavada en el suelo y deja Marcados a los enemigos de su luz.
class Flare extends Planted:
	var mark := 0.15

	func beat() -> void:
		for t in inside(true):
			t.marked_left = maxf(t.marked_left, TICK + 0.15)
			t.marked_bonus = maxf(t.marked_bonus, mark)
			if t.camo_left > 0.0 or t.unseen_left > 0.0:
				t.camo_left = 0.0
				t.unseen_left = 0.0
				t.cover_holds = false
				t.update_visuals()

	func _draw() -> void:
		var flick := 0.86 + 0.09 * sin(_t * 31.0) + 0.05 * sin(_t * 53.0)
		var on := grow() * fade()
		FxArt.stamp(self, "brillo", Vector2.ZERO, radius * 2.5 * on, Color(1.0, 0.28, 0.2, 0.5 * flick * on))
		var edge := radius * on
		for i in 12:
			var a := TAU * i / 12.0 + _t * 0.25
			draw_arc(Vector2.ZERO, edge, a, a + 0.3, 6, Color(1.0, 0.45, 0.35, 0.75 * on), 2.4, true)
		var foot := Vector2(-30, FEET + 4.0) # a un lado: el enemigo no la tapa
		var tip := foot + Vector2(0, -25)
		FxArt.stamp(self, "bengala_suelo", foot + Vector2(0, -11), 15.0, Color(1, 1, 1, fade(0.3)))
		FxArt.stamp(self, "brillo", tip, 46.0 * flick * on, Color(1.0, 0.8, 0.5, on))
		draw_set_transform(tip, _t * 5.0)
		FxArt.stamp(self, "chispa", Vector2.ZERO, 19.0 * flick * on, Color("ffe08a"))
		draw_set_transform(Vector2.ZERO)
		for i in 5: # chispas que saltan y caen
			var u := fposmod(_t * 1.7 + i * 0.37, 1.0)
			var dir := sin(i * 12.9) * 26.0
			draw_circle(tip + Vector2(dir * u, -24.0 * u + 38.0 * u * u), 2.2 * (1.0 - u) * on, Color(1.0, 0.75, 0.35, on), true, -1.0, true)


## Caja de munición: reparte cargas a los aliados que recargan cerca. Se va al vaciarse.
class AmmoCrate extends Node2D:
	const WORTH_IT := 0.6 ## Una recarga más corta que esto no gasta carga
	var team := 0
	var charges := 3
	var radius := 130.0
	var cut := 2.0
	var wait := 3.0
	var _t := 0.0
	var _gone := -1.0
	var _hop := 0.0

	func _ready() -> void:
		z_index = FxArt.GROUND_Z + 1
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_to_group("ammo_crates")

	func take(who: Node) -> void:
		charges -= 1
		_hop = 1.0
		who.show_text("📦 ¡Munición!", Color(1.0, 0.85, 0.4), 11, 4.0)
		if charges <= 0:
			_gone = 0.0

	func _process(delta: float) -> void:
		_t += delta
		_hop = maxf(0.0, _hop - delta * 3.0)
		if _gone >= 0.0:
			_gone += delta
			if _gone > 0.7:
				queue_free()
				return
		if _t < 1.6 or _hop > 0.0 or _gone >= 0.0:
			queue_redraw()

	func _draw() -> void:
		var out := 1.0 if _gone < 0.0 else 1.0 - smoothstep(0.35, 0.7, _gone)
		var drop := 1.0 - clampf(_t / 0.22, 0.0, 1.0)
		var ring := 1.0 - clampf(_t / 1.5, 0.0, 1.0)
		if ring > 0.0: # al dejarla, enseña hasta dónde llega
			draw_arc(Vector2.ZERO, radius * (1.0 - 0.15 * ring * ring), 0.0, TAU, 56, Color(1.0, 0.85, 0.4, 0.6 * ring), 2.5, true)
		draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 21.0, Color(FxArt.INK, 0.25 * out), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
		var at := Vector2(0, -9.0 - 22.0 * drop * drop - 5.0 * sin(PI * _hop))
		FxArt.stamp(self, "caja_suelo", at, 40.0, Color(1, 1, 1, out), 1.0 - 0.1 * sin(PI * _hop))
		for i in charges:
			FxArt.stamp(self, "carga", at + Vector2(-9.0 + i * 9.0, -13.0), 7.0, Color(1, 1, 1, out))


## Alambre de espino: franja que frena y pincha a los enemigos que la pisan.
class RazorWire extends Planted:
	const GRIP := 16.0 ## Distancia de los pies a la franja
	var half := 45.0
	var slow := 30.0
	var bite := 6.0 ## Daño por segundo
	var _shake := 0.0

	func beat() -> void:
		if _t < 0.2: # con 0,3 mordía al tercer golpe, y los rápidos ya habían cruzado
			return
		for t in TroopRegistry.troops(get_tree()):
			if not is_instance_valid(t) or t.is_dead or t.team == team or t.has_meta("summon"):
				continue
			var feet: Vector2 = to_local(t.global_position + Vector2(0, FEET))
			if feet.distance_to(Vector2(0, clampf(feet.y, -half, half))) > GRIP:
				continue
			t.add_buff("espino", "move_speed", -slow, TICK + 0.2)
			t.take_damage(bite * TICK)
			_shake = 1.0

	func _draw() -> void:
		_shake = maxf(0.0, _shake - 0.06)
		var open := grow()
		var tint := Color(1, 1, 1, fade())
		var wobble := sin(_t * 60.0) * 1.3 * _shake
		draw_set_transform(Vector2(2, 2), 0.0, Vector2(0.42, 1.0))
		draw_circle(Vector2.ZERO, half * open + 6.0, Color(FxArt.INK, 0.2 * fade()), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
		# De atrás adelante: caballete, dos vueltas de alambre, caballete, dos vueltas, caballete.
		for i in 7:
			var at := Vector2(0, lerpf(-half, half, i / 6.0) * open - 9.0)
			if i % 3 == 0:
				FxArt.stamp(self, "caballete", at, 33.0, tint)
			else:
				at.x = 3.0 * (1 if i % 2 else -1) + wobble * (1 if i % 2 else -1)
				FxArt.stamp(self, "espino", at, 43.0, tint)
