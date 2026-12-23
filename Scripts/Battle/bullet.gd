extends Node2D
## Proyectil de combate. El acierto ya se tiró al disparar (troop.gd):
## - acierto: va hacia el objetivo y le hace daño al llegar (con `pierce` sigue y atraviesa más enemigos);
## - fallo: sale desviado. Si una BALA desviada se cruza con alguien en su trayectoria le da igualmente
##   (cuenta como acierto); si es un compañero del tirador, es fuego amigo. Solo las balas: ni las
##   explosiones ni el cuerpo a cuerpo dañan a los aliados.
##   Los explosivos fallados estallan donde caen (solo dañan a enemigos).
## El aspecto depende del tipo (BALA según familia, GRANADA en arco, COHETE).

const Art := preload("res://Scripts/Troops/figurine_art.gd")
const PIERCE_RADIUS := 16.0
const MISS_EXTRA_TRAVEL := 140.0
const GRENADE_MIN_TIME := 0.35
const EXPLOSION_EDGE := 0.35     # fracción del daño que llega al borde del radio de una explosión
const STRAY_RADIUS := 13.0        # medio cuerpo: una bala desviada a menos de esto impacta
const STRAY_SAFE_TRAVEL := 18.0   # no se comprueba nada justo al salir del cañón

var kind: int = WeaponData.Projectile.BALA
var family: int = WeaponData.Family.PISTOLA
var speed: float = 650.0
var shooter_team: int = 0
var info: Dictionary = {}          # {damage, lethal, poison_pct, poison_duration, suppress, attacker, ...}
var target: Node2D = null          # objetivo (solo si acierta)
var target_pos: Vector2 = Vector2.ZERO
var is_miss: bool = false
var aoe_radius: float = 0.0
var pierce: int = 0
var visual_spread: float = 0.0
var cosmetic: bool = false         # solo visual (no hace daño)
var shooter: Node2D = null         # quien disparó (nunca se da a sí mismo)

var _dir: Vector2 = Vector2.RIGHT
var _start: Vector2
var _travel: float = 0.0
var _max_travel: float = 0.0
var _hit_done: bool = false
var _already_hit: Array = []
var _life: float = 0.0
var _flight_time: float = 0.5
var _arc_height: float = 40.0
var _ground: Vector2
var _height: float = 0.0
var _finished: bool = false
var _stable_streak := false
var _exhaust: Exhaust


func _ready() -> void:
	add_to_group("battle_projectiles")
	reset_physics_interpolation()
	_start = global_position
	_ground = global_position
	_dir = (target_pos - _start).normalized().rotated(visual_spread)
	if _dir == Vector2.ZERO:
		_dir = Vector2.RIGHT
	rotation = _dir.angle()
	var dist := _start.distance_to(target_pos)
	_max_travel = dist + MISS_EXTRA_TRAVEL
	if kind == WeaponData.Projectile.GRANADA:
		_flight_time = maxf(GRENADE_MIN_TIME, dist / maxf(speed, 50.0))
		_arc_height = clampf(dist * 0.35, 25.0, 90.0)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		rotation = 0.0
	z_index = 6


func _physics_process(delta: float) -> void:
	if _finished:
		return
	_life += delta
	match kind:
		WeaponData.Projectile.GRANADA:
			_process_grenade(delta)
		WeaponData.Projectile.COHETE:
			_process_rocket(delta)
		_:
			_process_bullet(delta)
			if not is_miss:
				# Al acabar de desplegarse, basta el transformado del proyectil.
				if _stable_streak:
					return
				_stable_streak = _start.distance_squared_to(global_position) >= 64.0 * 64.0
	queue_redraw()


func _target_alive() -> bool:
	return target != null and is_instance_valid(target) and not target.is_queued_for_deletion() and not target.is_dead


