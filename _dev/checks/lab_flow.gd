extends Node
## Tuberías, goteras y símbolos del laboratorio, sin tropas delante. Deja en _dev/shots/ una captura por ronda y
## tiras de instantes seguidos ampliadas. Comprueba además que el líquido se mueve y no se sale del tubo.
## Necesita ventana: godot --path . --fixed-fps 60 res://_dev/checks/lab_flow.tscn -- --partida=7
const STEP := 1.0 / 30.0
const FRAMES := 96
const PIPES := [Rect2i(200, 72, 260, 124), Rect2i(694, 44, 260, 154)]
## Puntos del campo a cada lado del tubo (pared) y en las bridas: no pueden cambiar con el tiempo.
const STILL := [Vector2(243, 77), Vector2(243, 107), Vector2(273, 130), Vector2(340, 146), Vector2(340, 176), Vector2(232, 91), Vector2(259, 126), Vector2(372, 161), Vector2(885, 47), Vector2(907, 108), Vector2(856, 63), Vector2(916, 90)]
const WET := [Vector2(249, 93), Vector2(259, 112), Vector2(263, 156), Vector2(340, 163), Vector2(400, 164), Vector2(830, 66), Vector2(889, 77), Vector2(930, 93)]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SettingsManager.persist = false
	SettingsManager.set_show_fps(false)
	var root := get_tree().root
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.size = Vector2i(2560, 1440)
	var match_seed := 7
	var tag := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--partida="):
			match_seed = int(arg.trim_prefix("--partida="))
			tag = "p%d_" % match_seed
	await get_tree().process_frame
	var ok := true
	for turn in 2:
		var map := Biome.create("laboratorio", match_seed, 1 + turn)
		add_child(map)
		await get_tree().process_frame
		map.set_process(false)
		for extra: Node2D in [map._alarm, map._claw, map._snack, map._body, map._eye, map._pupil]:
			if extra: # la alarma tiñe la pared y la pinza cruza por delante del tubo: falsearían la comprobación
				extra.hide()
		var to_px: Transform2D = root.get_screen_transform() * map._root.transform
		var strips: Array[Image] = []
		var low: Array[Color] = []
		var high: Array[Color] = []
		for p: Vector2 in STILL + WET:
			low.append(Color.WHITE)
			high.append(Color.BLACK)
		for f in FRAMES:
			map.time = 20.0 + f * STEP
			map._process(0.0)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if f == 0:
				img.save_png("res://_dev/shots/%slab_flow_%d.png" % [tag, turn])
			var n := 0
			for p: Vector2 in STILL + WET:
				var c := img.get_pixelv(Vector2i(to_px * p))
				low[n] = Color(minf(low[n].r, c.r), minf(low[n].g, c.g), minf(low[n].b, c.b))
				high[n] = Color(maxf(high[n].r, c.r), maxf(high[n].g, c.g), maxf(high[n].b, c.b))
				n += 1
			for r: Rect2i in PIPES:
				strips.append(img.get_region(Rect2i(to_px * Rect2(r))))
		for i in low.size():
			var change := maxf(high[i].r - low[i].r, maxf(high[i].g - low[i].g, high[i].b - low[i].b))
			if (i < STILL.size()) != (change < 0.02):
				ok = false
				print("  ronda %d: %s cambia %.3f y no debería ser así" % [turn, (STILL + WET)[i], change])
		for side in 2: # el flujo, cada 0,1 s, y la gotera, fotograma a fotograma
			_sheet(strips, side, 3, 6, 2, tag + "lab_flow_%d_%s" % [turn, ["izq", "der"][side]])
			_drips(strips, side, tag + "lab_drip_%d_%s" % [turn, ["izq", "der"][side]])
		map.free()
	print("LAB_FLOW ", "OK" if ok else "FALLO")
	get_tree().quit(0 if ok else 1)


func _sheet(strips: Array[Image], side: int, every: int, count: int, columns: int, id: String) -> void:
	var cell := strips[side].get_size()
	@warning_ignore("integer_division")
	var out := Image.create(cell.x * columns, cell.y * ((count + columns - 1) / columns), false, Image.FORMAT_RGB8)
	for i in count:
		@warning_ignore("integer_division")
		out.blit_rect(strips[i * every * 2 + side], Rect2i(Vector2i.ZERO, cell), Vector2i(i % columns, i / columns) * cell)
	out.save_png("res://_dev/shots/%s.png" % id)


## Franja estrecha alrededor de la gota, todos los fotogramas seguidos en filas de 32.
func _drips(strips: Array[Image], side: int, id: String) -> void:
	var cell := strips[side].get_size()
	var k := cell.x / 260.0
	var cut := Rect2i(Vector2(Vector2(44, 90) if side == 0 else Vector2(178, 46)) * k, Vector2(44, 34 if side == 0 else 108) * k)
	var out := Image.create(cut.size.x * 32, cut.size.y * 3, false, Image.FORMAT_RGB8)
	for f in FRAMES:
		@warning_ignore("integer_division")
		out.blit_rect(strips[f * 2 + side], cut, Vector2i(f % 32, f / 32) * cut.size)
	out.save_png("res://_dev/shots/%s.png" % id)
