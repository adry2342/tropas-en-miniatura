extends Node2D
## Lámina de efectos de combate: explosión, granadas, barricada, trampas, marcas y piezas en el suelo, una fila por efecto y una
## columna por momento. Necesita ventana. No guarda nada del perfil.
## godot --fixed-fps 60 res://_dev/checks/fx_sheet.tscn -- --salida=despues
const TROOP := preload("res://Scenes/Troops/troop.tscn")
const EquipmentArt := preload("res://Scripts/Troops/equipment_art.gd")
const MINE := preload("res://Scripts/Battle/mine.gd")
const CELL := Vector2(200, 140)
const ZOOM := 2.0
const FRAMES := [3, 6, 11, 18, 28, 40, 48, 58, 110]
var view := SubViewport.new()
var units: Array[Node2D] = []


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	var folder := "despues"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--salida="): folder = arg.trim_prefix("--salida=").validate_filename()
	seed(4)
	var rows := 9
	view.size = Vector2i(CELL * Vector2(1, rows) * ZOOM)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * ZOOM)
	view.set_meta("silent", true)
	var bg := ColorRect.new()
	bg.color = Color("8fae5d")
	bg.size = CELL * Vector2(1, rows)
	bg.z_index = -10
	view.add_child(bg)
	var near := _unit(0, "bazuca", _at(0, 50))
	var gassed := _unit(0, "pistola", _at(1, 100))
	var dug := _unit(0, "ametralladora", _at(3, 80))
	var foe := _unit(1, "rifle_francotirador", _at(4, 120))
	var bitten := _unit(1, "pistola", _at(5, 60))
	var marked := _unit(0, "fusil_asalto", _at(7, 60))
	var stunned := _unit(1, "escopeta", _at(7, 140))
	for i in 4:
		await get_tree().process_frame
	for u in units:
		u.process_mode = Node.PROCESS_MODE_DISABLED
		u.is_battle_started = true
		if u.has_node("Sandbags") and not u in [dug, foe]:
			u.get_node("Sandbags").free()
	for u in [dug, foe]:
		if u.has_node("Sandbags"):
			u.get_node("Sandbags").process_mode = Node.PROCESS_MODE_ALWAYS
	bitten.root_left = 2.0
	marked.doom_left = 2.4
	marked.set_meta("blood_debt", self)
	stunned.stun_left = 1.0
	for u in [bitten, stunned]:
		u._tick_skill_states(0.0)
	near.z_index = 0
	gassed.z_index = 0
	SkillFX.blast(view, _at(0, 110), 75.0, "fire")
	SkillFX.blast(view, _at(1, 100), 75.0, "gas")
	SkillFX.blast(view, _at(2, 100), 85.0, "flash")
	for data in [[true, 130], [false, 170]]:
		var m: Node2D = MINE.new()
		m.trap_mode = data[0]
		m.position = _at(5, data[1])
		view.add_child(m)
	var wire := SkillFX.Tripwire.new()
	view.add_child(wire)
	wire.position = _at(6, 100)
	# Suelo: vainas y cargadores ya caídos bajo una baja y bajo una tropa en pie, y uno que cae al final.
	var fallen := _unit(1, "pistola", _at(8, 55))
	var walker := _unit(0, "ametralladora", _at(8, 140))
	units.erase(fallen)
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	fallen.die()
	var spent := SpentParts.of(view)
	for i in 34:
		var mag := i % 6 == 0
		spent.drop({"texture": EquipmentArt.magazine("pistola") if mag else EquipmentArt.part("vaina"), "at": _at(8, 12.0 + i * 5.4) + Vector2(0, 16),
				"angle": i * 0.7, "lie": 0.0, "scale": Vector2.ONE * 0.13, "velocity": Vector2.ZERO, "spin": 3.0, "height": 80.0}, _at(8, 0).y + 26.0 + 5.0 * (i % 3))
	var ok := true
	var strip := Image.create(int(CELL.x * ZOOM) * FRAMES.size(), view.size.y, false, Image.FORMAT_RGBA8)
	for f in FRAMES[-1] + 1:
		var bags := 1 if f < 14 else (2 if f < 26 else (3 if f < 50 else 0))
		for u in [dug, foe]:
			u.effects.sk.sandbags = bags
		for u in units:
			if is_instance_valid(u): u.queue_redraw()
		if f == 45:
			for u in [dug, foe]:
				var wall: SandbagWall = u.get_node("Sandbags")
				var ahead: bool = wall._bags.all(func(b): return b.side == (-1.0 if u == foe else 1.0) and b.at[0] - SandbagWall.SACK * 0.5 > 0.0)
				ok = ok and wall._bags.size() == 6 and ahead and wall.get_index() > u.rig.get_index()
		await RenderingServer.frame_post_draw
		if f in FRAMES:
			var img := view.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			strip.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(FRAMES.find(f) * img.get_width(), 0))
	DirAccess.make_dir_recursive_absolute("res://_dev/shots/efectos")
	# Nada del suelo tapa a una baja, y ninguna baja a una tropa en pie.
	ok = ok and fallen.z_index < walker.z_index and spent.z_index < fallen.z_index
	ok = ok and spent.parts.size() == 34 and spent.parts.all(func(p): return p.bounces > 0)
	for m in get_tree().get_nodes_in_group("mines") + get_tree().get_nodes_in_group("tripwires"):
		ok = ok and m.z_index < fallen.z_index
	# La barricada se comprobó completa y delante del soldado; al desmontarse no queda nada.
	ok = ok and dug.get_node("Sandbags")._bags.is_empty()
	# Un muerto o un ganador no conserva el cepo ni las estrellas.
	for u in [bitten, stunned]:
		ok = ok and u.get_node("FrontMarks").visible
	bitten.die()
	stunned.celebrating = true
	for u in [bitten, stunned]:
		ok = ok and not u.get_node("FrontMarks").visible
	# La onda expansiva desmonta la barricada y no la rehace hasta que la tropa se posa.
	dug.effects.sk.sandbags = 3
	dug.get_node("Sandbags")._process(0.1)
	ok = ok and dug.get_node("Sandbags")._level == 3
	dug._blast_time = 0.3
	for i in 6:
		dug.position.x += 12.0
		dug.get_node("Sandbags")._process(0.1)
		ok = ok and dug.get_node("Sandbags")._level == 0
	dug._blast_time = 0.0
	dug.get_node("Sandbags")._process(0.1)
	ok = ok and dug.get_node("Sandbags")._bags.size() == 6
	ok = strip.save_png("res://_dev/shots/efectos/" + folder + ".png") == OK and ok
	print("FX_SHEET ", "OK" if ok else "FALLO")
	get_tree().quit(0 if ok else 1)


func _at(row: int, x: float) -> Vector2:
	return Vector2(x, row * CELL.y + 78.0)


func _unit(team: int, weapon: String, at: Vector2) -> Node2D:
	var c := TroopCard.new()
	c.look_id = 6729 + units.size() * 811
	c.weapons.assign([GameContent.find_weapon(weapon)])
	c.skills.append(GameContent.find_skill("trinchera"))
	var t: Node2D = TROOP.instantiate()
	t.set_meta("no_snap", true)
	t.card = c
	t.team = team
	t.ai_enabled = false
	t.position = at
	view.add_child(t)
	t._on_battle_fight_started()
	units.append(t)
	return t
