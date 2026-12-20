extends Node2D
## F6. Usa los mismos nodos que la partida. Las doce marcas son puntos de inspección.
const ACTIONS := ["Reposo", "Marcha", "Carrera", "Disparo", "Recarga", "Granada", "Cambio", "Salto", "Explosión", "Caída", "Victoria"]
const DURATIONS := [2.62, 0.74, 0.52, 0.85, 1.65, 1.0, 0.7, 0.65, 1.3, 1.5, 1.85]
const ROLES := ["", "soldado", "medico", "mecanico", "vigia", "infiltrado", "comunicaciones", "saboteador"]
const RATES := [0.25, 0.5, 1.0]
var action := OptionButton.new()
var weapon := OptionButton.new()
var style := OptionButton.new()
var rate := OptionButton.new()
var play := Button.new()
var seek := HSlider.new()
var number := Label.new()
var rigs: Array[TroopRig] = []
var bones := Node2D.new()
var catalogue: Array
var playing := true
var phase := 0.0
var identity := 16234
var mini := false
var heavy := false
var reverse := false
var variant := 0


func _ready() -> void:
	SettingsManager.persist = false
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(100)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_viewport().size_changed.connect(_fit)
	_fit()
	catalogue = GameContent.weapons().duplicate()
	catalogue.append(preload("res://Resources/Weapons/lanzagranadas.tres"))
	var fists := WeaponData.new()
	fists.id = "punos"
	fists.display_name = "Puños"
	catalogue.append(fists)
	for w in catalogue:
		weapon.add_item(w.display_name)
		if w.id == "fusil_asalto":
			weapon.select(weapon.item_count-1)
	for a in ACTIONS:
		action.add_item(a)
	action.select(2)
	for role in ROLES:
		style.add_item("Recluta" if role.is_empty() else GameContent.find_specialty(role).display_name)
	style.select(1)
	for speed in ["¼×", "½×", "1×"]:
		rate.add_item(speed)
	rate.select(2)
	var row := _row(19)
	for item in [action, weapon, style]:
		item.custom_minimum_size = Vector2(165, 42)
		row.add_child(item)
		item.item_selected.connect(func(_i): _reset())
	_button(row, "Variante", func():
		identity += 977
		variant += 1
		_reset())
	_button(row, "Jefe", func():
		heavy = not heavy
		_reset(), true)
	_button(row, "Miniatura", func():
		mini = not mini
		_reset(), true)
	_button(row, "Articulaciones", func():
		bones.visible = not bones.visible
		bones.queue_redraw(), true)
	_button(row, "Atrás", func():
		reverse = not reverse
		_reset(), true)
	var controls := _row(579)
	controls.add_child(play)
	play.custom_minimum_size = Vector2(137, 42)
	play.pressed.connect(_pause)
	_button(controls, "−1", _step.bind(-1))
	_button(controls, "+1", _step)
	seek.custom_minimum_size.x = 488
	seek.tick_count = 13
	seek.ticks_on_borders = true
	seek.add_theme_stylebox_override("grabber_area", UiKit.style(Color("ebac44"),Color.TRANSPARENT,3,0,4))
	seek.add_theme_stylebox_override("grabber_area_highlight", UiKit.style(UiKit.GOLD,Color.TRANSPARENT,3,0,4))
	seek.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seek.max_value = 1199
	seek.step = 1
	seek.value_changed.connect(func(value):
		playing = false
		_scrub(value/1200))
	controls.add_child(seek)
	number.custom_minimum_size.x = 72
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_child(number)
	rate.custom_minimum_size = Vector2(70,42)
	controls.add_child(rate)
	number.add_theme_font_override("font", UiKit.face())
	number.add_theme_color_override("font_color", UiKit.GOLD)
	for bar in [row,controls]:
		for button in bar.get_children():
			if button is Button:
				var active: bool = button == play
				button.custom_minimum_size.y = 42
				button.add_theme_font_size_override("font_size", 15)
				UiKit.style_button(button, Color("b86228") if active else UiKit.PANEL,
						UiKit.GOLD if active else Color("57819a"),UiKit.TEXT,7,9)
				if button.toggle_mode:
					button.add_theme_stylebox_override("pressed", UiKit.style(Color("226560"), Color("77ead2"),7,2,9))
					button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
	add_child(bones)
	bones.z_index = 3
	bones.hide()
	bones.draw.connect(_skeleton)
	_reset()
	if "--prueba" in OS.get_cmdline_user_args():
		_test.call_deferred()


