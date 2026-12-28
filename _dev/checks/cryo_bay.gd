extends Node
## Bahía criogénica: encaje con el fondo y uso de todas las cápsulas, con ratón real.
## No guarda perfil ni ajustes. Con ventana y `-- --capturas` deja en _dev/shots/ bahia_vacia.png,
## bahia_completa.png y el detalle a 3,5× de la última cápsula (bahia_zoom_*.png).
const OUTPUT := "res://_dev/shots/"
## Zonas del fondo que la bahía no puede invadir (coordenadas de la sala).
const EMBLEM := Rect2(880, 140, 160, 160)
const EMBLEM_WING_X := 837.0
const JUNCTION := Rect2(775, 112, 50, 95) # codo, bridas y caja de conexión

var center: Control
var _fails := 0


func _ready() -> void:
	SettingsManager.persist = false
	ProfileManager.persist = false
	ProfileManager.dev_unlock_all = false # La prueba comienza con el hangar cerrado.
	ProfileManager.command_tour_done = true
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(100)
	ProfileManager.vault.clear()
	var window := get_tree().root
	window.mode = Window.MODE_WINDOWED
	window.borderless = true
	window.size = Vector2i(1920, 1080)
	center = preload("res://Scenes/UI/command_center.tscn").instantiate()
	center.change_scene_enabled = false
	add_child(center)
	await _frames(5)
	_check(center.tubes.size() == ProfileManager.VAULT_SIZE, "una cápsula por plaza de veterano")
	_layout()
	_check(center.hotspots.war_table.tooltip_text.begins_with("Combate ·"), "mesa de combate")
	await _hangar_closed()
	await _shot("bahia_vacia")
	await _zoom("bahia_zoom_vacia")

	for i in ProfileManager.VAULT_SIZE:
		var card: TroopCard = UnitFactory.make_recruit()
		card.unit_name = "Veterano %d" % (i + 1)
		_check(ProfileManager.store_troop(card), "se guarda el veterano %d" % (i + 1))
	_check(not ProfileManager.store_troop(UnitFactory.make_recruit()), "la bahía llena no admite otro")
	await _frames(5)
	await _shot("bahia_completa")
	await _zoom("bahia_zoom_ocupada")
	for i in center.tubes.size():
		await _open(i)
	await _hangar_open()
	await _silhouettes()
	center.back_button.activated.disconnect(center.go_main_menu)
	var exits := [0]
	center.back_button.activated.connect(func(): exits[0] += 1)
	await _click(center.back_button.get_global_transform_with_canvas() * (center.back_button.size * 0.5))
	_check(exits[0] == 1, "el cartel de SALIDA responde")
	print("CRYO_BAY ", "OK" if _fails == 0 else "FALLO (%d)" % _fails)
	get_tree().quit(1 if _fails else 0)


## Contornos visibles: sin solapes entre cápsulas ni con el emblema, la salida u otros objetos.
func _layout() -> void:
	var bodies: Array[Rect2] = []
	for tube in center.tubes:
		var bm: BitMap
		bm = tube.texture_click_mask
		var used := Rect2()
		for y in bm.get_size().y:
			for x in bm.get_size().x:
				if bm.get_bit(x, y):
					var px := Rect2(x, y, 1, 1)
					used = px if used.size == Vector2.ZERO else used.merge(px)
		used.position += tube.position
		bodies.append(used)
	var gaps: Array[float] = []
	for i in bodies.size():
		_check(not bodies[i].intersects(EMBLEM) and bodies[i].end.x <= EMBLEM_WING_X, "cápsula %d fuera del emblema %s" % [i + 1, bodies[i]])
		_check(not bodies[i].intersects(center.back_button.get_rect()), "cápsula %d fuera de la salida" % (i + 1))
		_check(not bodies[i].intersects(JUNCTION), "cápsula %d separada de la tubería" % (i + 1))
		if i > 0:
			gaps.append(bodies[i].position.x - bodies[i - 1].end.x)
	_check(gaps.min() > 0 and is_equal_approx(gaps.min(), gaps.max()), "separación regular %s" % [gaps])


