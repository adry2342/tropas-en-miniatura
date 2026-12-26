extends Node2D
## Tira del lazo de Carne de cañón: lanzamiento, cadena, reposo y golpe repartido. Cada fila es un instante; a la izquierda el
## protegido y a la derecha su protector. Guarda _dev/shots/lazo.png. No toca el perfil.
## --enemigo: la versión del otro bando. --pelicula: además, un fotograma cada 0,04 s en _dev/shots/lazo/.
const TROOP := preload("res://Scenes/Troops/troop.tscn")
const MOMENTS := [0.12, 0.28, 0.46, 0.60, 0.95, 2.0, 3.08, 3.20, 3.34]
const HIT := 3.0
const CELL := Vector2i(420, 170)


func _ready() -> void:
	for a: Node in [ProfileManager, GameStateManager, SettingsManager]:
		a.persist = false
	if DisplayServer.get_name() == "headless":
		print("GUARD_BOND necesita ventana: sin ella no hay nada que capturar")
		get_tree().quit()
		return
	get_window().size = Vector2i(840, 340)
	var bg := ColorRect.new()
	bg.color = Color("c9a56a")
	bg.size = Vector2(2000, 2000)
	bg.z_index = -10
	add_child(bg)
	var pair: Array[Node2D] = []
	for i in 2:
		var t: Node2D = TROOP.instantiate()
		var c := UnitFactory.make_recruit()
		c.look_id = [15962, 23593][i]
		c.weapons.assign([GameContent.find_weapon(["escopeta", "rifle_francotirador"][i])])
		add_child(t)
		t.team = 1 if "--enemigo" in OS.get_cmdline_user_args() else 0
		t.setup(c)
		t.position = [Vector2(330, 95), Vector2(90, 65)][i]
		pair.append(t)
	await get_tree().process_frame
	var bond := GuardBond.tie(pair[0], pair[1])
	pair[1].guard_bond = bond
	bond.set_process(false)
	var strip := Image.create(CELL.x * 2 * 3, CELL.y * 2 * 3, false, Image.FORMAT_RGBA8)
	get_window().content_scale_size = CELL
	var clock := 0.0
	var shown := 0
	var film := "--pelicula" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://_dev/shots/lazo")
	while shown < MOMENTS.size() or (film and clock < 4.0):
		bond._process(0.01)
		clock += 0.01
		if absf(clock - HIT) < 0.004:
			bond.absorb()
		if film and roundi(clock * 100.0) % 4 == 0:
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://_dev/shots/lazo/%03d.png" % roundi(clock * 25.0))
		if shown < MOMENTS.size() and clock >= MOMENTS[shown]:
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.resize(CELL.x * 2, CELL.y * 2)
			@warning_ignore("integer_division")
			strip.blit_rect(img, Rect2i(Vector2i.ZERO, CELL * 2), Vector2i(shown % 3, shown / 3) * CELL * 2)
			shown += 1
	strip.save_png("res://_dev/shots/lazo.png")
	print("GUARD_BOND OK")
	get_tree().quit()