func _process_grenade(_delta: float) -> void:
	if not is_miss and _target_alive():
		target_pos = target.global_position # la granada "persigue" un poco el punto del objetivo
	var f := clampf(_life / _flight_time, 0.0, 1.0)
	_ground = _start.lerp(target_pos, f)
	_height = _arc_height * 4.0 * f * (1.0 - f)
	global_position = _ground + Vector2(0, -_height)
	rotation = _life * 10.0
	if f >= 1.0:
		_explode(target_pos)


# Estela espaciada por distancia. Se disipa incluso después del impacto.
class Exhaust extends Node2D:
	const LIFE := .23
	var clock := 0.0
	var points: Array[Vector3] = []

	func emit_at(world: Vector2) -> void:
		var at := to_local(world)
		points.append(Vector3(at.x,at.y,clock))

	func _process(delta: float) -> void:
		clock += delta
		while not points.is_empty() and clock - points[0].z >= LIFE:
			points.pop_front()
		if points.is_empty():
			queue_free()
		else:
			queue_redraw()

	func _draw() -> void:
		for pt in points:
			var u := (clock - pt.z) / LIFE
			draw_circle(Vector2(pt.x,pt.y - 6*u*u),3 + 5*u,Color(1,.96,.84,.55*(1-u)),true,-1,true)


var _trail_gap := 0.0

func _process_rocket(delta: float) -> void:
	if not is_miss and _target_alive():
		target_pos = target.global_position
	var to := target_pos - global_position
	var step := speed * delta
	if to.length() <= step + 6.0:
		global_position = target_pos
		_explode(target_pos)
		return
	_dir = to.normalized()
	rotation = _dir.angle()
	global_position += _dir * step
	_trail_gap += step
	while _trail_gap >= 7.0:
		_trail_gap -= 7.0
		if not is_instance_valid(_exhaust) or _exhaust.is_queued_for_deletion():
			_exhaust = Exhaust.new()
			get_parent().add_child(_exhaust)
			_exhaust.z_index = 3
		_exhaust.emit_at(global_position - _dir * (12.0 + _trail_gap))


func _process_bullet(delta: float) -> void:
	var step := speed * delta
	# Fase 1: acierto en vuelo hacia el objetivo
	if not is_miss and not _hit_done:
		if _target_alive():
			var point: Vector2 = target.global_position
			if info.has("zone") and target.get("rig") != null:
				point = target.rig.shot_point(info.zone)
			var to := point - global_position
			if to.length() <= step + 8.0:
				global_position = point
				_hit_done = true
				_already_hit.append(target)
				if not cosmetic:
					_spark_at(global_position)
					_play_hit_sfx(global_position)
					CombatFX.apply_hit(target, info)
				if pierce <= 0:
					_finish()
					return
				return
			_dir = to.normalized().rotated(visual_spread * 0.3)
			rotation = _dir.angle()
		else:
			is_miss = true # el objetivo murió por el camino: sigue recto sin dañar
	global_position += _dir * step
	_travel += step
	# Bala desviada: le da a lo primero que se cruce (enemigo = acierto; aliado = fuego amigo)
	if is_miss and not _hit_done and not cosmetic and kind == WeaponData.Projectile.BALA \
			and _travel >= STRAY_SAFE_TRAVEL and _try_stray_hit():
		return
	# Fase 2: tras el primer impacto, atraviesa enemigos (pierce)
	if _hit_done and pierce > 0 and not cosmetic:
		for e in CombatFX.enemies_in_radius(get_tree(), global_position, PIERCE_RADIUS - 12.0, shooter_team):
			if e in _already_hit:
				continue
			_already_hit.append(e)
			var extra := info.duplicate()
			extra["lethal"] = false
			extra["pierced"] = true
			_spark_at(e.global_position)
			_play_hit_sfx(e.global_position)
			CombatFX.apply_hit(e, extra)
			pierce -= 1
			if pierce <= 0:
				_finish()
				return
	var limit := _max_travel if not _hit_done else _max_travel + 300.0
	if _start.distance_to(global_position) >= limit or _life > 3.0:
		_finish()


