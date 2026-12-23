extends Node2D
## Rivales que empiezan justo encima o debajo: a los 1,8 s las armas de cerca deben pelear de lado, y nadie puede
## quedarse sin atacar. Con ventana deja además una tira de imágenes (una fila por pareja, una columna por momento).
##   res://_dev/checks/side_fights.tscn [-- --solo-medir]   No guarda nada.
const TROOP := preload("res://Scenes/Troops/troop.tscn")
## [arma del de abajo, arma del de arriba, separación vertical, ángulo máximo final en grados (0 = no se exige)]
const PAIRS := [["cuchillo", "cuchillo", 60.0, 45.0], ["cuchillo", "pistola", 60.0, 45.0], ["escopeta", "escopeta", 90.0, 52.0],
		["escopeta", "subfusil", 90.0, 52.0], ["rifle_francotirador", "ametralladora", 120.0, 0.0]]
const FRAMES := [2, 20, 45, 75, 108]
const CELL := Vector2i(230, 230)


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	SettingsManager.set_show_fps(false)
	var shots := DisplayServer.get_name() != "headless"
	RenderingServer.set_default_clear_color(Color("d9b67e"))
	var sheet := Image.create(CELL.x * FRAMES.size(), CELL.y * PAIRS.size(), false, Image.FORMAT_RGB8)
	var ok := true
	for p in PAIRS.size():
		var pair: Array = PAIRS[p]
		seed(11)
		var units: Array[Node2D] = [_unit(0, Vector2(576, 380), pair[0]), _unit(1, Vector2(578, 380 - pair[2]), pair[1])]
		await get_tree().physics_frame
		EventBus.battle_fight_started.emit()
		var before: Array[float] = [units[0].health, units[1].health]
		for f in FRAMES[-1] + 1:
			await get_tree().physics_frame
			var column := FRAMES.find(f)
			if shots and column >= 0:
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				var to_px := get_viewport().get_screen_transform() * get_canvas_transform()
				var middle := Vector2i(to_px * ((units[0].global_position + units[1].global_position) * 0.5))
				sheet.blit_rect(img, Rect2i(middle - CELL / 2, CELL), Vector2i(column, p) * CELL)
		var gap := units[1].global_position - units[0].global_position
		var angle := rad_to_deg(atan2(absf(gap.y), absf(gap.x)))
		var fought: bool = units[0].health < before[0] or units[1].health < before[1]
		var fine: bool = (pair[3] == 0.0 or angle <= pair[3]) and fought
		ok = ok and fine
		print("SIDE_FIGHTS %s/%s ángulo=%.0f° distancia=%.0f golpes=%s %s" % [pair[0], pair[1], angle, gap.length(), fought, "" if fine else "FALLO"])
		for u in units:
			u.free()
		await get_tree().physics_frame
	if shots:
		sheet.save_png("res://_dev/shots/de_lado.png")
	print("SIDE_FIGHTS ", "OK" if ok else "FALLO")
	get_tree().quit(0 if ok else 1)


func _unit(team: int, at: Vector2, weapon: String) -> Node2D:
	var card := TroopCard.new()
	card.look_id = 9324 if team else 15962
	card.level = 3
	card.base_health = 900.0 # que ninguno caiga antes de la foto
	card.weapons.assign([GameContent.find_weapon(weapon)])
	var unit := TROOP.instantiate()
	unit.set_meta("no_snap", true)
	unit.team = team
	unit.card = card
	unit.position = at
	unit.force_hit = 1
	add_child(unit)
	return unit
