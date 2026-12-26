extends Node
## Hoja de revisión de la base sin abrir ventanas grandes: la sala se dibuja en un SubViewport.
##   -- --sala [--ancho=1920 --alto=1080] [--llena] [--abierta]    → _dev/shots/base_sala.png
##      con --estado=confirmar|guardada|visita|visita3|aviso|rotulo se abre esa ventana encima → base_<estado>.png
##   -- --pieza=war_table [--llena] [--abierta]                    → _dev/shots/base_<pieza>.png
## La hoja de una pieza tiene cuatro casillas a 2×: en reposo, 0,6 s después, con el ratón encima y pulsada (con su negativa).
## Piezas: war_table, specialty_terminal, hangar_door, archive, radio_station, exit_sign, tubo (la tercera cápsula).
const OUT := "res://_dev/shots/"
var view := SubViewport.new()
var center: Control
var opts := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		opts[kv[0]] = kv[1] if kv.size() > 1 else "1"
	SettingsManager.persist = false
	ProfileManager.persist = false
	ProfileManager.command_tour_done = true
	SettingsManager.set_show_fps(false)
	ProfileManager.vault.clear()
	if opts.has("llena"):
		for i in ProfileManager.VAULT_SIZE:
			ProfileManager.store_troop(UnitFactory.make_recruit())
	var whole := opts.has("sala")
	view.size = Vector2i(int(opts.get("ancho", "1920")), int(opts.get("alto", "1080"))) if whole else Vector2i(3840, 2160)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.gui_embed_subwindows = true
	if whole or opts.has("estado"): # la interfaz se mide como en el juego: 1152 × 648
		view.size_2d_override = Vector2i(roundi(648.0 * view.size.x / view.size.y), 648)
		view.size_2d_override_stretch = true
	add_child(view)
	center = preload("res://Scenes/UI/command_center.tscn").instantiate()
	center.change_scene_enabled = false
	view.add_child(center)
	await _wait(0.7)
	if opts.has("abierta"):
		center.hotspots.hangar_door.life.unlocked = true
		center.hotspots.hangar_door.set_glow_color(Color("b4dca0"))
	await _wait(0.3)
	if opts.has("estado"):
		await _state(opts.estado)
	elif whole:
		view.get_texture().get_image().save_png(OUT + "base_sala.png")
	else:
		await _sheet(opts.get("pieza", "war_table"))
	get_tree().quit()


func _state(id: String) -> void:
	match id:
		"confirmar":
			center._on_war_table()
		"guardada":
			center._open_run_menu({"stage": 7, "phase": GameStateManager.PHASE_PLANNING, "node_type": GameStateManager.NORMAL_TYPE})
		"visita", "visita3":
			center._open_tour()
			if id == "visita3":
				for i in 4:
					center.get_node("CommandTour")._show(i)
		"aviso":
			center.open_tube(3)
		"rotulo":
			for i in 3:
				var move := InputEventMouseMotion.new()
				move.position = Vector2(576, 456 + i)
				view.push_input(move, true)
				await _wait(0.4)
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(OUT + "base_%s.png" % id)


func _sheet(id: String) -> void:
	var spot: CCHotspot = center.tubes[2] if id == "tubo" else center.hotspots[id]
	var area := Rect2(spot.position, spot.size).grow(26.0)
	var r := Rect2i(area.position * 2.0, area.size * 2.0)
	r = r.intersection(Rect2i(Vector2i.ZERO, view.size))
	var sheet := Image.create(r.size.x * 2, r.size.y * 2, false, Image.FORMAT_RGBA8)
	for i in 4:
		if i == 1:
			await _wait(0.6)
		elif i == 2:
			spot.set_glow(1.0)
			await _wait(0.8)
		elif i == 3:
			spot.set_glow(0.0)
			spot.life.kick = 1.0
			spot.refuse()
			await _wait(0.18)
		await RenderingServer.frame_post_draw
		var shot := view.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(shot, r, Vector2i(i % 2, i / 2) * r.size)
	sheet.save_png(OUT + "base_%s.png" % id)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
