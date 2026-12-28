extends "res://Scripts/Battle/minimoto_art.gd"
## La moto viaja con la tropa: ni ocupa otra plaza ni cuenta como otra baja.
## Entra a toda velocidad, carga por su carril, clava el freno, el piloto salta y la moto se pliega en su torreta.
const CRUISE := 640.0
const STOP_DISTANCE := 82.0
const ENTRY_SPEED := 900.0
const HOLD := 1.45      # el reloj espera aquí mientras quede recorrido: después viene la frenada
const BRAKE := 1.95     # moto parada; empieza el salto
const LEAP := 0.36
var clock := 0.9
var capacity := 0.0
var chassis := 0.0
var repaired := false
var leaving := false


func prepare(unit: Node) -> void:
	unit.add_child(self)
	scale = Vector2.ONE * unit._figure_height() / 83.0
	position.y = 39.0 * scale.y
	unit.rig.hide()
	unit.queue_redraw()
	setup(unit)
	pose(clock, 0, 0)


## Llega desde fuera de la pantalla hasta su casilla, justo antes de combatir.
func drive_in() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var run: float = maxf(160.0, get_parent().global_position.x + 60.0)
	var left := run
	while left > 0.0:
		position.x = -left
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var dt := minf(0.05, get_process_delta_time())
		left -= ENTRY_SPEED * dt
		wheelie = smoothstep(0.35, 0.8, 1.0 - left / run)
		pose(clock, dt, ENTRY_SPEED * dt / scale.x)
	position.x = 0.0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	reset_physics_interpolation()


func launch() -> void:
	capacity = get_parent().get_max_health() * 0.25
	chassis = capacity


func absorb(amount: float) -> float:
	if amount <= 0:
		return amount
	var soak := minf(chassis, amount * 0.5)
	chassis -= soak
	if chassis <= 0:
		get_parent().show_text("¡Sin moto!", Color.ORANGE)
		finish()
	elif not repaired and chassis < capacity * 0.5:
		repaired = true
		chassis += capacity * 0.12
		get_parent().show_text("Reparación", Color.AQUAMARINE)
	return amount - soak


func advance(dt: float) -> void:
	var unit = get_parent()
	if unit.celebrating or unit._blast_time > 0 or unit.feign_left > 0 or unit.downed_left > 0 or unit.stun_left > 0 or unit.root_left > 0:
		finish()
		return
	unit.rig.hide()
	wheelie = move_toward(wheelie, 0.0, dt * 2.6)
	var before: Vector2 = unit.global_position
	if clock < BRAKE:
		var gap := _road_left(unit)
		if gap <= 0:
			clock = BRAKE
		elif gap < CRUISE * 0.19:
			clock = maxf(clock + dt, BRAKE - sqrt(0.76 * gap / CRUISE))
		else:
			clock = minf(HOLD, clock + dt)
		var pace := CRUISE * clampf((BRAKE - clock) / 0.38, 0, 1)
		unit._move(Vector2.RIGHT * minf(pace, maxf(0, gap) / dt), dt)
		if pace > 50 and before.distance_to(unit.global_position) < pace * dt * 0.15:
			clock = BRAKE # alguien le cierra el paso
	else:
		clock += dt
		unit.velocity = Vector2.ZERO
		unit.is_moving = false
	pose(clock, dt, before.distance_to(unit.global_position) / scale.x)
	if clock >= BRAKE + LEAP:
		finish()


## Metros hasta tener a tiro al primer enemigo de delante (o hasta el borde del campo).
func _road_left(unit: Node) -> float:
	var at: Vector2 = unit.global_position
	var gap: float = unit.field_rect(get_tree()).end.x - at.x
	for foe in unit.effects.sk._enemies():
		if unit._is_valid_target(foe) and foe.global_position.x >= at.x:
			gap = minf(gap, foe.global_position.x - at.x - maxf(STOP_DISTANCE, unit.get_attack_range() * 0.95))
	return gap


## Deja al piloto en pie. En combate monta la torreta y la moto se pliega en ella; si no, se desvanece.
func finish(combat := true) -> void:
	if leaving:
		return
	leaving = true
	var unit = get_parent()
	unit.minimoto = null
	if combat:
		unit.effects.sp.dismount_workshop()
	unit.rig.show()
	unit.queue_redraw()
	unit.velocity = Vector2.ZERO
	unit.is_moving = false
	rider.hide()
	var parent: Node = unit._fx_parent()
	if not is_inside_tree() or parent == null:
		queue_free()
		return
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	reparent.call_deferred(parent)
	_fold.call_deferred(unit.effects.sp.turret if combat else null)


func _fold(turret) -> void:
	calm()
	var tw := create_tween().set_parallel()
	if is_instance_valid(turret):
		var goal: Vector2 = turret.global_position + Vector2(0, 30)
		tw.tween_property(self, "global_position", goal, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", scale * Vector2(0.35, 0.55), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "modulate:a", 0.0, 0.08).set_delay(0.17)
	else:
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(queue_free)
