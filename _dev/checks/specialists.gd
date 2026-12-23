extends Node2D
## F6, con ventana. Los siete oficios en los dos bandos: tamaño grande, de combate y en acción.
## Guarda _dev/shots/especialistas.png y especialistas_poses.png y comprueba que el traje no deja nodos sueltos.
const Outfit := preload("res://Scripts/Troops/troop_wardrobe.gd")
const ORDER := ["soldado", "medico", "comunicaciones", "mecanico", "infiltrado", "vigia", "saboteador"]
const LOOKS := [4800, 6975, 6724, 5766, 8676, 7704, 9650]
const OUT := "res://_dev/shots/"
const W := 1960
var view := SubViewport.new()
var failed := false


func _ready() -> void:
	SettingsManager.persist = false
	ProfileManager.persist = false
	view.disable_3d = true
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	_run.call_deferred()


func _run() -> void:
	_nodes()
	await _main_sheet()
	await _pose_sheet()
	await _portrait_sheet()
	await _fade()
	print("SPECIALISTS ", "FALLO" if failed else "OK")
	get_tree().quit(1 if failed else 0)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


## Vestir otra vez no acumula piezas y animar no crea nodos.
func _nodes() -> void:
	var r := TroopRig.new()
	view.add_child(r)
	r.configure(100, false, false, 4800, "")
	var bare := r.find_children("*", "", true, false).size()
	var start := Time.get_ticks_usec()
	for role: String in ORDER:
		for enemy in [false, true]:
			r.configure(100, enemy, false, 4800, role)
	print("  dibujar los 14 trajes por primera vez: %.0f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	start = Time.get_ticks_usec()
	for i in 140:
		r.configure(100, i % 2 == 1, false, 4800, ORDER[i % 7])
	print("  vestir desde la caché: %.2f ms" % ((Time.get_ticks_usec() - start) / 140000.0))
	for role: String in ORDER:
		for enemy in [false, true]:
			r.configure(100, enemy, false, 4800, role)
			_expect(r._outfit.back.get_child_count() > 0, "Sin equipo de espalda: " + role)
			_expect(r._outfit.front.get_child_count() > 0, "Sin equipo de pecho: " + role)
			for piece: Sprite2D in r._outfit._layers:
				_expect(piece.texture != null, "Pieza vacía en " + role)
			var dressed: int = r._outfit._layers.size()
			r.configure(100, enemy, false, 4801, role)
			_expect(r._outfit._layers.size() == dressed, "Piezas acumuladas en " + role)
			var before := r.find_children("*", "", true, false).size()
			for i in 30:
				r.animate(1.0 / 60, true, 90, false)
			_expect(r.find_children("*", "", true, false).size() == before, "La animación crea nodos en " + role)
	r.configure(100, false, false, 4800, "")
	_expect(r.find_children("*", "", true, false).size() <= bare, "Quedan piezas al quitar el oficio")
	r.free()


func _sheet(height: int) -> void:
	for child in view.get_children():
		child.free()
	view.size = Vector2i(W, height)
	var bg := ColorRect.new()
	bg.color = Color("b9cfa6")
	bg.size = view.size
	view.add_child(bg)


func _figure(at: Vector2, height: float, i: int, enemy: bool, weapon := "", female := false, look := -1) -> TroopRig:
	var r := TroopRig.new()
	view.add_child(r)
	r.process_mode = Node.PROCESS_MODE_DISABLED
	r.position = at
	r.configure(height, enemy, false, LOOKS[i] if look < 0 else look, ORDER[i], female)
	r.set_weapon(GameContent.find_weapon(weapon) if weapon else null)
	r._outfit.period = 1000.0
	r._outfit.clock = 1.0
	r.animate(0, false, 0, false)
	return r


func _run_pose(r: TroopRig, u: float) -> void:
	r._walk_amt = 1
	r._walk_phase = TAU * u
	for k in 12: # asienta cabeza y capa
		r.animate(1.0 / 60, true, 90, false, 0.0, false, u)


func _main_sheet() -> void:
	_sheet(1860)
	var step := W / 7.0
	for i in 7:
		var x := step * (i + 0.5)
		_figure(Vector2(x, 165), 310, i, false, "", i % 3 == 1)
		_figure(Vector2(x, 490), 310, i, true, "", i % 3 == 2)
		# Combate: 100, 84 y 60 px de alto, con arma.
		_figure(Vector2(x - 80, 715), 100, i, false, "fusil_asalto")
		_figure(Vector2(x + 60, 715), 100, i, true, "fusil_asalto")
		_figure(Vector2(x - 95, 820), 84, i, false, "pistola")
		_figure(Vector2(x - 25, 820), 60, i, false)
		_figure(Vector2(x + 25, 820), 60, i, true)
		_figure(Vector2(x + 95, 820), 84, i, true, "cuchillo")
		_run_pose(_figure(Vector2(x, 1010), 260, i, i % 2 == 1, "pistola", i % 2 == 0), 0.16)
		_figure(Vector2(x - 15, 1290), 270, i, i % 2 == 0, "fusil_asalto")
		var prone := _figure(Vector2(x, 1525), 230, i, i % 2 == 1, "fusil_asalto")
		prone.rotation = PI * 0.5 * signf(prone.scale.x)
		var down := _figure(Vector2(x, 1700), 210, i, i % 2 == 0, "pistola", i % 2 == 1)
		_drop(down, i)
	await _save("especialistas")


func _drop(r: TroopRig, i: int) -> void:
	r.play_death()
	r._fall_style = i
	r._fall_sign = TroopRig.FALLS[i][1]
	r._fall_contact = true
	r._fall_pose(r._fall_time * 0.98)
	r._wpivot.hide()
	r.position.x -= r.fall_center.x * r.scale.x


## Filas: recarga, celebración, carrera sin arma, granada y las tres complexiones con coleta.
func _pose_sheet() -> void:
	_sheet(1500)
	var step := W / 7.0
	for i in 7:
		var x := step * (i + 0.5)
		var r := _figure(Vector2(x, 150), 260, i, i % 2 == 0, ["fusil_asalto", "escopeta", "bazuca"][i % 3])
		for k in 30:
			r.animate(1.0 / 60, false, 0, true, 0.45)
		r = _figure(Vector2(x, 450), 230, i, i % 2 == 1, "", true)
		r.start_cheer()
		for k in 25:
			r.cheer([1, 3, 2][i % 3], k / 60.0, 1.0 / 60, false)
		_run_pose(_figure(Vector2(x, 740), 260, i, i % 2 == 1, "", i % 2 == 1), 0.62)
		r = _figure(Vector2(x, 1030), 260, i, i % 2 == 0, "ametralladora")
		r.throw_grenade(func(_at): pass)
		for k in 20:
			r.animate(1.0 / 60, false, 0, false)
		_figure(Vector2(x, 1330), 260, i, i % 2 == 1, "cuchillo", true, [4800, 6975, 6729][i % 3])
	await _save("especialistas_poses")


## Retratos de la interfaz, recortados igual que en las tarjetas.
func _portrait_sheet() -> void:
	_sheet(300)
	for i in 14:
		var card := TroopCard.new()
		card.look_id = LOOKS[i % 7]
		card.is_enemy = i >= 7
		card.specialty = GameContent.find_specialty(ORDER[i % 7])
		var slot := TextureRect.new()
		slot.size = Vector2(118, 118)
		slot.position = Vector2(i * 138 + 12, 20)
		view.add_child(slot)
		UiKit.mount_portrait(slot, card, 112.0)
		var close := TextureRect.new()
		close.size = Vector2(72, 72)
		close.position = Vector2(i * 138 + 30, 170)
		view.add_child(close)
		UiKit.mount_portrait(close, card, 68.0)
	await _save("especialistas_retratos")


## Un especialista a medio fundir es la figura opaca mezclada con el fondo, sin capas interiores a la vista.
func _fade() -> void:
	_sheet(300)
	var rigs: Array[TroopRig] = []
	for i in 14:
		rigs.append(_figure(Vector2(70 + i * 140, 150), 130, i % 7, i >= 7, "pistola", i % 2 == 0))
	var solid := await _pixels()
	for r in rigs:
		r.set_opacity(0.5)
	var faded := await _pixels()
	var bg := Color("b9cfa6")
	for i in 14:
		var worst := 0.0
		for by in range(80, 220, 6):
			for bx in range(i * 140, i * 140 + 138, 6):
				var sum := 0.0
				for k in 36:
					@warning_ignore("integer_division")
					var at := Vector2i(bx + k % 6, by + k / 6)
					var want := bg.lerp(solid.get_pixelv(at), 0.5)
					var got := faded.get_pixelv(at)
					sum += maxf(absf(want.r - got.r), maxf(absf(want.g - got.g), absf(want.b - got.b)))
				worst = maxf(worst, sum / 36.0)
		_expect(worst < 0.12, "Fundido con capas a la vista en %s: %.3f" % [ORDER[i % 7], worst])


func _pixels() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()


func _save(id: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_expect(view.get_texture().get_image().save_png(OUT + id + ".png") == OK, "No se pudo guardar " + id)
