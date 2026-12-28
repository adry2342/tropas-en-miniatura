extends RefCounted
## Estado local de las pasivas y herramientas. Nunca se comparte entre combates.
var t: Node
var clock := 0.0
var rest := 0.0
var idle := 0.0
var regen := 0.0
var misses := 0
var walk := 0.0
var kinetic := 0.0
var kinetic_given := 0.0
var battery_ready := 0.0
var reactor := 0.0
var pulse_at := 5.0
var plates := 2
var reactive := 0.0
var bursts := 0
var drone_at := 0.0
var drone_uses := 0
var history := []
var watch_used := false
var smoke_used := false
var bleed := 0.0
var bleed_dps := 0.0
var swap_left := 0.0
var swap_shield := 0.0
var recent_hits := {}
var flag_left := 0.0
var slow_left := 0.0
var slow := 0.0
var battery_left := 0.0

func _init(unit: Node) -> void:
	t = unit

func has(id: String) -> bool:
	return t.effects.has(id)

func start() -> void:
	if has("bateria_emergencia"):
		t.add_shield(t.get_max_health() * 0.06)

func _near(radius: float) -> Array:
	var foes := []
	for u in t.effects.sk._enemies():
		if t._is_valid_target(u) and t.global_position.distance_to(u.global_position) <= radius:
			foes.append(u)
	foes.sort_custom(func(a,b): return t.global_position.distance_squared_to(a.global_position) < t.global_position.distance_squared_to(b.global_position))
	return foes

func step(dt: float) -> void:
	clock += dt
	rest += dt
	idle += dt
	flag_left = maxf(0, flag_left - dt)
	if slow_left > 0:
		slow_left = maxf(0, slow_left - dt)
		if slow_left <= 0:
			t.update_visuals() # se le quita el tono azulado
	battery_left = maxf(0, battery_left - dt)
	if swap_left > 0:
		swap_left -= dt
		if swap_left <= 0:
			t.shield = maxf(0, t.shield - swap_shield)
			swap_shield = 0
			t.update_health_bar()
	if bleed > 0:
		var cut := minf(bleed,dt)
		bleed -= cut
		if t.take_damage(cut * bleed_dps):
			return
	var hp: float = t.get_max_health()
	if has("respirar_hondo") and rest >= 4 and regen < hp * 0.12 and t.health < hp:
		regen += t.heal(minf(hp * dt * 0.02, hp * 0.12 - regen),false)
	if has("reactor_inestable") and clock >= pulse_at:
		pulse_at += 5
		if reactor > 0:
			_wave(minf(reactor, hp * 0.15), false)
			reactor = 0
	if has("dron_vigilancia") and drone_uses < 2 and clock >= drone_at:
		var foes := _near(t.get_attack_range())
		if not foes.is_empty():
			var u: Node = foes[0]
			u.marked_left = maxf(u.marked_left,2)
			u.marked_bonus = maxf(u.marked_bonus,0.10)
			u.camo_left = 0
			CombatFX.flash(t._fx_parent(),u.global_position,Color.CYAN,28,0.35)
			drone_at = clock + 7
			drone_uses += 1
		else:
			drone_at = clock + 0.15

func moved(distance: float) -> void:
	if has("ataque_oportunidad"):
		walk = minf(150, walk + distance)
	if has("escudo_cinetico") and kinetic_given < 0.149:
		kinetic += distance
		if kinetic >= 180:
			kinetic -= 180
			var hp: float = t.get_max_health()
			kinetic_given += t.add_shield(hp * minf(0.05,0.15-kinetic_given)) / hp
			CombatFX.flash(t._fx_parent(),t.global_position,Color.SKY_BLUE,23,0.25)

