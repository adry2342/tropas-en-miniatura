extends Node
## Verifica el arte registrado, incluso el de los veteranos. Con --capturas también guarda
## una galería y la última ficha de cada página en _dev/shots, fuera del repositorio.
const Art := preload("res://Scripts/UI/supply_art.gd")
const OUTPUT := "res://_dev/shots/"
var errors := 0
var icons: Dictionary[String, Texture2D] = {}


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1


func _run() -> void:
	ProfileManager.persist = false
	ProfileManager.dev_unlock_all = false
	ProfileManager.all_specialties_unlocked = false
	ProfileManager.unlocked_specialties = ["soldado"]
	var root := get_tree().root
	var ids: Array[String] = []
	for group in [GameContent.items(), GameContent._TRIAL_ITEMS, GameContent.specialties(), GameContent.skills(), GameContent._LEGACY_SKILLS]:
		for entry in group:
			ids.append(entry.id)
	ids.append_array(["recluta", "peek", "affinity", "health", "damage", "normal", "locked", "unlocked", "training", "medal", "badge_damage", "badge_tank", "badge_speed", "badge_utility"])
	var designs := {}
	for id in ids:
		var texture := Art.icon(id)
		_check(texture != null, "Falta arte para " + id)
		if not texture:
			continue
		var img := texture.get_image()
		var rect := img.get_used_rect()
		_check(img.has_mipmaps(), "Sin mipmaps en " + id)
		_check(rect.has_area(), "Imagen vacía en " + id)
		_check(rect.position.x > 0 and rect.position.y > 0 and rect.end.x < img.get_width() and rect.end.y < img.get_height(), "Recorte en %s %s" % [id, rect])
		var fingerprint := hash(img.get_data())
		_check(not designs.has(fingerprint), "Dibujo repetido en %s y %s" % [id, designs.get(fingerprint, "")])
		designs[fingerprint] = id
		icons[id] = texture
	print("Iconos revisados: ", icons.size())
	var capture := "--capturas" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if capture:
		SettingsManager.persist = false
		SettingsManager.set_show_fps(false)
		SettingsManager.set_ui_scale(100)
		root.mode = Window.MODE_WINDOWED
		if "--qhd" in OS.get_cmdline_user_args():
			root.borderless = true
			root.size = Vector2i(2560, 1440)
		else:
			root.size = Vector2i(1280, 720)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
		var gallery := GridContainer.new()
		gallery.columns = 10
		gallery.position = Vector2(64, 9)
		gallery.add_theme_constant_override("h_separation", 36)
		gallery.add_theme_constant_override("v_separation", 0)
		root.add_child(gallery)
		for id in icons:
			gallery.add_child(UiKit.icon_rect(icons[id], 70))
		await _capture("galeria")
		gallery.free()
	var panel := CodexPanel.new()
	root.add_child(panel)
	while panel.is_turning():
		await get_tree().process_frame
	for n in panel.spread_count():
		panel._show_spread(n)
		for button in panel.get_tiles():
			var entry: Resource = button.get_meta("entry")
			_check(button.icon != null, "Casilla vacía " + entry.id)
			button.pressed.emit()
			await _bounds(panel, entry.id)
			_check(button.icon == panel._detail_tex.texture, "La ficha difiere de la casilla " + entry.id)
			if entry is WeaponData:
				var stats := panel._detail_stats
				if entry.id == "escopeta":
					_check(stats.get_child(1).text == "5 × 4,5" and stats.get_child(3).text == "0,75 disparos/s", "Redondeo de la escopeta")
				if entry.id == "cuchillo":
					_check(stats.get_child_count() == 8 and stats.get_child(3).text.ends_with("golpes/s"), "Datos de arma de fuego en el cuchillo")
				if capture and entry.id in ["escopeta","rifle_francotirador","cuchillo"]:
					await _capture("codice_" + entry.id)
			if entry is SkillData:
				_check(panel._detail_badge.visible and panel._detail_badge.category == entry.category, "Distintivo incorrecto en " + entry.id)
		if capture:
			await _capture("codice_%d" % n)
	ProfileManager.all_specialties_unlocked = true
	panel._show_spread(panel.first_spread_of(3))
	for button in panel.get_tiles():
		var entry: Resource = button.get_meta("entry")
		button.pressed.emit()
		_check(panel._detail_name.text == entry.display_name, "Especialidad oculta " + entry.id)
		await _bounds(panel, entry.id)
		if capture and entry.id == "comunicaciones":
			await _capture("codice_abierto")
	for chapter in [0,2,1,3]:
		panel.show_tab(chapter)
		while panel.is_turning():
			await get_tree().process_frame
		_check(panel.current_spread() == panel.first_spread_of(chapter), "Error al pasar a " + str(chapter))
	print("Páginas revisadas: %d. Errores: %d" % [panel.spread_count(), errors])
	panel.free()
	var shop := preload("res://Scripts/UI/recruit_shop.gd").new()
	var summary := preload("res://Scripts/UI/game_over_panel.gd").new()
	var cards := HBoxContainer.new()
	cards.position = Vector2(30, 18)
	root.add_child(cards)
	for id in ["medico", "comunicaciones", "soldado", ""]:
		var test_card := UnitFactory.make_recruit()
		test_card.specialty = GameContent.find_specialty(id) if id else null
		var column := VBoxContainer.new()
		cards.add_child(column)
		var shop_card := UiKit.make_recruit_card(test_card)
		var box: VBoxContainer = shop_card.get_meta("box")
		shop._frame_weapon_badge(box)
		_check(box.get_child(0).get_child(1) is PanelContainer, "Falta marco del arma")
		column.add_child(shop_card)
		var veteran := summary._small_card_button(test_card, "Guardar")
		veteran.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(veteran)
	if capture:
		await _capture("tarjetas")
	cards.free()
	shop.free()
	summary.free()
	if capture:
		var terminal := SpecialtyTreePanel.new()
		root.add_child(terminal)
		await _capture("terminal")
		terminal.free()
		var detail := preload("res://Scripts/UI/troop_detail_panel.gd").new()
		root.add_child(detail)
		var card := UnitFactory.make_recruit()
		card.unit_name = "Álex"
		card.specialty = GameContent.find_specialty("soldado")
		card.items.assign([GameContent.find_item("chaleco_tactico"), GameContent.find_item("granada"), GameContent.find_item("botiquin")])
		card.ammo = GameContent.find_item("balas_venenosas")
		card.skills.assign([GameContent.find_skill("bala_rebote"), GameContent.find_skill("segunda_piel"), GameContent.find_skill("trampas"), GameContent.find_skill("efecto_mariposa")])
		detail.open_card(card)
		await _capture("ficha")
		card.pending_offers.assign([{"type":"skill", "resource": GameContent.find_skill("inercia")}, {"type":"item", "resource":GameContent.find_item("granada_cegadora")}])
		detail.level_up_choice.open(card)
		await _capture("ascenso")
		detail.free()
	get_tree().quit(1 if errors else 0)


func _bounds(panel: CodexPanel, id: String) -> void:
	# Los contenedores ajustan sus mínimos al final del fotograma.
	await get_tree().process_frame
	await get_tree().process_frame
	var card := panel._detail_card.get_global_rect()
	var footer := panel._page_num_r.get_global_rect()
	var page := panel._right.get_global_rect()
	_check(card.end.y < footer.position.y - 5, "Pie invadido en %s por %.1f" % [id,card.end.y - footer.position.y])
	_check(page.encloses(card), "Ficha fuera de la página en " + id)


func _capture(id: String) -> void:
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_png(OUTPUT + id + ".png") == OK, "No se pudo guardar " + id)
