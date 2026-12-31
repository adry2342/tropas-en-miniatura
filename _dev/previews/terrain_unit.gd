extends "res://Scripts/Troops/troop.gd"
## Solo para las escenas del ensayo. Los venenos del juego conservan su propio reloj.
func _pace(moving: bool) -> float:
	var fx = statuses.get("terrain")
	return super(moving) * ((fx.speed if moving else fx.cadence) if fx else 1.0)


func _move(vel: Vector2, delta: float) -> void:
	var fx = statuses.get("terrain")
	if fx and feign_left <= 0.0 and _blast_time <= 0.0 and not _lying:
		vel = fx.motion(global_position, vel)
		if minimoto:
			vel *= fx.speed
	super(vel, delta)


func heal(amount: float, show_popup: bool = true) -> float:
	var fx = statuses.get("terrain")
	if fx and fx.biome == "laboratorio" and not statuses.has("poison"):
		amount *= 1.0 - TroopStats.POISON_HEAL_CUT
	return super(amount, show_popup)


func terrain_damage(amount: float) -> void:
	# La muerte y sus reacciones son síncronas. Un impacto no letal respeta el historial.
	var previous = last_attacker
	last_attacker = null
	if not take_damage(amount) and is_instance_valid(previous):
		last_attacker = previous