func before(b: Dictionary) -> void:
	var enemy: Node = t.target
	if not is_instance_valid(enemy):
		return
	if has("correccion_tiro"):
		b.accuracy += misses * 0.06
	if has("a_quemarropa") and t.global_position.distance_to(enemy.global_position) <= 80:
		b.damage_pct += 0.18
	if has("tirador_paciente"):
		b.damage_pct += 0.08 * minf(3,floorf(idle))
	if has("rabia_contenida"):
		b.damage_pct += 0.03 * clampi(floori(10.001 - 10*t.health/t.get_max_health()),0,7)
	if has("punto_debil") and t.get_active_weapon().projectile != WeaponData.Projectile.BALA and enemy.shield <= 0:
		b.damage_pct += 0.08
	if has("fuego_cruzado") and enemy.effects:
		var other = enemy.effects.tactics
		for source in other.recent_hits:
			if source != t.get_instance_id() and other.clock - other.recent_hits[source] <= 1.5:
				b.damage_pct += 0.12
				break
	if walk >= 150:
		walk = 0
		b.damage_pct += 0.25
		t.show_text("¡Oportunidad!", Color.GOLD,12)
	for cloud in t.get_tree().get_nodes_in_group("humo_tactico"):
		var nearest := Geometry2D.get_closest_point_to_segment(cloud.global_position,t.global_position,enemy.global_position)
		if nearest.distance_to(cloud.global_position) <= 75:
			b.accuracy -= 0.15
			break
	idle = 0

func landed(source, info: Dictionary) -> void:
	if not is_instance_valid(source) or source.team == t.team:
		return
	recent_hits[source.get_instance_id()] = clock
	if info.get("weapon_id","") == "cuchillo" and source.get("effects") and source.effects.has("filo_dentado"):
		bleed = 2.0
		bleed_dps = float(info.damage) * 0.10
		t.show_text("Sangrado",Color.SALMON,11)

func absorbed(amount: float) -> float:
	var used := minf(swap_shield,amount)
	swap_shield -= used
	if t.shield <= 0 and has("bateria_emergencia") and clock >= battery_ready:
		battery_ready = clock + 6
		for foe in _near(150).slice(0,2):
			if foe.effects:
				foe.effects.tactics.battery_left = 2.0
		CombatFX.flash(t._fx_parent(),t.global_position,Color.CYAN,85,0.4)
	return amount - used

func damaged(amount: float) -> void:
	rest = 0
	# Las respuestas al mismo golpe usan la vida anterior a cualquier autocura.
	var after_hit: float = t.health
	var hp: float = t.get_max_health()
	if has("reactor_inestable"):
		reactor += amount * 0.20
	if has("armadura_reactiva") and bursts < 2:
		reactive += amount
		if reactive >= hp * 0.25:
			reactive -= hp * 0.25
			bursts += 1
			_wave(6.0,true)
	if has("reloj_averiado") and not watch_used:
		history.append(Vector2(clock,amount))
		while not history.is_empty() and clock - history[0].x > 3:
			history.pop_front()
		if after_hit < hp * 0.3:
			watch_used = true
			var loss := 0.0
			for point in history:
				loss += point.y
			t.heal(loss * 0.4)
			t.show_text("¡Rebobinar!",Color.GOLD,12)
	if has("granada_humo") and not smoke_used and after_hit < hp * 0.5:
		smoke_used = true
		var cloud := Node2D.new()
		t.get_parent().add_child(cloud)
		cloud.global_position = t.global_position
		cloud.add_to_group("humo_tactico")
		cloud.z_index = 5
		cloud.draw.connect(_draw_smoke.bind(cloud))
		var tw := cloud.create_tween()
		tw.tween_property(cloud,"scale",Vector2.ONE,0.18).from(Vector2.ONE * 0.25)
		tw.tween_interval(2.0)
		tw.tween_property(cloud,"modulate:a",0.0,0.32)
		tw.tween_callback(cloud.queue_free)

static func _draw_smoke(cloud: Node2D) -> void:
	for i in 8:
		var pos := Vector2.RIGHT.rotated(i * PI/4) * 39
		cloud.draw_circle(pos,35,Color("3c506348"))
		cloud.draw_circle(pos-Vector2(2,5),31,Color("d2e6ef65"))
	cloud.draw_arc(Vector2.ZERO,75,0,TAU,48,Color("ebfafca0"),2,true)

func armor_fx(id: String) -> void:
	var fx := preload("res://Scripts/Battle/order_fx.gd").new()
	fx.order = id
	t.get_parent().add_child(fx)
	fx.global_position = t.global_position
	fx.z_index = 32


func _wave(damage: float, push: bool) -> void:
	if push:
		armor_fx("armadura_reactiva")
	CombatFX.flash(t._fx_parent(),t.global_position,Color.ORANGE if push else Color.CYAN,86,0.35)
	for foe in _near(125).slice(0,2):
		if not foe.is_dead:
			foe.last_attacker = t
			if foe._impact_damage(damage,{"attacker":t,"impulse":0.65 if push else 0.0}):
				t.kills += 1
				t.effects.on_kill(foe)
