extends Control
# Las zonas siguen la transformación de la sala, incluidas las franjas laterales.
const STEPS := [
	["Mesa táctica", "Aquí empieza la acción. Pulsa la mesa del centro, confirma la operación y elige a tu primer recluta.", Rect2(634,506,760,352)],
	["Radio de ajustes", "La radio de abajo a la izquierda abre los ajustes. Aquí puedes cambiar la resolución y el modo de pantalla. En Interfaz podrás repetir esta visita.", Rect2(48,686,389,280)],
	["Archivo de campaña", "Abre el libro de abajo a la derecha para consultar el Códice. Sus pestañas explican las habilidades, los objetos, las armas y las especialidades.", Rect2(1430,640,447,355)],
	["Especialidades", "En este terminal puedes explorar las ramas de especialización. Cumple los objetivos para desbloquearlas y usa tus medallas para subir de rango.", Rect2(1140,71,376,435)],
	["Acceso restringido", "¿Esa puerta? Ni yo tengo autorización para contarte qué hay detrás. Pero fíjate en lo que tenemos al otro lado de la sala…", Rect2(1540,70,354,468)],
	["Bahía criogénica", "Al vencer al jefe final puedes guardar a un soldado como veterano. Conservará su equipo y habilidades entre partidas. Pulsa su cápsula para ver su ficha.", Rect2(30,100,796,436)]
]
var room: Control
var step := -1
var panel: PanelContainer
var heading: Label
var copy: Label
var hint: Label
var number: Label
var back: Button
var skip: Button
var forward: Button
var guide := TroopRig.new()
var clock := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	panel = UiKit.panel(UiKit.BG,UiKit.GOLD,18,3,18)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	panel.add_child(row)
	var portrait := UiKit.panel(Color("2e5168"),Color("548a9c"),14,2,4)
	portrait.custom_minimum_size = Vector2(108,126)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(portrait)
	portrait.add_child(guide)
	guide.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	guide.configure(110,false,false,723,"",false)
	guide.position = Vector2(54,63)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",7)
	row.add_child(col)
	number = UiKit.label("",13,Color("91e7e0"))
	heading = UiKit.label("",28,UiKit.GOLD)
	copy = UiKit.wrap_label("",16,UiKit.TEXT,494)
	hint = UiKit.wrap_label("",16,UiKit.GOLD,494)
	for line in [number,heading,copy,hint]:
		col.add_child(line)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation",10)
	col.add_child(buttons)
	skip = _button(buttons,"Saltar tutorial",false)
	buttons.add_spacer(false)
	back = _button(buttons,"Anterior",false)
	forward = _button(buttons,"Ver tutorial",true)
	skip.pressed.connect(_finish)
	back.pressed.connect(func(): _show(step-1))
	forward.pressed.connect(func(): _show(step+1))
	panel.resized.connect(_place)
	resized.connect(_place)
	_show(-1)
	UiKit.pop(panel)

func _button(box: Control, caption: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(158 if primary else 146,42)
	b.add_theme_font_size_override("font_size",16)
	UiKit.style_button(b,Color("d6541a") if primary else UiKit.PANEL_2,UiKit.GOLD if primary else UiKit.BORDER,Color.WHITE,10)
	box.add_child(b)
	return b

func _show(index: int) -> void:
	if index >= STEPS.size():
		_finish()
		return
	step = maxi(-1,index)
	var last := step == STEPS.size()-1
	back.visible = step >= 0
	skip.visible = not last
	hint.visible = last
	if step < 0:
		number.text = "CENTRO DE MANDO"
		heading.text = "¡Bienvenido al cuartel!"
		copy.text = "¿Te enseño la sala? En seis paradas verás dónde iniciar una partida, consultar tu equipo y guardar a tus veteranos."
		forward.text = "Ver tutorial"
	else:
		number.text = "VISITA AL CUARTEL    %02d / %02d" % [step+1,STEPS.size()]
		heading.text = STEPS[step][0]
		copy.text = STEPS[step][1]
		if OS.has_feature("mobile"):
			copy.text = copy.text.replace("cambiar la resolución y el modo de pantalla", "cambiar el volumen y el tamaño de la interfaz")
		hint.text = "Seis cápsulas… ¿Qué pasará cuando las llenes todas?"
		forward.text = "¡Entendido!" if last else "Siguiente"
	# Tres líneas siempre: así «Siguiente» no se mueve de debajo del dedo de una parada a otra.
	copy.custom_minimum_size.y = 3.0*copy.get_line_height() if step >= 0 else 0.0
	panel.reset_size()
	_place()
	forward.grab_focus()
	queue_redraw()

func _place() -> void:
	if not panel:
		return
	var k := minf(1.0,minf(size.x/700.0,size.y/545.0))
	panel.scale = Vector2.ONE*k
	var extent := panel.size*k
	panel.position = (size-extent)*0.5
	if step >= 0:
		panel.position.y = size.y - extent.y - 16.0 if step >= 3 else 16.0
	queue_redraw()

func _process(dt: float) -> void:
	clock += dt
	guide.animate(dt,false,0.0,false)
	if step >= 0:
		queue_redraw()

func _draw() -> void:
	var dim := Color("071225c9")
	if step < 0:
		draw_rect(Rect2(Vector2.ZERO,size),dim)
		return
	var r: Rect2 = room.get_transform() * STEPS[step][2]
	r = r.grow(4.0).intersection(Rect2(Vector2.ZERO,size))
	draw_rect(Rect2(0,0,size.x,r.position.y),dim)
	draw_rect(Rect2(0,r.end.y,size.x,size.y-r.end.y),dim)
	draw_rect(Rect2(0,r.position.y,r.position.x,r.size.y),dim)
	draw_rect(Rect2(r.end.x,r.position.y,size.x-r.end.x,r.size.y),dim)
	draw_rect(r,Color(UiKit.GOLD,0.24),false,9.0+sin(clock*4.0)*3.0,true)
	draw_rect(r,UiKit.GOLD,false,3,true)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_LEFT,KEY_RIGHT]:
			get_viewport().set_input_as_handled()
			_show(step+(1 if event.keycode==KEY_RIGHT else -1))

func _finish() -> void:
	var pm = get_node_or_null("/root/ProfileManager")
	if pm and not pm.command_tour_done:
		pm.command_tour_done = true
		pm.save_profile()
	hide()
	queue_free()