## Busca una tropa viva en la trayectoria de la bala desviada y la golpea. Devuelve true si impactó.
func _try_stray_hit() -> bool:
	var victim = null
	var best := STRAY_RADIUS + 1.0
	for t in TroopRegistry.troops(get_tree()):
		if not is_instance_valid(t) or t == shooter or t.is_queued_for_deletion() or not ("team" in t):
			continue
		if t.has_meta("is_drag_preview") or t.is_dead:
			continue
		var d: float = t.global_position.distance_to(global_position)
		if d <= STRAY_RADIUS and d < best:
			best = d
			victim = t
	if victim == null:
		return false
	_hit_done = true
	var stray := info.duplicate()
	stray["lethal"] = false
	stray["stray"] = true
	if victim.team == shooter_team:
		# Fuego amigo: sin efectos del atacante (robo de vida, rachas…) para no premiarlo
		stray["friendly_fire"] = true
		stray["attacker"] = null
		if victim.has_method("show_text"):
			victim.show_text("¡Fuego amigo!", Color(1.0, 0.55, 0.3), 12, -10.0)
		var att = info.get("attacker")
		if att != null and is_instance_valid(att) and "friendly_hits" in att:
			att.friendly_hits += 1
	else:
		# Se desvió pero le dio a un enemigo: cuenta como acierto
		var att2 = info.get("attacker")
		if att2 != null and is_instance_valid(att2) and att2.has_method("register_stray_hit"):
			att2.register_stray_hit()
	_spark_at(global_position)
	_play_hit_sfx(global_position)
	CombatFX.apply_hit(victim, stray)
	_finish()
	return true


func _explode(pos: Vector2) -> void:
	if _finished:
		return
	_finished = true
	if info.has("on_land"): # no explota: deja algo en el suelo (bengala)
		info.on_land.call(pos)
		queue_free()
		return
	var radius := maxf(aoe_radius, 20.0)
	if not _is_silent():
		Audio.sfx_at(&"explosion", pos, -3.0 if shooter_team == 1 else 0.0)
	SkillFX.blast(get_parent(), pos, radius, String(info.get("blast", "fire")))
	# El impacto letal solo afecta al objetivo principal de la explosión, no a todo el radio.
	# v4: la onda pierde fuerza hacia el borde (EXPLOSION_EDGE en el límite del radio), así un
	# cohete no borra a todo un grupo de golpe.
	for e in CombatFX.enemies_in_radius(get_tree(), pos, radius, shooter_team):
		var primary: bool = is_instance_valid(target) and e == target
		var hit := info.duplicate()
		if not primary:
			hit["lethal"] = false
			var f := clampf(e.global_position.distance_to(pos) / radius, 0.0, 1.0)
			hit["damage"] = float(info.get("damage", 0.0)) * lerpf(1.0, EXPLOSION_EDGE, f)
		var radial: Vector2 = e.global_position - pos
		var proximity := 1.0 - clampf(radial.length() / radius, 0.0, 1.0)
		var rocket := kind == WeaponData.Projectile.COHETE
		if rocket or String(info.get("blast", "fire")) == "fire":
			hit["impulse"] = (0.18 + 0.82 * proximity) * (1.0 if rocket else 0.79)
			hit["push_dir"] = radial.normalized() if radial.length() > 5.0 else _dir
		CombatFX.apply_hit(e, hit)
	queue_free()


func _is_silent() -> bool:
	return has_meta("silent") or (get_parent() != null and get_parent().has_meta("silent"))


func _play_hit_sfx(pos: Vector2) -> void:
	if _is_silent():
		return
	var wid: String = String(info.get("weapon_id", ""))
	var db: float = -3.5 if shooter_team == 1 else 0.0
	if wid == "escopeta":
		if randf() > 0.35:
			return
		db -= 3.0
	elif wid in ["subfusil", "ametralladora"]:
		if randf() > 0.45:
			return
		db -= 3.0
	Audio.sfx_at(&"bullet_hit", pos, db)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	queue_free()


