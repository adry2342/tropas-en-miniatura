extends CanvasLayer
## Solo existe si hay portadores desplegados. Pausa propia, sin alterar la velocidad.
const Art = preload("res://Scripts/UI/supply_art.gd")
const FX = preload("res://Scripts/Battle/order_fx.gd")
const INK := Color("231e32")
const HONEY := Color("ffbf30")
const ICE := Color("69e5ef")
var bar := HBoxContainer.new()
var modal: Control
var owner_unit: Node
var skill: SkillData
var selected: Node
var confirm: Button
var hint: Label
var resolving := false
var zone := Vector2.ZERO
var marker: Control
var buttons := {}

func _ready() -> void:
	layer = 52
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -10
	bar.add_theme_constant_override("separation",8)
	for u in get_tree().get_nodes_in_group("troops"):
		if not _real(u) or u.team != 0:
			continue
		for s in u.card.skills:
			if s and s.is_order() and not buttons.has(s.id):
				_badge(u,s)
	if buttons.is_empty():
		queue_free()

func _real(u) -> bool:
	return is_instance_valid(u) and not u.is_queued_for_deletion() and not u.is_dead and u.card != null and not u.has_meta("summon") and not u.has_meta("is_drag_preview") and not u.has_meta("decoy_hits")

func _portrait(parent: Control,u: Node,side: int) -> void:
	var face := TextureRect.new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size = Vector2(side,side)
	face.position = Vector2(3,3)
	parent.add_child(face)
	UiKit.mount_portrait(face,u.card,side-2)

func _badge(u: Node,s: SkillData) -> void:
	var b := Button.new()
	b.name = s.id
	b.custom_minimum_size = Vector2(62,62)
	b.focus_mode = Control.FOCUS_NONE
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state in ["normal","hover","pressed","disabled","hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(31)
		style.corner_detail = 24
		style.set_border_width_all(3)
		style.border_color = INK
		style.bg_color = Color("8492a8") if state=="disabled" else (Color("fff091") if state=="hover" else HONEY)
		style.shadow_color = Color("17102899")
		style.shadow_offset = Vector2(0,1 if "pressed" in state else 3)
		style.shadow_size = 2
		b.add_theme_stylebox_override(state,style)
	bar.add_child(b)
	b.draw.connect(func():
		var c := b.size/2
		b.draw_circle(c,24,Color("26344b"),true,-1,true)
		b.draw_arc(c,26,PI,TAU*0.94,48,Color("fff8be"),2.5,true)
		b.draw_arc(c,26,0.12,PI-0.12,48,Color("c27024"),2.5,true)
	)
	var medal := UiKit.icon_rect(Art.icon(s.id),46)
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.position = Vector2(8,8)
	medal.size = Vector2(46,46)
	b.add_child(medal)
	b.button_down.connect(func(): medal.position.y = 10)
	b.button_up.connect(func(): medal.position.y = 8)
	var remaining := maxi(0,int(GameStateManager.order_ready.get(s.id,0))-GameStateManager.current_stage)
	if remaining > 0:
		b.disabled = true
		medal.modulate.a = 0.25
		var timer := UiKit.label(str(remaining),21,Color.WHITE)
		timer.size = b.custom_minimum_size
		timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(timer)
	else:
		b.pressed.connect(_open.bind(u,s))
	b.tooltip_text = u.card.unit_name+" · "+s.display_name
	if remaining > 0:
		b.tooltip_text += " · Disponible en la ronda %d" % int(GameStateManager.order_ready[s.id])
	buttons[s.id] = [b,u]
	b.pivot_offset = b.custom_minimum_size/2
	b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b,"scale",Vector2.ONE,0.28).from(Vector2.ONE*0.6)

func _process(_dt: float) -> void:
	if get_parent().is_battle_over:
		_close()
		queue_free()
		return
	if is_instance_valid(modal):
		if not resolving and not _real(owner_unit):
			_close()
		return
	bar.visible = not get_tree().paused and not GameStateManager.ui_blocking
	for pair in buttons.values():
		pair[0].visible = _real(pair[1]) and pair[1].card.has_skill(pair[0].name)
	var available := get_viewport().get_visible_rect().size.x-18
	bar.scale = Vector2.ONE*minf(1,available/maxf(1,bar.size.x))
	bar.pivot_offset = bar.size*Vector2(0.5,1.0)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(modal):
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not resolving:
			_close()

func _exit_tree() -> void:
	if is_instance_valid(modal):
		get_tree().paused = false

func _close() -> void:
	if is_instance_valid(modal):
		modal.queue_free()
		modal = null
		get_tree().paused = false
	selected = null
	owner_unit = null

func _btn(label: String, color: Color) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(142,48)
	UiKit.style_button(b,color,INK,INK,12,6)
	return b

func _protected(u: Node) -> bool:
	return u.guard_left > 0 or u.effects.sp._shield_left > 0 or u.effects.tactics.flag_left > 0 or u.effects.tactics.swap_left > 0 or u.feign_left > 0 or u.doom_left > 0 or u.is_unseen()

