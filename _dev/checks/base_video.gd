extends Node
## Vídeo de las animaciones de la base, pieza a pieza: en reposo, con el ratón encima y pulsada.
##   bash _dev/checks/base_video.sh   → _dev/shots/base_animaciones.mp4
## Con `-- --trozo=0|1|2` graba solo un tercio de las piezas: los tres se graban a la vez y se unen.
const SHOTS := [
	["", "Centro de mando", Rect2(0, 0, 1920, 1080)],
	["lamp", "Lámpara: parpadeo", Rect2(620, 0, 680, 382)],
	["tubo", "Cápsulas criogénicas", Rect2(20, 80, 800, 450)],
	["radio_station", "Comunicaciones: cambia de frecuencia", Rect2(-10, 580, 720, 405)],
	["war_table", "Mesa táctica", Rect2(530, 440, 880, 495)],
	["specialty_terminal", "Especialidades", Rect2(1040, 110, 720, 405)],
	["hangar_door", "Hangar: acceso negado y entrada", Rect2(1260, 10, 780, 439)],
	["archive", "Archivo", Rect2(1330, 580, 720, 405)],
	["exit_sign", "Salida", Rect2(80, 0, 480, 270)],
]
var center: Control
var title := UiKit.label("", 26, Color.WHITE)


func _ready() -> void:
	seed(4)
	var each := 6.0
	var part := -1
	for a in OS.get_cmdline_user_args():
		part = a.get_slice("=", 1).to_int()
	SettingsManager.persist = false
	ProfileManager.persist = false
	ProfileManager.command_tour_done = true
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(100)
	SettingsManager.frame.detach()
	SettingsManager.frame.queue_free()
	SettingsManager.frame = null
	ProfileManager.vault.clear()
	for i in 4:
		ProfileManager.store_troop(UnitFactory.make_recruit())
	get_viewport().gui_disable_input = true
	center = preload("res://Scenes/UI/command_center.tscn").instantiate()
	center.change_scene_enabled = false
	add_child(center)
	var back := UiKit.panel(Color(UiKit.PANEL, 0.86), UiKit.GOLD, 10, 2, 10)
	back.add_child(title)
	back.position = Vector2(20, 590)
	add_child(back)
	var list := SHOTS if part < 0 else SHOTS.slice(part * 3, part * 3 + 3)
	for shot: Array in list:
		title.text = shot[1]
		back.reset_size()
		_frame(shot[2])
		match shot[0]:
			"":
				await _wait(each)
			"lamp":
				var lamp := center.room.get_children().filter(func(n): return n.get_script() == preload("res://Scripts/UI/CommandCenter/lamp_life.gd"))[0] as Node
				for i in 2:
					await _wait(each * 0.25)
					lamp._next = 0.0
				await _wait(each * 0.25)
			"tubo":
				await _act(center.tubes[2], each, false)
				await _act(center.tubes[5], each * 0.6, true)
			"hangar_door":
				var door: CCHotspot = center.hotspots.hangar_door
				await _act(door, each * 0.8, true)
				door.life.unlocked = true
				door.set_glow_color(Color("b4dca0"))
				await _wait(1.0)
				door.set_glow(1.0)
				await _wait(1.0)
				door.life.alarm()
				await _wait(3.0)
				door.set_glow(0.0)
			_:
				await _act(center.hotspots[shot[0]], each, false)
	get_tree().quit()


## Un tercio en reposo, un tercio con el ratón encima y, al final, la pulsación o la negativa.
func _act(spot: CCHotspot, seconds: float, no: bool) -> void:
	await _wait(seconds * 0.35)
	spot.set_glow(1.0)
	await _wait(seconds * 0.35)
	if no:
		spot.refuse()
	else:
		spot.life.kick = 1.0
	await _wait(seconds * 0.3)
	spot.set_glow(0.0)


func _frame(area: Rect2) -> void:
	var zoom: float = center.size.x / area.size.x
	center.room.scale = Vector2.ONE * zoom
	center.room.position = -area.position * zoom


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