class HitSpark extends Node2D:
	var age := 0.0

	func _process(delta: float) -> void:
		age += delta / 0.16
		if age >= 1.0:
			queue_free()
		else:
			queue_redraw()

	func _draw() -> void:
		var fade := 1.0 - age
		draw_circle(Vector2.ZERO, 9.0 * fade, Color(1, 0.83, 0.32, fade * 0.7))
		draw_circle(Vector2.ZERO, 4.5 * fade, Color(1, 1, 0.93, fade))
		for i in 5:
			var axis := Vector2.LEFT.rotated((i - 2) * 0.71)
			var tip := axis * (6.0 + (1.0 - fade * fade) * (15.0 + (i % 2) * 9.0))
			tip.y += age * age * 8.0
			draw_line(tip - axis * 10.0 * fade, tip, Color(1, 0.72, 0.22, fade), 2.2 * fade, true)


func _spark_at(point: Vector2) -> void:
	var spark := HitSpark.new()
	get_parent().add_child(spark)
	spark.global_position = point - _dir * 8.0
	spark.global_rotation = _dir.angle()
	spark.z_index = 8


func _draw() -> void:
	var fade := 1.0
	if is_miss and kind == WeaponData.Projectile.BALA:
		fade = clampf(1.0 - _travel / maxf(_max_travel, 1.0), 0.15, 1.0)
	match kind:
		WeaponData.Projectile.GRANADA:
			# sombra en el suelo + granada verde oliva
			draw_set_transform(Vector2(0, _height).rotated(-rotation), -rotation, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.3))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if info.get("weapon_id","") == "lanzagranadas":
				draw_rect(Rect2(-8,-5,16,10),Color("39214c"))
				draw_rect(Rect2(-7,-4,14,8),Color("b376ff"))
				draw_rect(Rect2(1,-4,4,8),Color("ffe16d"))
				return
			if info.get("look", "") == "flare":
				draw_set_transform(Vector2.ZERO, _life * 14.0)
				FxArt.stamp(self, "bengala_suelo", Vector2.ZERO, 10.0)
				FxArt.stamp(self, "brillo", Vector2(0, -9), 34.0, Color(1.0, 0.45, 0.3))
				FxArt.stamp(self, "chispa", Vector2(0, -9), 12.0, Color("ffe08a"))
				return
			draw_texture_rect(Art.grenade(), Rect2(-7.2,-7.8,14.4,15.6), false)
		WeaponData.Projectile.COHETE:
			var flick := 0.7 + 0.3 * sin(_life * 60.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -4), Vector2(-20 * flick, 0), Vector2(-10, 4)]), Color(1.0, 0.6, 0.1, 0.9))
			draw_line(Vector2(-10,0), Vector2(-17*flick,0), Color("fff7a4"), 3,true)
			var shell := PackedVector2Array([Vector2(-10,-4),Vector2(5,-4),Vector2(13,0),Vector2(5,4),Vector2(-10,4),Vector2(-10,-4)])
			draw_colored_polygon(shell,Color("dcdac3"))
			draw_colored_polygon(PackedVector2Array([Vector2(4,-4),Vector2(13,0),Vector2(4,4)]),Color("ff693c"))
			draw_polyline(shell,Color("332238"),1.8,true)
			draw_line(Vector2(-6,-3),Vector2(-6,3),Color("524961"),3,true)
		_:
			var wid := String(info.get("weapon_id", ""))
			if wid == "escopeta":
				# Abrir solo el dibujo. Los cálculos de daño y colisión siguen intactos.
				var fan := float(info.get("fan",0.0))
				var spread := minf(16.0,_travel*0.25)
				var head := Vector2(-absf(fan)*spread*0.35,fan*spread)
				var tail_pt := head - Vector2(14,fan*5)
				var shade := Color("ff4a32",fade)
				if info.get("golden",false):
					shade = Color("ffc936",fade)
				draw_line(tail_pt,head,Color(shade,fade*0.62),4.0,true)
				draw_circle(head,3.8,Color("4a1623",fade),true,-1,true)
				draw_circle(head,2.8,shade,true,-1,true)
				draw_circle(head+Vector2(0.7,-0.6),1.35,Color("ffefac",fade),true,-1,true)
				return
			var tint := Color("ffac34")
			var length_px := 29.0
			match wid:
				"pistola":
					tint = Color("ffdf35")
					length_px = 16.0
				"subfusil":
					tint = Color("41ffbe")
					length_px = 19.0
				"fusil_asalto":
					tint = Color("ff9140")
					length_px = 34.0
				"ametralladora":
					tint = Color("f792ff")
					length_px = 27.0
			if info.get("tracer", false):
				tint = Color(1, 0.21, 0.1)
			elif info.get("golden", false):
				tint = Color(1, 0.82, 0.12)
			elif family == WeaponData.Family.PRECISION:
				tint = Color(0.43, 0.87, 1.0)
			var span := 44.0 if family == WeaponData.Family.PRECISION else length_px
			if family == WeaponData.Family.ESCOPETA:
				span = 9.0
			var tail := minf(span, _start.distance_to(global_position))
			if tail > 1.0:
				draw_colored_polygon(PackedVector2Array([Vector2(-tail, 0), Vector2(1, -3.1), Vector2(1, 3.1)]), Color(tint, fade * 0.52))
			draw_circle(Vector2.ZERO, 5.0, Color(tint, 0.24 * fade))
			draw_circle(Vector2(2, 0), 2.1, Color(1, 1, 0.95, fade))
			if info.get("golden", false):
				# Gatillo del destino / Ruleta rusa: bala dorada con estela
				draw_line(Vector2(-30, 0), Vector2(4, 0), Color(1.0, 0.8, 0.2, 0.35 * fade), 6.0)
				draw_line(Vector2(-22, 0), Vector2(4, 0), Color(1.0, 0.92, 0.45, fade), 3.0)
				return
			if info.get("tracer", false):
				draw_line(Vector2(-26, 0), Vector2(3, 0), Color(1.0, 0.3, 0.2, 0.4 * fade), 5.0)
				draw_line(Vector2(-20, 0), Vector2(3, 0), Color(1.0, 0.55, 0.4, fade), 2.5)
				return
			if info.get("ricochet", false):
				draw_line(Vector2(-12, 0), Vector2(2, 0), Color(1.0, 1.0, 0.75, fade), 2.0)
				return
			match wid:
				"pistola":
					draw_circle(Vector2.ZERO,4.2,Color("68371a",fade),true,-1,true)
					draw_circle(Vector2.ZERO,3.2,Color(tint,fade),true,-1,true)
					draw_circle(Vector2(1,-1),1.4,Color(Color.WHITE,fade))
					return
				"subfusil":
					for x in [-15,-6]:
						draw_line(Vector2(x,0),Vector2(x+6,0),Color(tint,fade),3.0,true)
					return
				"fusil_asalto":
					draw_line(Vector2(-24,0),Vector2(1,0),Color(tint,fade),3.3,true)
					draw_line(Vector2(-10,0),Vector2(4,0),Color("fff3ac",fade),1.7,true)
					return
				"ametralladora":
					draw_line(Vector2(-14,0),Vector2(1,0),Color(tint,fade),5.4,true)
					draw_line(Vector2(-8,0),Vector2(3,0),Color(Color.WHITE,fade),2.0,true)
					return
			match family:
				WeaponData.Family.PRECISION:
					draw_line(Vector2(-22, 0), Vector2(4, 0), Color(0.7, 0.95, 1.0, 0.35 * fade), 4.0)
					draw_line(Vector2(-18, 0), Vector2(4, 0), Color(1, 1, 1, fade), 2.0)
				WeaponData.Family.ESCOPETA:
					draw_circle(Vector2.ZERO, 3.0, Color(1.0, 0.85, 0.4, fade))
				WeaponData.Family.PESADA, WeaponData.Family.AUTOMATICA:
					draw_line(Vector2(-14, 0), Vector2(3, 0), Color(1.0, 0.65, 0.2, fade), 3.0)
				_:
					draw_line(Vector2(-10, 0), Vector2(2, 0), Color(1.0, 0.95, 0.45, fade), 3.0)