func _row(y: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.position = Vector2(0, y)
	row.size.x = 1152
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 13)
	add_child(row)
	return row


func _button(row: HBoxContainer, title: String, callback: Callable, toggle := false) -> void:
	var b := Button.new()
	b.text = title
	b.toggle_mode = toggle
	b.pressed.connect(callback)
	row.add_child(b)


func _fit() -> void:
	var view := get_viewport_rect().size
	scale = Vector2.ONE * minf(view.x/1152.0, view.y/648.0)
	position = (view - Vector2(1152,648)*scale)/2


func _draw() -> void:
	draw_rect(Rect2(-2048,-2048,5248,4744), Color("192839"))
	for col in 2:
		var x := 20 + 562 * col
		var ink := Color("255747") if col == 0 else Color("2c4971")
		var box := StyleBoxFlat.new()
		box.bg_color = Color("cbe9db") if col == 0 else Color("c8deed")
		box.set_corner_radius_all(20)
		draw_style_box(box, Rect2(x,82,550,474))
		draw_circle(Vector2(x+275,298), 192, Color(1,1,1,.20),true,-1,true)
		draw_arc(Vector2(x+275,298),176,0,TAU,128,Color(1,1,1,.28),2,true)
		draw_rect(Rect2(x,459,550,75), Color("e6b874"))
		for i in 12:
			var at := Vector2(x+26+i*43, 515)
			draw_line(at, at + Vector2(0,10 if i%3==0 else 6), Color("bd874b"), 2, true)
		draw_rect(Rect2(x,534,550,6), Color("bb864d"))
		draw_string(UiKit.face(true), Vector2(x,121), "ALIADOS" if col == 0 else "RIVALES", HORIZONTAL_ALIGNMENT_CENTER, 550, 21, ink)
		if action.selected in [9,10]:
			continue
		draw_set_transform(Vector2(x+275, 473),0,Vector2(1,0.17))
		draw_circle(Vector2.ZERO, 51 if mini else 125, Color("74543969"),true,-1,true)
		draw_set_transform(Vector2.ZERO)


func _reset() -> void:
	for r in rigs:
		r.free()
	rigs.clear()
	for i in 2:
		var r := TroopRig.new()
		r.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(r)
		rigs.append(r)
		var height := 85.0 if mini else (216.0 if action.selected in [8,9,10] else 348.0)
		r.configure(height, i == 1, heavy, identity, ROLES[style.selected], variant%2 == 1)
		r.position = Vector2(295 + 562*i, 473 - TroopRig.FEET_Y*r.scale.y)
		r.set_weapon(catalogue[weapon.selected])
		r.animate(0, false, 0, false)
		match action.selected:
			3: r.fire()
			5: r.throw_grenade(Callable())
			6: r.swap_weapon(GameContent.find_weapon("pistola" if r.is_two_handed() else "fusil_asalto"))
			7: r.hop()
			9:
				r.play_death()
				r._fall_style = variant % TroopRig.FALLS.size()
				r._fall_sign = TroopRig.FALLS[r._fall_style][1]
				r._fall_contact = true
				r._fall_bend = 0.25
				r._fall_slide = 0
				r._fall_start.tilt = 0
				r._wpivot.hide()
			10: r.start_cheer()
	phase = 0
	queue_redraw()
	_pose(0)


