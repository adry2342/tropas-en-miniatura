extends Node2D
## F6 comprueba los agarres. Con -- --capture guarda las hojas en _dev/shots.
const STEP := 1.0 / 120.0
const OUT := "res://_dev/shots/"
var worst := {}
var checked := 0
var releases := 0
var failed := false
var previous := {}
var motion := {}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var weapons := GameContent.weapons().duplicate()
	weapons.append(preload("res://Resources/Weapons/lanzagranadas.tres"))
	var fists := WeaponData.new()
	fists.id = "punos"
	weapons.append(fists)
	for w in weapons:
		_transition(w)
		for left in [false, true]:
			for boss in [false, true]:
				_exercise(w, left, boss)
	for key in worst:
		var record: Array = worst[key]
		if record[0] > 0.05:
			push_error("%s  %.3f de separación en fase %.3f" % [key, record[0], record[1]])
			failed = true
	_expect(releases == weapons.size() * 4, "Cada lanzamiento debe liberar una sola granada")
	# A 120 Hz, un salto de más del 5 % de la altura del personaje es visible.
	for key in motion:
		_expect(motion[key][0] < TroopRig.SRC_H * 0.05, "Salto en " + key + " " + str(motion[key]))
	print("WEAPON_POSES samples=", checked, " releases=", releases, " failed=", failed)
	if "--capture" in OS.get_cmdline_user_args():
		await _capture(weapons)
	get_tree().quit(1 if failed else 0)


func _expect(condition: bool, message: String) -> void:
	if not condition and not failed:
		push_error(message)
		failed = true


func _record(r: TroopRig, state: String, phase: float) -> void:
	var key := r.weapon_id + " " + state
	for node in [r._limb_b, r._limb_f]:
		for property in ["hand", "elbow"]:
			var k: String = key.replace(" aim", " fire") + (" rear " if node == r._limb_b else " front ") + property
			var value: Vector2 = node.get(property)
			if previous.has(k):
				var diff := value.distance_to(previous[k])
				if not motion.has(k) or motion[k][0] < diff:
					motion[k] = [diff, phase]
			previous[k] = value
	var slip := r.debug_slip
	if state == "fire" or state == "aim":
		var primary := r._hand_b if r.is_two_handed() else r._hand_f
		slip = maxf(slip, primary.position.distance_to(r._wpivot.position))
		if r.is_two_handed():
			slip = maxf(slip, r._hand_f.position.distance_to(r._wpivot.transform * r._support))
		if not r.is_melee_weapon():
			var tip: Vector2 = TroopRig.WEAPON_RIG[r.weapon_id].muzzle
			var from_svg := r._weapon.to_global(tip + r._weapon.offset)
			_expect(from_svg.distance_to(r.muzzle_global()) < 0.01, "Bocacha incorrecta en " + key)
	_expect(is_finite(slip), "Pose inválida en " + key)
	if not worst.has(key) or slip > worst[key][0]:
		worst[key] = [slip,phase]
	checked += 1


func _transition(w: WeaponData) -> void:
	var r := TroopRig.new()
	add_child(r)
	r.configure(340, false, false, 16234)
	r.animate(STEP, false, 0, false)
	r.swap_weapon(w)
	var overlap := not (w.id in ["cuchillo","punos"])
	for i in 121:
		var old_front := r._hand_f.position
		var old_back := r._hand_b.position
		var old_rotation := r._hand_b.rotation
		r.animate(STEP, false, 0, overlap, i/120.0)
		var worst_step := maxf(old_front.distance_to(r._hand_f.position), old_back.distance_to(r._hand_b.position))
		_expect(worst_step < 80, "Salto en desenfunde/recarga %s %d de %.2f" % [w.id,i,worst_step])
		if r._props.visible and w.id == "pistola" and i > 42:
			_expect(absf(angle_difference(old_rotation,r._hand_b.rotation)) < 0.7, "Giro de puño durante la recarga")
		if r._props.visible and w.id == "escopeta":
			if r._props.u < 0.16:
				_expect(is_equal_approx(r._props.grip.y,151.0), "Empuja antes de recibir el cartucho")
			if r._props.slide.x < -1:
				var grip := r._wpivot.transform * (r._support+r._props.slide)
				_expect(r._hand_f.position.distance_to(grip) < 0.1, "Bombeo sin mano")
		checked += 1
	r.free()


func _exercise(w: WeaponData, left: bool, boss: bool) -> void:
	previous.clear()
	var r := TroopRig.new()
	add_child(r)
	r.configure(220, left, boss, 6729)
	r.set_weapon(w)
	for i in 121:
		var u := i / 120.0
		r.aim_at(r.to_global(Vector2(900, 2400*u - 1200)))
		if i % 45 == 0:
			r.fire()
		r.animate(STEP, true, 96, false)
		_record(r, "fire" if r._recoil > 0 else "aim", u)
	if not r.is_melee_weapon():
		for i in 121:
			var u := i / 120.0
			r.animate(STEP, true, 90, true, u)
			_record(r, "reload", u)
		r.animate(STEP, false, 0, true, 0.48)
		r.animate(STEP, false, 0, false)
		_expect(not r._weapon.region_enabled and not r._props.visible, "Recarga interrumpida en " + w.id)
	r.throw_grenade(func(at: Vector2):
		releases += 1
		_expect(at.is_finite(), "Origen de granada inválido"))
	for i in 108:
		r.animate(STEP, true, 60, false)
		_record(r, "grenade", i * STEP)
	_expect(not r.is_throwing() and not r._grenade.visible, "Granada en mano al terminar")
	r.swap_weapon(GameContent.find_weapon("pistola" if r.is_two_handed() else "fusil_asalto"))
	for i in 60:
		r.animate(STEP, false, 0, false)
		_record(r, "swap", i * STEP)
	_expect(r._swap_t < 0.0 and r.weapon_id != w.id, "Cambio atascado")
	r.free()


func _capture(weapons: Array) -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var view := SubViewport.new()
	view.size = Vector2i(1300, 1560)
	view.disable_3d = true
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var bg := ColorRect.new()
	bg.color = Color("cfdbca")
	bg.size = view.size
	view.add_child(bg)
	var rigs := []
	for i in weapons.size():
		var r := TroopRig.new()
		view.add_child(r)
		r.configure(302, i >= 5, false, 6729)
		r.position = Vector2(307 + 650*(i%2), 154 + 312*floorf(i/2.0))
		r.set_weapon(weapons[i])
		rigs.append(r)
	for phase in [-1.0, -0.5, 0.22, 0.45, 0.60, 0.75]:
		for i in rigs.size():
			var r: TroopRig = rigs[i]
			if phase == -0.5:
				r.fire()
			r.animate(0.04, false, 0, phase >= 0.0, maxf(0,phase))
		await RenderingServer.frame_post_draw
		var err := view.get_texture().get_image().save_png(OUT + "weapons_%03d.png" % roundi(phase*100))
		_expect(err == OK, "No se pudo guardar la captura")
