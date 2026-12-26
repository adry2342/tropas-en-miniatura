extends "res://_dev/checks/shoulders.gd"
## F6. Brazo que sujeta el arma: separación del cuerpo, codo y saltos entre poses, en los dos bandos.
## -- --salida=despues guarda además las hojas en _dev/shots/hombros/despues.
const STEP := 1.0 / 60.0
const PEOPLE := [4800, 6975, 6729, 5769]
var failed := false


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _run() -> void:
	for enemy in [false, true]:
		_poses(enemy)
		for id in ["", "cuchillo", "pistola", "punos"]:
			_smooth(enemy, id)
	var draw := false
	for arg in OS.get_cmdline_user_args():
		draw = draw or arg.begins_with("--salida=")
	if draw and DisplayServer.get_name() != "headless":
		await _sheets()
	print("FRONT_ARM failed=", failed)
	get_tree().quit(1 if failed else 0)


func _arm(i: int, columns: int, who: int, enemy: bool, id: String, height: float) -> TroopRig:
	var r := _figure(i, columns, who, enemy, id if id != "punos" else "", height)
	if id == "punos":
		var fists := WeaponData.new()
		fists.id = id
		r.set_weapon(fists)
	r._outfit.dress([r._body, r._sleeve_f, r._sleeve_b, r._leg_front, r._leg_back], who, enemy, "", i % columns % 2 == 1)
	r.animate(0, false, 0, false)
	return r


## El codo, por fuera de la línea del hombro. Con arma, además, la mano bien adelantada.
func _poses(enemy: bool) -> void:
	_sheet(1, 1)
	for id in ["", "cuchillo", "pistola", "punos"]:
		var r := _arm(0, 1, 6975, enemy, id, 90)
		var elbow := r._limb_f.elbow - TroopRig.SH_FRONT
		var hand := r._limb_f.hand - TroopRig.SH_FRONT
		_expect(elbow.x > 50, "Codo pegado al cuerpo con '%s': %s" % [id, elbow])
		if id.is_empty():
			_expect(hand.x > 25 and hand.y > 200, "La mano vacía no cuelga junto al muslo: %s" % hand)
		else:
			_expect(hand.x > 150, "Guardia recogida con '%s': %s" % [id, hand])
		r.free()


## Andar, parar, golpear, lanzar, cambiar de arma, celebrar y morir sin que el codo cambie de lado de golpe.
func _smooth(enemy: bool, id: String) -> void:
	_sheet(1, 1)
	var r := _arm(0, 1, 6975, enemy, id, 90)
	var worst := {}
	for f in 420:
		var before := r._limb_f.elbow
		var fist := r._limb_f.hand
		if f == 80:
			r.fire()
		if f == 110:
			r.throw_grenade(func(_at): pass)
		if f == 180:
			r.swap_weapon(GameContent.find_weapon("pistola" if id == "cuchillo" else "cuchillo"))
		if f == 230:
			r.set_weapon(GameContent.find_weapon(id) if id in ["cuchillo", "pistola"] else null)
			before = Vector2.INF
		if f == 240:
			r.start_cheer()
		if f == 330:
			r.play_death()
		if f < 240:
			r.animate(STEP, f > 10 and f < 60, 80, false)
		elif f < 330:
			r.cheer(0, (f - 240) * STEP, STEP, false)
		else:
			r._fall_pose((f - 330) * STEP)
		_expect(absf(r._limb_f.hand.distance_to(r._limb_f.elbow) - TroopRig.FORE_LEN) < .1, "Antebrazo estirado")
		if before.is_finite():
			var part: String = ["anda", "golpe", "granada", "cambio", "vacio", "celebra", "cae"][
				0 if f < 80 else 1 if f < 110 else 2 if f < 180 else 3 if f < 230 else 4 if f < 240 else 5 if f < 330 else 6]
			var jump := maxf(before.distance_to(r._limb_f.elbow), fist.distance_to(r._limb_f.hand))
			worst[part] = maxf(worst.get(part, 0.0), snappedf(jump, .1))
	print("  ", "enemigo" if enemy else "propio", " '", id, "' salto máximo por fotograma ", worst)
	for part in worst:
		_expect(worst[part] < TroopRig.SRC_H * .12, "Salto del brazo con '%s' en %s" % [id, part])
	r.free()


func _sheets() -> void:
	for id in ["", "cuchillo", "pistola", "punos"]:
		var label: String = "sin_arma" if id.is_empty() else id
		_sheet(4, 2, Vector2(430, 430))
		for i in 8:
			_arm(i, 4, PEOPLE[i % 4], i >= 4, id, 430)
		await _save("brazo_" + label)
	# La cuchillada y el puñetazo, fotograma a fotograma.
	_sheet(8, 3, Vector2(320, 300))
	for i in 24:
		var r := _arm(i, 8, 6975, i / 8 == 1, "punos" if i >= 16 else "cuchillo", 290)
		r.fire()
		for f in i % 8 * 2:
			r.animate(STEP, false, 0, false)
	await _save("golpe")
	# Del brazo suelto al cuchillo, como en la presentación, y vuelta a parar tras andar.
	_sheet(8, 2, Vector2(320, 300))
	for i in 16:
		var r := _arm(i, 8, 6975, false, "", 290)
		if i < 8:
			r.swap_weapon(GameContent.find_weapon("cuchillo"))
		else:
			r._walk_amt = 1
		for f in i % 8 * 3:
			r.animate(STEP, false, 0, false)
	await _save("transicion")
	# Tamaño de batalla, sin suavizar.
	_sheet(8, 2, Vector2(110, 110))
	for i in 16:
		_arm(i, 8, PEOPLE[i % 4], i >= 8, ["", "cuchillo", "pistola", "punos"][i % 8 / 2], 90)
	await _save("brazo_batalla", 2)
