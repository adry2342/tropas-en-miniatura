extends Node
## Hoja con los ocho mapas en sus dos rondas y coste de cada uno. Necesita ventana.
var ok := true


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SettingsManager.persist = false
	SettingsManager.set_show_fps(false)
	var root := get_tree().root
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.size = Vector2i(1600, 900)
	var match_seed := 3
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--partida="):
			match_seed = int(arg.trim_prefix("--partida="))
		elif arg.begins_with("--ventana="):
			var wh := arg.trim_prefix("--ventana=").split("x")
			root.size = Vector2i(int(wh[0]), int(wh[1]))
	await get_tree().process_frame
	var cell := Vector2i(root.size * 400 / root.size.x)
	var sheet := Image.create(cell.x * 4, cell.y * 4, false, Image.FORMAT_RGB8)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for m in Biome.MAPS.size():
		for turn in 2:
			if not ResourceLoader.exists("res://Scripts/Battle/Biomes/%s.gd" % Biome.MAPS[m]):
				print("MAPA %s: falta" % Biome.MAPS[m])
				ok = false
				continue
			var t0 := Time.get_ticks_usec()
			var map := Biome.create(Biome.MAPS[m], match_seed, 1 + turn)
			add_child(map)
			var load_ms := (Time.get_ticks_usec() - t0) / 1000.0
			var gpu := 0.0
			var cpu := 0.0
			for i in 50:
				await get_tree().process_frame
				if i >= 20:
					gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()) / 30.0
					cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) / 30.0
			var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			print("MAPA %s/%d carga=%.0f ms gpu=%.2f ms cpu=%.2f ms dibujos=%d nodos=%d" % [
					Biome.MAPS[m], turn, load_ms, gpu, cpu, calls, map.find_children("*", "", true, false).size()])
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			@warning_ignore("integer_division")
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i((m % 2) * 2 + turn, m / 2) * cell)
			map.free()
	sheet.save_png("res://_dev/shots/mapas.png")
	print("MAPS_SHEET ", "OK" if ok else "FALLO")
	get_tree().quit(0 if ok else 1)