func _pose(dt: float) -> void:
	var mode := action.selected
	for r in rigs:
		if mode == 9:
			r._fall_pose(phase * (r._fall_time + 0.3))
		elif mode == 10:
			r.cheer(variant%6, phase * DURATIONS[mode], dt, false)
		else:
			var speed := 30.0 if mode == 1 else 90.0
			if mode in [1,2]:
				# Fijar una sola vuelta exacta, sea cual sea el zoom del visor.
				r._walk_amt = 0.35 + 0.65 * smoothstep(5,68,speed)
			var cycle := (1.0 - phase if reverse else phase) if mode in [1,2] else -1.0
			r.animate(dt, mode in [1,2], speed, mode == 4, phase, reverse, cycle)
			if mode == 8:
				r.brace_for_blast(phase, signf(r.scale.x))
				r.position.y = 473 - TroopRig.FEET_Y*r.scale.y - 120*sin(PI*phase)
	if bones.visible:
		bones.queue_redraw()
	play.text = "Pausa" if playing else "Reproducir"
	seek.set_value_no_signal(phase*1200)
	number.text = "%02d / 12" % (floori(phase*12 + 0.00001)+1)


func _skeleton() -> void:
	for r in rigs:
		for limb in [r._limb_f,r._limb_b]:
			_chain(limb, [limb.shoulder, limb.elbow, limb.hand])
		for leg in [r._leg_front,r._leg_back]:
			_chain(leg, [Vector2.ZERO,leg.knee,leg.ankle])


func _chain(parent: Node2D, joints: Array) -> void:
	var points := PackedVector2Array()
	for joint in joints:
		points.append(bones.to_local(parent.to_global(joint)))
	bones.draw_polyline(points, Color("14ebfa"), 2, true)
	for point in points:
		bones.draw_circle(point,4,Color("192839"),true,-1,true)
		bones.draw_circle(point,2.5,Color("ffcc55"),true,-1,true)


func _pause() -> void:
	playing = not playing
	_pose(0)


func _step(direction := 1) -> void:
	playing = false
	_scrub(posmod(floori(phase*12+0.00001) + direction,12) / 12.0)


func _scrub(target: float) -> void:
	if target < phase:
		_reset()
	var duration: float = DURATIONS[action.selected]
	while phase < target:
		var before := phase
		phase = minf(target, phase + 1.0/(120*duration))
		_pose((phase-before)*duration)
	_pose(0)


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_SPACE:
			_pause()
		elif event.keycode in [KEY_LEFT, KEY_RIGHT]:
			_step(-1 if event.keycode == KEY_LEFT else 1)
		else:
			return
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if playing:
		var target: float = phase + delta * RATES[rate.selected] / DURATIONS[action.selected]
		if target >= 1.0 and action.selected in [0,1,2]:
			_scrub(1.0)
			phase = 0.0
		_scrub(fposmod(target,1.0))


func _test() -> void:
	playing = false
	for i in ACTIONS.size():
		action.select(i)
		_reset()
		for j in 12:
			_step()
	action.select(2)
	_reset()
	_scrub(5/12.0)
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("res://_dev/shots")
		get_viewport().get_texture().get_image().save_png("res://_dev/shots/laboratorio.png")
		if "--tiras" in OS.get_cmdline_user_args():
			if not await _strips():
				return
	print("LABORATORIO OK")
	get_tree().quit()


## 48 muestras del dibujo de Godot para revisar el movimiento fuera del editor.
func _strips() -> bool:
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().size = Vector2i(1152,648)
	await get_tree().process_frame
	# Conservar el píxel nativo del visor al ampliar un detalle de la pose.
	var crop := Rect2i(76,132,1000,380)
	for i in [1,2,3,4,5,6,9,10]:
		action.select(i)
		_reset()
		var output := Image.create_empty(crop.size.x * 6,crop.size.y * 8,false,Image.FORMAT_RGB8)
		for sample in 48:
			_scrub(sample/48.0)
			await RenderingServer.frame_post_draw
			var frame := get_viewport().get_texture().get_image()
			frame.convert(Image.FORMAT_RGB8)
			var tile := Vector2i(sample%6, floori(sample/6.0))
			output.blit_rect(frame, crop, tile * crop.size)
		if output.save_webp("res://_dev/shots/movimiento%d.webp" % i, true, 0.94) != OK:
			push_error("No se pudo guardar la tira " + ACTIONS[i])
			get_tree().quit(1)
			return false
	return true
