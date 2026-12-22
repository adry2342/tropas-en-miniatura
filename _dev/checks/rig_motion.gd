extends Node2D
## F6. Prueba los dos perfiles en el esqueleto real. -- --capturas genera hojas de inspección.
const Leg := preload("res://Scripts/Troops/troop_leg.gd")
const Outfit := preload("res://Scripts/Troops/troop_wardrobe.gd")
const TROOP := preload("res://Scenes/Troops/troop.tscn")
const ZONES := ["head", "heart", "lung", "neck", "belly", "side"]
const OUT := "res://_dev/shots/"
var failure := ""
var samples := 0
var min_ankle := INF
var min_knee := INF
var stage := Node2D.new()


func _ready() -> void:
	SettingsManager.persist = false
	ProfileManager.persist = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(stage)
	_run.call_deferred()


func _check(test: bool, message: String) -> void:
	if not test and failure.is_empty():
		failure = message
		push_error(message)


func _figure(enemy := false, boss := false, role := "soldado", who := 16234, female := false) -> TroopRig:
	var r := TroopRig.new()
	stage.add_child(r)
	r.configure(175 if boss else 90, enemy, boss, who, role, female)
	r.set_weapon(GameContent.find_weapon("fusil_asalto"))
	r.animate(0, false, 0, false)
	return r


func _joints(r: TroopRig) -> void:
	for leg in [r._leg_front, r._leg_back]:
		_check(leg.boot.global_transform.is_finite(), "Transformación de tobillo inválida")
		_check(leg.shin.position.is_equal_approx(leg.knee), "Rodilla separada")
		_check(leg.boot.position.is_equal_approx(leg.ankle), "Bota separada")
	for limb in [r._limb_f, r._limb_b]:
		_check(absf(limb.hand.distance_to(limb.elbow) - TroopRig.FORE_LEN) < 0.1, "Antebrazo estirado")
	samples += 1


func _stride(enemy: bool, boss: bool) -> void:
	var r := _figure(enemy, boss)
	for speed in [15.0, 30.0, 41.0, 53.0, 68.0, 90.0]:
		for i in 30:
			r.animate(1.0/60, true, speed, false)
		var prev := Vector2.ZERO
		for i in 721:
			r._walk_phase = TAU * i / 720
			r.animate(0, true, speed, false)
			var a := r._leg_front
			var b := r._leg_back
			var ankle := a.position + a.ankle
			var knee := a.position + a.knee
			min_ankle = minf(min_ankle, ankle.x - b.position.x - b.ankle.x)
			min_knee = minf(min_knee, knee.x - b.position.x - b.knee.x)
			_check(min_ankle > 100 and min_knee > 100, "Se invirtieron las piernas en la muestra %d" % i)
			if i:
				_check(ankle.distance_to(prev) < 3, "Discontinuidad en el tobillo")
			if speed <= 30.0:
				var lowest := maxf(ankle.y, b.position.y + b.ankle.y) + Leg.SOLE
				_check(is_equal_approx(lowest, TroopRig.FEET_Y), "Fase aérea al caminar")
			if i <= 240:
				_check(is_equal_approx(ankle.y + Leg.SOLE, TroopRig.FEET_Y), "Suela flotante")
			prev = ankle
			_joints(r)
		r._walk_phase = PI / 6.0
		r.animate(0, true, speed, false)
		var start := r._leg_front.boot.global_position
		r.animate(0.01, true, speed, false)
		var dx := r._leg_front.boot.global_position.x - start.x
		_check(absf(dx + signf(r.scale.x) * speed * 0.01) < 0.001, "Patinaje a velocidad constante")
		r.animate(0.01, true, speed, false, 0.0, true)
		_check(r._leg_front.boot.global_position.distance_to(start) < 0.001, "Patinaje al retroceder")
	r.hop()
	for i in 30:
		r.animate(1.0/120, false, 0, false)
		_joints(r)
	_check(is_equal_approx(r._root.position.y, TroopRig.FEET_Y), "No aterrizó")
	for i in 121:
		r.animate(1.0/120, false, 0, false)
		var ankle := r._leg_front.ankle
		r.brace_for_blast(i / 120.0, -1 if enemy else 1)
		if i in [0,120]:
			_check(ankle.is_equal_approx(r._leg_front.ankle), "Salto de pose al entrar o salir de explosión")
		_joints(r)
	r.finish_blast_fall()
	_check(r.dead and not r._props.visible, "Explosión letal incompleta")
	r.free()


func _falls(enemy: bool) -> void:
	for i in TroopRig.FALLS.size() + ZONES.size():
		var r := _figure(enemy)
		r._walk_amt = 1
		r.animate(0.04, true, 90, true, 0.44)
		var zone: String = "" if i < TroopRig.FALLS.size() else ZONES[i - TroopRig.FALLS.size()]
		if not zone.is_empty():
			r.mark_hit(zone)
			if zone == "head":
				var actual := r._upper.to_local(r.shot_point(zone))
				var neck := Vector2(3, -54)
				var expected := r._body.position + neck + r._head_shift / TroopRig.DOWN
				expected += (TroopRig.HIT_POINTS.head - neck).rotated(r._head_tilt)
				_check(actual.distance_to(expected) < 0.1, "Escala de cabeza incorrecta")
		r.play_death(Vector2(90, 0), 0.5, zone)
		_check(not r._props.visible and not r._weapon.region_enabled, "Cargador recortado al morir")
		if zone.is_empty():
			r._fall_style = i
			r._fall_sign = TroopRig.FALLS[i][1]
		for f in 81:
			r._fall_pose((r._fall_time + 0.36) * f / 80.0)
			if zone == "head":
				_check(r._hit_stain.global_position.distance_to(r.shot_point(zone)) < 0.1, "Impacto fuera de la cabeza")
			_joints(r)
		_check(r._fall_contact and r.fall_center.is_finite(), "Caída sin contacto")
		r.free()
	for i in 6:
		var r := _figure(enemy)
		r.start_cheer()
		for f in 240:
			r.cheer(i, f/60.0, 1.0/60, f >= 120, i, (f-120)/60.0)
			_joints(r)
		r.free()


