extends Node2D
## Hojas de recarga y disparo: una tira por arma con ocho momentos, a tamaño de primer plano, y las
## piezas que caen al suelo. Necesita ventana.
## godot --fixed-fps 60 res://_dev/checks/reload_sheet.tscn -- --salida=despues [--jefe] [--izquierda]
const OUT := "res://_dev/shots/recargas/"
const PHASES := [0.14, 0.27, 0.38, 0.48, 0.58, 0.68, 0.79, 0.92]
const CELL := Vector2(330, 420)
const RELOAD := 2.2
var folder := "despues"
var boss := false
var left := false
var failed := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--salida="): folder = arg.trim_prefix("--salida=").validate_filename()
		boss = boss or arg == "--jefe"
		left = left or arg == "--izquierda"
	DirAccess.make_dir_recursive_absolute(OUT + folder)
	var weapons := GameContent.weapons().duplicate()
	weapons.append(preload("res://Resources/Weapons/lanzagranadas.tres"))
	for w in weapons:
		if w.magazine > 0:
			await _strip(w, true)
	await _strip(GameContent.find_weapon("ametralladora"), false)
	print("RELOAD_SHEET ", "FALLO" if failed else "OK")
	get_tree().quit(int(failed))


func _strip(w: WeaponData, reload: bool) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(int(CELL.x) * PHASES.size(), int(CELL.y))
	view.disable_3d = true
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var bg := ColorRect.new()
	bg.color = Color("b9c48f")
	bg.size = view.size
	bg.z_index = -5 # las piezas del suelo van en -1
	view.add_child(bg)
	for i in PHASES.size():
		var foot := Vector2((i + (0.62 if left else 0.38)) * CELL.x, CELL.y - 56.0)
		var r := TroopRig.new()
		r.configure(330, left, boss, 6729)
		r.position = foot - Vector2(0, 330 * 0.448)
		var spent: Node2D = null
		if r.has_signal("part_dropped"):
			spent = load("res://Scripts/Troops/spent_parts.gd").new()
			spent.set_process(false)
			view.add_child(spent)
			r.part_dropped.connect(func(part: Dictionary): spent.drop(part, foot.y))
		view.add_child(r)
		r.set_weapon(w)
		r.animate(0.0, false, 0, false)
		var steps := roundi((PHASES[i] * RELOAD if reload else 0.05 + i * 0.16) * 60.0)
		for f in steps:
			if not reload and f % 15 == 0:
				r.fire()
			r.animate(1.0 / 60.0, false, 0, reload, float(f + 1) / (RELOAD * 60.0) if reload else 0.0)
			if spent:
				spent.advance(1.0 / 60.0)
	for i in 3:
		await RenderingServer.frame_post_draw
	var path := OUT + folder + "/" + w.id + ("" if reload else "_disparo") + ".png"
	failed = view.get_texture().get_image().save_png(path) != OK or failed
	view.free()