func _valid(u) -> bool:
	if not _real(u) or not _real(owner_unit) or not owner_unit.card.has_skill(skill.id):
		return false
	if skill.id == "ultimo_en_pie":
		return u == owner_unit
	if skill.id == "cambio_sitio":
		if u.team != owner_unit.team or u == owner_unit:
			return false
		for actor in [u,owner_unit]:
			if actor.effects.sp._entry_left > 0 or actor.feign_left > 0 or actor._blast_time > 0 or actor._lying or actor.is_busy() or not actor.field_rect(get_tree()).grow(1).has_point(actor.global_position):
				return false
		return true
	if not owner_unit._is_valid_target(u):
		return false
	return skill.id == "tiempo_bala" or (not u.card.is_boss and not _protected(u) and not _protected(owner_unit))

func _open(u: Node,s: SkillData) -> void:
	if get_tree().paused or resolving or not _real(u) or not u.card.has_skill(s.id):
		return
	if GameStateManager.current_stage < int(GameStateManager.order_ready.get(s.id,0)):
		return
	owner_unit = u
	skill = s
	get_tree().paused = true
	bar.hide()
	modal = ColorRect.new()
	modal.color = Color("10142868")
	if s.id == "tiempo_bala":
		modal.gui_input.connect(_pick_zone)
	add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var footer := UiKit.panel(UiKit.PANEL, HONEY,16,3,10)
	modal.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	footer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	footer.offset_bottom = -8
	var box := VBoxContainer.new()
	footer.add_child(box)
	var title := UiKit.label(u.card.unit_name+"  ·  "+s.display_name,19,HONEY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	hint = UiKit.label("",15)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",12)
	box.add_child(row)
	var cancel := _btn("Cancelar",Color("b8daed"))
	cancel.pressed.connect(_close)
	row.add_child(cancel)
	confirm = _btn("Activar",HONEY)
	confirm.disabled = true
	row.add_child(confirm)
	confirm.pressed.connect(_confirm)
	var candidates := []
	for actor in get_tree().get_nodes_in_group("troops"):
		if _valid(actor):
			candidates.append(actor)
	if s.id == "ultimo_en_pie":
		_select(u)
	elif candidates.is_empty():
		hint.text = "Sin objetivo válido. No se gasta la orden."
	else:
		hint.text = "Toca un sector o un rival visible" if s.id == "tiempo_bala" else ("Elige un aliado en tierra" if s.id == "cambio_sitio" else "Elige rival · Sin jefes ni protegidos")
		var used: Array[Rect2] = []
		for actor in candidates:
			var spot := _btn("",ICE if actor.team == 0 else HONEY)
			spot.custom_minimum_size = Vector2(54,54)
			spot.size = spot.custom_minimum_size
			spot.name = "Objetivo"
			modal.add_child(spot)
			_portrait(spot,actor,48)
			spot.tooltip_text = actor.card.unit_name
			var pos: Vector2 = actor.get_global_transform_with_canvas().origin - Vector2(27,92)
			pos = pos.clamp(Vector2(5,6),modal.size-Vector2(59,206))
			for attempt in 14:
				if not used.any(func(rect: Rect2): return rect.intersects(Rect2(pos,Vector2(54,54)))):
					break
				pos.y -= 57
				if pos.y < 6:
					pos.y = modal.size.y-206
					pos.x = clampf(pos.x+58,4,modal.size.x-58)
			spot.position = pos
			used.append(Rect2(pos,Vector2(54,54)))
			spot.pressed.connect(_select.bind(actor))
	footer.move_to_front()
	footer.scale = Vector2.ONE*minf(1.0,(modal.size.x-12)/maxf(1,footer.get_combined_minimum_size().x))
	footer.pivot_offset = footer.get_combined_minimum_size()*Vector2(0.5,1)

func _pick_zone(event: InputEvent) -> void:
	if resolving or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var world: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
	if not owner_unit.field_rect(get_tree()).has_point(world):
		return
	var near: Node
	var best := 125.01
	for u in owner_unit.effects.sk._enemies():
		if _valid(u) and u.global_position.distance_to(world) < best:
			near = u
			best = u.global_position.distance_to(world)
	if near:
		_select(near)
		zone = world
		marker.position = event.position
		hint.text = "Sector elegido · Hasta dos rivales, 3 s"
	else:
		selected = null
		confirm.disabled = true
		if is_instance_valid(marker):
			marker.queue_free()
		hint.text = "Elige una zona con rivales visibles"


func _select(actor: Node) -> void:
	if not _valid(actor):
		return
	selected = actor
	zone = actor.global_position
	confirm.disabled = false
	if is_instance_valid(marker):
		marker.queue_free()
	marker = Control.new()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(marker)
	modal.move_child(marker,0)
	marker.position = actor.get_global_transform_with_canvas().origin
	marker.draw.connect(_ring.bind(marker))
	match skill.id:
		"ruleta_rusa": hint.text = actor.card.unit_name+" · 50 % de morir · Sin rescate"
		"tiempo_bala": hint.text = "Zona de "+actor.card.unit_name+" · Hasta dos rivales, 3 s"
		"cambio_sitio": hint.text = actor.card.unit_name+" · Intercambio y escudos, 2 s"
		_: hint.text = "Bandera · −20 % de daño recibido durante 4 s"

func _ring(canvas: Control) -> void:
	var r := 125.0 if skill.id=="tiempo_bala" else (180.0 if skill.id=="ultimo_en_pie" else 36.0)

	r *= get_viewport().get_canvas_transform().get_scale().x
	canvas.draw_circle(Vector2.ZERO,r,Color("ffcc3e33"))
	canvas.draw_arc(Vector2.ZERO,r,0,TAU,64,HONEY,4,true)

func _fx(at: Vector2, dest := Vector2.ZERO) -> void:
	var fx := FX.new()
	fx.order = skill.id
	fx.travel = dest-at
	get_parent().add_child(fx)
	fx.global_position = at
	fx.z_index = 32

func _confirm() -> void:
	if resolving:
		return
	if not _valid(selected) or get_parent().is_battle_over:
		_close()
		return
	resolving = true
	GameStateManager.order_ready[skill.id] = GameStateManager.current_stage+3
	GameStateManager.save_run()
	var unit := owner_unit
	var other := selected
	match skill.id:
		"ultimo_en_pie":
			_fx(unit.global_position)
			var allies: Array = unit.effects.sk._real_allies(false)
			allies.sort_custom(func(a,b): return unit.global_position.distance_squared_to(a.global_position)<unit.global_position.distance_squared_to(b.global_position))
			for a in [unit]+allies.slice(0,2):
				if a.global_position.distance_to(unit.global_position)<=180:
					a.suppressed_left = 0
					a.effects.tactics.flag_left = 4
					CombatFX.flash(get_parent(),a.global_position,HONEY,35,0.3)
		"cambio_sitio":
			_fx(unit.global_position,other.global_position)
			var here: Vector2 = unit.global_position
			unit.global_position = other.global_position
			other.global_position = here
			for a in [unit,other]:
				a.reset_physics_interpolation()
				a.effects.tactics.swap_shield = a.add_shield(a.get_max_health()*0.08)
				a.effects.tactics.swap_left = 2
		"tiempo_bala":
			_fx(zone)
			var targets := []
			for enemy in unit.effects.sk._enemies():
				if _valid(enemy) and enemy.global_position.distance_to(zone)<=125:
					targets.append(enemy)
			targets.sort_custom(func(a,b): return a.global_position.distance_squared_to(zone)<b.global_position.distance_squared_to(zone))
			for foe in targets.slice(0,2):
				foe.effects.tactics.slow_left = 3
				foe.effects.tactics.slow = 0.15 if foe.card.is_boss else 0.30
		"ruleta_rusa":
			await _duel(unit,other)
	_close()
	queue_free()

func _duel(a: Node,b: Node) -> void:
	for child in modal.get_children():
		child.hide()
	var duel := HBoxContainer.new()
	duel.add_theme_constant_override("separation",18)
	modal.add_child(duel)
	duel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	duel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	duel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var faces := []
	var drum := FX.new()
	drum.order = skill.id
	var hub := Control.new()
	hub.custom_minimum_size = Vector2(152,152)
	modal.color = Color('101428ad')
	for actor in [a,b]:
		var tile := UiKit.panel(UiKit.PANEL,HONEY,18,4,10)
		duel.add_child(tile)
		var stack := VBoxContainer.new()
		tile.add_child(stack)
		var face := UiKit.icon_rect(null,90)
		stack.add_child(face)
		UiKit.mount_portrait(face,actor.card,84)
		stack.add_child(UiKit.label(actor.card.unit_name,16))
		faces.append(tile)
		if actor == a:
			duel.add_child(hub)
			hub.add_child(drum)
			drum.position = Vector2(76,76)
	await get_tree().process_frame
	duel.pivot_offset = duel.size/2
	var fit := minf(1.0,(modal.size.x-16)/duel.size.x)
	duel.scale = Vector2.ONE*fit
	for tile in faces:
		tile.pivot_offset = tile.size/2
	var chamber := randi_range(0,5)
	await get_tree().create_timer(0.45,true,false,true).timeout
	for i in chamber+1:
		drum.turn = i
		drum.elapsed = 0
		faces[i%2].modulate = Color.WHITE
		faces[1-i%2].modulate = Color("83869d")
		faces[1-i%2].scale = Vector2.ONE
		faces[i%2].create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(faces[i%2],"scale",Vector2.ONE*1.07,0.18)
		Audio.sfx(&"ui_click")
		await get_tree().create_timer(0.34,true,false,true).timeout
	drum.fired = true
	drum.elapsed = 0
	faces[chamber%2].modulate = Color("ff906c")
	await get_tree().create_timer(0.29,true,false,true).timeout
	var loser: Node = a if chamber%2==0 else b
	var winner: Node = b if loser==a else a
	if _real(loser):
		loser.last_attacker = winner
		loser.show_text("¡BANG!",Color.ORANGE_RED,19,-18)
		loser.die()
		if _real(winner):
			winner.kills += 1
			winner.effects.on_kill(loser)
