extends Control
## Desplegables de Ajustes, órdenes de ataque (lista, efecto real y guardado) y reparto de 200 puntos.
## No guarda perfil, partida ni ajustes. Capturas (con ventana) en _dev/shots/desplegables.
const TROOP := preload("res://Scenes/Troops/troop.tscn")
const OUT := "res://_dev/shots/desplegables/"
var ok := true


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_run.call_deferred()


func _run() -> void:
	var panel := SettingsPanel.new()
	add_child(panel)
	await _wait(12)
	for item in [["video", panel._mode_opt], ["resolucion", panel._res_opt], ["fps", panel._fps_opt]]:
		var opt: OptionButton = item[1]
		opt.show_popup()
		await _wait(6)
		var popup := opt.get_popup()
		popup.set_focused_item(mini(1, popup.item_count - 1))
		await _shot(item[0])
		await _wait(3)
		_check("la lista «%s» cabe en pantalla" % item[0], Rect2(Vector2.ZERO, get_viewport_rect().size).grow(10).encloses(Rect2(popup.position, popup.size))) # la ventana incluye 9 px de sombra
		popup.hide()
	panel.queue_free()
	await _wait(3)

	# Efecto de cada orden. Rivales: delante, a media altura herido, detrás con más daño.
	var me := _unit(0, Vector2(300, 300), "rifle_francotirador")
	var front := _unit(1, Vector2(640, 300), "cuchillo")
	var hurt := _unit(1, Vector2(760, 330), "pistola")
	var rear := _unit(1, Vector2(960, 300), "bazuca")
	await _wait(3)
	hurt.health = 20.0
	var toughest: Node2D = front
	for t: Node2D in [hurt, rear]:
		if t.threat_value() > toughest.threat_value():
			toughest = t
	for want in [["strong", toughest], ["weak", hurt], ["front", front], ["back", rear]]:
		me.target = null
		me.card.target_priority = want[0]
		me.find_target()
		_check("orden «%s»" % TroopCard.ORDERS[want[0]][0], me.target == want[1])
	# Un cuchillo con «fuertes» no cruza el campo si tiene a otro delante.
	var knife := _unit(0, Vector2(560, 300), "cuchillo")
	await _wait(2)
	knife.card.target_priority = "strong"
	knife.find_target()
	_check("cuerpo a cuerpo no cruza el campo por el más fuerte", knife.target != null and knife.global_position.distance_to(knife.target.global_position) < 250.0)
	# El objetivo no baila entre dos parecidos.
	me.card.target_priority = "weak"
	me.target = hurt
	front.health = 19.0
	me.find_target()
	_check("mantiene el objetivo entre rivales parecidos", me.target == hurt)
	front.health = 5.0
	me.find_target()
	_check("cambia si otro es claramente mejor", me.target == front)
	# La cercanía solo desempata: una pistola al lado no tapa a un francotirador a tiro.
	var sniper := _unit(1, Vector2(1080, 300), "rifle_francotirador")
	var close := _unit(1, Vector2(480, 300), "subfusil")
	await _wait(2)
	me.target = null
	me.card.target_priority = "strong"
	rear.team = 0
	var strongest: Node2D = close
	for t: Node2D in [sniper, front, hurt]:
		if t.threat_value() > strongest.threat_value():
			strongest = t
	me.find_target()
	_check("«fuertes» elige al de más amenaza aunque esté lejos", me.target == strongest)
	me.effects = Effects.new(me)
	me.effects.sk.duelist = close
	me.card.target_priority = "back"
	me.find_target()
	_check("«Duelo al sol» manda sobre la orden", me.target == close)
	me.effects = null
	sniper.queue_free()
	close.queue_free()
	# Guardado: se conserva lo válido y lo desconocido pasa a Automático.
	for id: String in TroopCard.ORDERS:
		me.card.target_priority = id
		_check("guardado de «%s»" % id, ProfileManager.card_from_dict(ProfileManager.card_to_dict(me.card)).target_priority == id)
	var old: Dictionary = ProfileManager.card_to_dict(me.card)
	old.target_priority = "orden_retirada"
	_check("orden desconocida pasa a Automático", ProfileManager.card_from_dict(old).target_priority == "auto")
	old.erase("target_priority")
	_check("guardado sin orden pasa a Automático", ProfileManager.card_from_dict(old).target_priority == "auto")
	for t in [me, front, hurt, rear, knife]:
		t.queue_free()
	await _wait(2)

	# Reparto: toda tropa nueva suma 200, sin salirse del margen, y salen todas las combinaciones.
	var seen := {}
	var fair := true
	for i in 900:
		var c: TroopCard = UnitFactory.make_recruit(null, i % 3 == 1, i % 3 == 0) if i % 2 else UnitFactory.make_enemy(1)
		var damage := roundi(c.base_damage * 100.0)
		fair = fair and is_equal_approx(c.base_health + damage, 200.0) and absf(c.base_health - 100.0) <= UnitFactory.SPLIT_MAX
		seen[int(c.base_health)] = true
	_check("900 tropas nuevas suman 200", fair)
	_check("salen las 7 combinaciones", seen.size() == 7)

	var detail = preload("res://Scripts/UI/troop_detail_panel.gd").new()
	add_child(detail)
	await _wait(2)
	var card: TroopCard = UnitFactory.make_recruit(null, false, true)
	card.target_priority = "weak"
	detail.open_card(card)
	await _wait(12)
	_check("la ficha ofrece 5 órdenes", detail._orders.item_count == TroopCard.ORDERS.size() and TroopCard.ORDERS.size() == 5)
	_check("la ficha muestra la orden guardada", detail._orders.text == TroopCard.ORDERS["weak"][0])
	detail._change_priority(3)
	_check("elegir en la ficha cambia la tropa", card.target_priority == TroopCard.ORDERS.keys()[3])
	detail._orders.show_popup()
	await _wait(6)
	await _shot("ficha")
	print("DROPDOWNS ", "OK" if ok else "FALLO")
	get_tree().quit(0 if ok else 1)


func _unit(team: int, at: Vector2, weapon: String) -> Node2D:
	var c := TroopCard.new()
	c.look_id = 100
	c.weapons.assign([GameContent.find_weapon(weapon)])
	var t := TROOP.instantiate()
	t.set_meta("no_snap", true)
	t.team = team
	t.card = c
	add_child(t)
	t.global_position = at
	t.ai_enabled = false
	return t


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await get_tree().physics_frame # TroopRegistry renueva la lista de tropas en cada paso de física


func _shot(file: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _wait(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + file + ".png")


func _check(what: String, cond: bool) -> void:
	ok = ok and cond
	print("  ✔ " if cond else "  ✘ ", what)
