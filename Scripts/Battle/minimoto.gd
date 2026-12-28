extends "res://Scripts/Battle/minimoto_art.gd"
## La moto viaja con la tropa. No ocupa otra plaza ni genera otra baja.
const CRUISE := 420.0
const STOP_DISTANCE := 82.0
var clock := -2.0
var capacity := 0.0
var chassis := 0.0
var repaired := false

func prepare(unit: Node) -> void:
	unit.add_child(self)
	scale = Vector2.ONE * unit._figure_height() / 83.0
	position.y = 39.0 * scale.y
	unit.rig.hide()
	setup(unit)
	pose(clock,0,0)

func launch() -> void:
	clock = 0.5
	capacity = get_parent().get_max_health()*0.25
	chassis = capacity

func absorb(amount:float) -> float:
	if clock >= 2.7 or amount <= 0:
		return amount
	var soak := minf(chassis,amount*0.5)
	chassis -= soak
	if chassis <= 0:
		get_parent().show_text("¡Sin moto!",Color.ORANGE)
		finish()
	elif not repaired and chassis < capacity*0.5:
		repaired = true
		chassis += capacity*0.12
		get_parent().show_text("Reparación",Color.AQUAMARINE)
	return amount-soak

func advance(dt:float) -> void:
	var unit = get_parent()
	if unit.celebrating or unit._blast_time>0 or unit.feign_left>0 or unit.downed_left>0:
		finish()
		return
	unit.rig.hide()
	clock += dt * (3.0 if clock >= 1.95 else 1.0)
	var before:Vector2 = unit.global_position
	if clock < 1.95:
		var gap:float = unit.field_rect(get_tree()).end.x-before.x
		for foe in unit.effects.sk._enemies():
			if unit._is_valid_target(foe):
				var offset:Vector2 = foe.global_position-before
				if offset.x >= 0:
					var reach := maxf(STOP_DISTANCE, unit.get_attack_range() * 0.95)
					gap = minf(gap, offset.x - reach)
		if unit.stun_left>0 or unit.root_left>0:
			finish()
			return
		if gap<=0:
			clock = 2.7 if clock<=0.52 else 1.95
		elif gap<CRUISE*0.19:
			clock = maxf(clock,1.95-sqrt(0.76*gap/CRUISE))
		var pace := CRUISE*clampf((clock-0.50)/0.31,0,1)*clampf((1.95-clock)/0.38,0,1)
		unit._move(Vector2.RIGHT*minf(pace,maxf(0,gap)/dt),dt)
		if pace>50 and before.distance_to(unit.global_position)<pace*dt*0.15:
			clock = 1.95
	else:
		unit.velocity = Vector2.ZERO
		unit.is_moving = false
	pose(clock,dt,before.distance_to(unit.global_position)/scale.x)
	if clock>=4.03:
		finish()

func finish(combat := true) -> void:
	var unit = get_parent()
	unit.minimoto = null
	if combat:
		unit.effects.sp.dismount_workshop()
	unit.rig.show()
	unit.velocity = Vector2.ZERO
	unit.is_moving = false
	hide()
	queue_free()
