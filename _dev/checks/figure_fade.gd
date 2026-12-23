extends Node2D
## Una figura a medio fundir debe verse como la figura opaca mezclada con el fondo: sin cabeza bajo el pelo
## ni brazos bajo la chaqueta. Necesita ventana; deja la tira en _dev/shots.
const BG := Color("3b4a66")


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	RenderingServer.set_default_clear_color(BG)
	var strip: Array[Image] = []
	var ok := true
	var unit := _unit()
	add_child(unit)
	strip.append(await _shot())
	unit.fade_to(0.5)
	strip.append(await _shot())
	unit.fade_to(1.0)
	strip.append(await _shot())
	unit.modulate.a = 0.5 # como se hacía antes
	strip.append(await _shot())
	unit.free()
	# Baja por disparo en la cabeza: la herida también se funde.
	unit = _unit()
	add_child(unit)
	unit.rig.mark_hit("head")
	unit.rig._hit_stain.scale = Vector2.ONE
	strip.append(await _shot())
	unit.fade_to(0.5)
	strip.append(await _shot())
	unit.free()
	var limits := [[0, 1, "tropa"], [0, 3, "método antiguo"], [4, 5, "herida en la cabeza"]]
	for l in limits:
		var worst := _error(strip[l[0]], strip[l[1]])
		var good: bool = worst < 0.12
		print("  %s: diferencia máxima %.3f" % [l[2], worst])
		if l[2] != "método antiguo":
			ok = ok and good
		else:
			ok = ok and not good # la prueba tiene que ser capaz de ver el fallo
	ok = ok and _error(strip[0], strip[2], 1.0) < 0.02
	var out := Image.create(200 * strip.size(), 200, false, Image.FORMAT_RGBA8)
	for i in strip.size():
		out.blit_rect(strip[i], Rect2i(0, 0, 200, 200), Vector2i(200 * i, 0))
	DirAccess.make_dir_recursive_absolute("res://_dev/shots")
	out.resize(out.get_width() * 2, 400, Image.INTERPOLATE_LANCZOS)
	out.save_png("res://_dev/shots/fundido_figura.png")
	print("FIGURE_FADE ", "OK" if ok else "FALLO")
	get_tree().quit(0 if ok else 1)


func _unit() -> Node2D:
	var c := TroopCard.new()
	c.look_id = 6729
	c.weapons.assign([GameContent.find_weapon("ametralladora")])
	var t: Node2D = preload("res://Scenes/Troops/troop.tscn").instantiate()
	t.set_meta("no_snap", true)
	t.card = c
	t.position = Vector2(100, 100)
	t.scale = Vector2.ONE * 1.6
	t.process_mode = Node.PROCESS_MODE_DISABLED
	return t


func _shot() -> Image:
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var k := img.get_width() / get_viewport_rect().size.x
	img = img.get_region(Rect2i(0, 0, roundi(200 * k), roundi(200 * k)))
	img.convert(Image.FORMAT_RGBA8)
	img.resize(200, 200, Image.INTERPOLATE_BILINEAR)
	return img


## Mayor diferencia media por bloque de 6 px frente a mezclar la imagen opaca con el fondo.
func _error(solid: Image, faded: Image, alpha := 0.5) -> float:
	var worst := 0.0
	for by in range(0, 198, 6):
		for bx in range(0, 198, 6):
			var sum := 0.0
			for y in 6:
				for x in 6:
					var want := BG.lerp(solid.get_pixel(bx + x, by + y), alpha)
					var got := faded.get_pixel(bx + x, by + y)
					sum += maxf(absf(want.r - got.r), maxf(absf(want.g - got.g), absf(want.b - got.b)))
			worst = maxf(worst, sum / 36.0)
	return worst