## Pulsa la tapa, el cristal y la base; cada zona debe abrir la ficha de ese veterano.
func _open(i: int) -> void:
	for spot in [Vector2(106, 90), Vector2(106, 260), Vector2(60, 400), Vector2(152, 400)]:
		await _click(center.tubes[i].get_global_transform_with_canvas() * spot)
		var panel = center.detail_panel
		_check(panel.visible and panel.card == ProfileManager.vault[i], "cápsula %d responde en %s" % [i + 1, spot])
		if panel.visible:
			panel.close()
		await _frames(2)


## La baliza roja avisa al negar el paso y al entrar, no al preguntar ni al cancelar.
func _hangar_closed() -> void:
	var door: CCHotspot = center.hotspots.hangar_door
	await _click(_on_screen(door, door.size * 0.5))
	_check(door.life._remaining > 0.0, "la baliza se enciende al negar el paso")
	door.life._remaining = 0.0
	door.life._power = 0.0
	door.life.deny = 0.0
	await _frames(2)


func _hangar_open() -> void:
	var door: CCHotspot = center.hotspots.hangar_door
	await _click(_on_screen(door, door.size * 0.5))
	_check(center.is_confirm_open() and door.life._remaining == 0.0, "preguntar no enciende la baliza")
	center.close_confirm()
	await _frames(2)
	_check(door.life._remaining == 0.0, "cancelar no enciende la baliza")
	await _click(_on_screen(door, door.size * 0.5))
	await _click(_on_screen(center._confirm_yes, center._confirm_yes.size * 0.5))
	_check(not center.is_confirm_open() and door.life._remaining > 0.0, "entrar enciende la baliza")
	center._toast_box.hide()


## Lo que se dibuja fuera de la imagen fija también responde: antena de la radio y marcador rojo de la mesa.
func _silhouettes() -> void:
	for item in [["radio_station", Vector2(76, 42)], ["war_table", Vector2(597, 58)]]:
		var spot: CCHotspot = center.hotspots[item[0]]
		var count := [0]
		var tally := func() -> void: count[0] += 1
		for c in spot.activated.get_connections():
			spot.activated.disconnect(c.callable)
		spot.activated.connect(tally)
		await _click(_on_screen(spot, item[1]))
		_check(count[0] == 1, "%s responde en lo que sobresale" % item[0])


func _on_screen(node: Control, local: Vector2) -> Vector2:
	return node.get_global_transform_with_canvas() * local


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		get_viewport().push_input(move, true)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(id: String) -> void:
	if not "--capturas" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	# El cursor del sistema puede estar sobre la ventana: sin brillo de «ratón encima» en la imagen
	get_viewport().gui_disable_input = true
	for spot in center.tubes + center.hotspots.values():
		spot.set_glow(0.0, 0.01)
	await get_tree().create_timer(0.1).timeout
	await RenderingServer.frame_post_draw
	get_viewport().gui_disable_input = false
	var img := get_viewport().get_texture().get_image()
	_check(img.save_png(OUTPUT + id + ".png") == OK, "captura %s %s" % [id, img.get_size()])


## Detalle real a 3,5 píxeles por píxel de sala (se dibuja ampliada, no se escala la captura).
func _zoom(id: String) -> void:
	var before: Transform2D = center.room.get_transform()
	var zoom: Vector2 = Vector2.ONE * 3.5 / get_viewport().get_screen_transform().get_scale().x
	center.room.scale = zoom
	for part in [["_arriba", 254.0], ["_abajo", 420.0]]:
		center.room.position = center.size * 0.5 - Vector2(800, part[1]) * zoom
		await _frames(2)
		await _shot(id + part[0])
	center.room.scale = before.get_scale()
	center.room.position = before.origin
	await _frames(2)


func _check(ok: bool, what: String) -> void:
	print("✔ " if ok else "✘ ", what)
	if not ok:
		_fails += 1
