extends Node2D
## F6. Hojas de hombros con las tres complexiones y ambos bandos. No guarda perfil ni ajustes.
## -- --salida=despues elige la carpeta dentro de _dev/shots/hombros.
const BUILDS := [4800, 6975, 6729]
const CELL := Vector2(430, 400)
const INTRO := preload("res://Scenes/UI/intro.tscn")
var out := "res://_dev/shots/hombros/"
var view := SubViewport.new()


func _ready() -> void:
	SettingsManager.persist = false
	ProfileManager.persist = false
	var folder := "prueba"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--salida="):
			folder = arg.trim_prefix("--salida=")
	out += folder + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	view.disable_3d = true
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	_run.call_deferred()


func _run() -> void:
	# Reposo: filas por bando, columnas por complexión.
	for id in ["cuchillo", "", "pistola", "fusil_asalto"]:
		_sheet(3, 2)
		for i in 6:
			var r := _figure(i, 3, BUILDS[i % 3], i >= 3, id, 620)
			r.animate(0, false, 0, false)
		await _save("reposo_" + ("sin_armas" if id.is_empty() else id))
	# Extremos del ciclo de carrera, con las tres complexiones.
	for id in ["cuchillo", ""]:
		_sheet(6, 3)
		for i in 18:
			var r := _figure(i, 6, BUILDS[i / 6], i / 6 == 1, id, 460)
			r._walk_amt = 1
			r._walk_phase = TAU * (i % 6) / 6
			r.animate(0, true, 90, false)
		await _save("carrera_" + ("sin_armas" if id.is_empty() else id))
	# Gestos que suben el brazo: ataque, granada y celebración.
	_sheet(6, 3)
	for i in 18:
		var r := _figure(i, 6, BUILDS[i / 6], i / 6 == 1, "cuchillo", 400)
		match i % 6:
			0, 1:
				r.fire()
				for f in [5, 10][i % 6]:
					r.animate(1.0 / 60, false, 0, false)
			2, 3:
				r.throw_grenade(func(_at): pass)
				for f in [18, 27][i % 6 - 2]:
					r.animate(1.0 / 60, false, 0, false)
			_:
				r.start_cheer()
				for f in 25:
					r.cheer([1, 3][i % 6 - 4], f / 60.0, 1.0 / 60, false)
	await _save("gestos")
	# Tamaño de batalla ampliado sin suavizar.
	_sheet(6, 2, Vector2(110, 110))
	for i in 12:
		var r := _figure(i, 6, BUILDS[i % 3], i >= 6, "cuchillo" if i % 6 < 3 else "", 90, 0)
		r.animate(0, false, 0, false)
	await _save("batalla", 4)
	for i in 3:
		await _intro(i)
	print("SHOULDERS salida=", out)
	get_tree().quit()


func _sheet(columns: int, rows: int, cell := CELL) -> void:
	for child in view.get_children():
		child.free()
	view.size = Vector2i(cell.x * columns, cell.y * rows)
	var bg := ColorRect.new()
	bg.color = Color("cfdbca")
	bg.size = view.size
	view.add_child(bg)
	set_meta("cell", cell)


func _figure(i: int, columns: int, who: int, enemy: bool, id: String, height: float, drop := -0.06) -> TroopRig:
	var cell: Vector2 = get_meta("cell")
	var r := TroopRig.new()
	view.add_child(r)
	r.configure(height, enemy, false, who)
	r.position = Vector2(i % columns + .5, floori(i / float(columns)) + .5) * cell + Vector2(0, height * drop)
	r.set_weapon(GameContent.find_weapon(id) if not id.is_empty() else null)
	return r


## La intro real, con el aspecto fijado y el reloj detenido en cuatro momentos.
func _intro(build: int) -> void:
	_sheet(1, 1, Vector2(1280, 720))
	get_tree().root.remove_meta(&"tropas_intro_seen")
	var scene := INTRO.instantiate()
	view.add_child(scene)
	var r = scene._recruit
	r.card.look_id = BUILDS[build]
	r.configure(r.HEIGHT, false, false, BUILDS[build], "", false)
	for piece in [r.helmet, r.goggles]:
		r._outfit.move_child(piece, -1)
	var knife := GameContent.find_weapon("cuchillo")
	r.card.weapons.assign([knife])
	r.card.equipped_weapon = 0
	var shots := [[.75, "botas"], [1.07, "chaleco"], [1.7, "gafas"], [2.0, "arma"], [2.45, "final"]]
	while not shots.is_empty():
		await RenderingServer.frame_post_draw
		if scene._time >= shots[0][0]:
			_grab("intro_%d_%s" % [build, shots[0][1]])
			shots.pop_front()
	scene.set_process(false)
	scene.free()


func _save(id: String, zoom := 1) -> void:
	await RenderingServer.frame_post_draw
	_grab(id, zoom)


func _grab(id: String, zoom := 1) -> void:
	var img := view.get_texture().get_image()
	if zoom > 1:
		img.resize(img.get_width() * zoom, img.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	if img.save_png(out + id + ".png") != OK:
		push_error("No se pudo guardar " + id)