func _prone() -> void:
	var troops := []
	for enemy in [false, true]:
		var unit = TROOP.instantiate()
		unit.set_meta("no_snap", true)
		unit.set_meta("silent", true)
		unit.team = unit.Team.ENEMY if enemy else unit.Team.PLAYER
		unit.setup(UnitFactory.make_recruit(null, false, true))
		stage.add_child(unit)
		troops.append(unit)
		unit.rig.scale.x *= -1
		var before: float = unit.rig.scale.x
		unit._hurt_flash = 0.1
		unit.update_visuals()
		_check(is_equal_approx(before, unit.rig.scale.x), "El daño giró la figura")
		unit.set_figure_opacity(0.4)
		_check(unit.rig._root.get_parent() is CanvasGroup, "Camuflaje sin composición")
		unit.set_figure_opacity(1)
		unit._set_lying(true)
	await get_tree().create_timer(0.26).timeout
	for unit in troops:
		unit.die()
	await get_tree().create_timer(0.45).timeout
	for unit in troops:
		_check(unit.is_dead and absf(absf(unit.rig.rotation)-PI*0.49)<0.02 and is_zero_approx(unit.rig._hips.rotation), "Doble giro al morir tumbado")
		unit.free()


## Cada pivote debe quedar a la misma distancia de su borde del pecho y a la misma altura.
## El borde se lee de la chaqueta dibujada, para detectar también un cambio de silueta.
func _shoulders(enemy: bool) -> void:
	var r := _figure(enemy)
	var img := r._body.texture.get_image()
	var insets := []
	for pivot: Vector2 in [r._sleeve_b.position, r._sleeve_f.position]:
		var at := (pivot * TroopRig.DOWN - r._body.offset).round()
		var step := 1 if pivot.x < 0 else -1
		var x := 0 if step > 0 else img.get_width() - 1
		while img.get_pixel(x, int(at.y)).a < 0.5:
			x += step
		insets.append((at.x - x) * step / TroopRig.DOWN)
	_check(absf(insets[0] - insets[1]) < 14.0, "Un hombro entra más que el otro en el pecho " + str(insets))
	_check(absf(r._sleeve_b.position.y - r._sleeve_f.position.y) < 10.0, "Hombros a distinta altura")
	r.free()


func _run() -> void:
	for spec in GameContent.specialties():
		_check(spec.id in Outfit.ROLES, "Sin accesorio de " + spec.id)
		for female in [false, true]:
			for i in 6:
				var r := _figure(female, false, spec.id, i*969+4800, female)
				_check(r._outfit.hair_layer.texture != null and r._outfit.get_child(-1).texture != null, "Accesorio vacío")
				r.free()
	for side in [false, true]:
		_shoulders(side)
		for boss in [false, true]:
			_stride(side, boss)
		_falls(side)
	await _prone()
	if "--capturas" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await _gallery()
	print("RIG_MOTION samples=", samples, " min_ankle=", min_ankle, " min_knee=", min_knee, " failed=", not failure.is_empty())
	get_tree().quit(0 if failure.is_empty() else 1)


func _gallery() -> void:
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(100)
	var root := get_tree().root
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.size = Vector2i(1920,1080)
	RenderingServer.set_default_clear_color(Color("aacac8"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await get_tree().process_frame
	for i in 18:
		var role: String = Outfit.ROLES[i-6] if i in range(6,13) else ""
		var r := _figure(i >= 12, false, role, 4800+i*969, i%2==1)
		if i < 13:
			r._wpivot.hide()
		_place(r, i, 6, 166)
	await _save("vestuario")
	for left in [false, true]:
		for i in 12:
			var r := _figure(left)
			_place(r, i, 4, 213)
			r.position.x -= 25 * signf(r.scale.x)
			r._walk_amt = 1
			r._walk_phase = TAU * i / 12
			r.animate(0, true, 90, false)
		await _save("carrera_%d" % int(left))
	for i in 12:
		var r := _figure(i % 2 == 1)
		_place(r, i, 4, 149)
		r.process_mode = Node.PROCESS_MODE_DISABLED
		r.play_death()
		r._fall_style = i
		r._fall_sign = TroopRig.FALLS[i][1]
		r._fall_contact = true
		r._fall_pose(r._fall_time * 0.98)
		r._wpivot.hide()
		r.position.x -= r.fall_center.x * r.scale.x
	await _save("caidas")
	for i in 12:
		var r := _figure(i%2 == 1)
		_place(r, i, 4, 127)
		r.start_cheer()
		r.cheer(i%6, 0.74, 0.3, i >= 6, i%6, 0.61)
		r.position.x -= r._root.position.x * r.scale.x
		r.position.y += 39
	await _save("victoria")


func _place(r: TroopRig, i: int, columns: int, height: float) -> void:
	r.scale *= height / 90
	r.position = Vector2((i%columns + 0.5)*1152.0/columns, (floori(i/float(columns))+0.5)*216)


func _save(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_check(img.save_png(OUT + id + ".png") == OK, "Error al guardar " + id)
	for child in stage.get_children():
		child.free()
