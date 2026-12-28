extends Node
## Escape en el menú principal, los ajustes, los créditos, el Centro de mando y una partida: nunca cierra el
## juego y siempre abre algo o vuelve atrás. Con ventana guarda capturas en _dev/shots/menu_*.png.
## No guarda perfil, partida ni configuración.

var failures := 0


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	ProfileManager.command_tour_done = true
	ProfileManager.battle_tutorial_done = true
	get_window().size = Vector2i(1600, 900)
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child(self) # sobrevive a los cambios de escena
	tree.root.add_child(self)
	tree.current_scene = null
	var menu := await _go("res://Scenes/UI/main_menu.tscn")
	await _shot("principal")
	var play: Control = menu.play_button
	_check(absf(play.get_global_rect().get_center().x - get_viewport().get_visible_rect().get_center().x) < 1.5, "JUGAR no está centrado")
	play.grab_focus()
	await _escape()
	_check(PauseMenu._overlay != null, "Escape en el menú principal no pregunta")
	await _shot("salir")
	await _escape()
	_check(PauseMenu._overlay == null and not tree.paused, "Escape no quita la pregunta")
	_check(get_viewport().gui_get_focus_owner() == play, "Al quitar la pregunta el teclado se queda sin foco")
	var settings: SettingsPanel = menu.open_settings()
	await _shot("ajustes")
	settings.open_credits()
	await _shot("creditos")
	await _escape()
	_check(is_instance_valid(settings) and not settings.is_queued_for_deletion(), "Escape en los créditos cierra también los ajustes")
	await _escape()
	_check(menu.settings == null, "Escape no cierra los ajustes")

	var camp := await _go("res://Scenes/UI/command_center.tscn")
	await _escape()
	_check(tree.current_scene == camp and PauseMenu._overlay != null, "Escape en el Centro de mando no abre el menú")
	if PauseMenu._overlay == null:
		print("abierto: confirmar=%s partida=%s ajustes=%s ficha=%s ventana activa=%s foco=%s" % [camp.is_confirm_open(), camp.is_run_menu_open(), camp.settings, camp.detail_panel.visible, get_window().has_focus(), get_viewport().gui_get_focus_owner()])
	await _shot("cuartel")
	await _escape()
	_check(PauseMenu._overlay == null, "Escape no cierra el menú del Centro de mando")
	camp.open_codex()
	await _escape()
	_check(camp.codex == null and PauseMenu._overlay == null, "Escape en el Códice no vuelve al Centro de mando")
	camp.open_specialty_tree()
	await _escape()
	_check(camp.tree_panel == null and PauseMenu._overlay == null, "Escape en las especialidades no vuelve")
	await _escape()
	PauseMenu._overlay.find_children("*", "Button", true, false)[1].pressed.emit()
	await tree.create_timer(0.1).timeout
	_check(camp.settings != null and not tree.paused, "«Ajustes» no abre los ajustes del Centro de mando")
	await _escape()
	_check(camp.settings == null, "Escape no cierra los ajustes del Centro de mando")

	GameStateManager.reset_run()
	GameStateManager.deployed_troops_data.append({"card": UnitFactory.make_recruit(), "cell": 6, "position": Vector2.ZERO})
	var battle := await _go("res://Scenes/Battle/battle.tscn")
	await _escape()
	_check(PauseMenu._overlay != null and tree.paused, "Escape en la planificación no abre la pausa")
	await _escape()
	EventBus.shop_requested.emit("equipo")
	await _escape()
	_check(PauseMenu._overlay == null and not GameStateManager.ui_blocking, "Escape no cierra la Intendencia")
	EventBus.battle_fight_started.emit()
	await tree.create_timer(0.6).timeout
	await _escape()
	_check(tree.current_scene == battle and PauseMenu._overlay != null, "Escape en combate no abre la pausa")
	await _escape()
	# Android: salir del juego en pleno combate lo deja en pausa y con el menú a la vista
	tree.root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	await tree.create_timer(0.12).timeout
	_check(tree.paused and PauseMenu._overlay != null and PauseMenu._overlay.is_inside_tree(), "Al salir de la aplicación queda parado y sin menú")
	# y «Atrás», que llega dos veces, cuenta como una
	for i in 2:
		tree.root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await tree.create_timer(0.12).timeout
	_check(PauseMenu._overlay == null and not tree.paused, "«Atrás» no cierra la pausa")
	for i in 2:
		tree.root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await tree.create_timer(0.12).timeout
	_check(PauseMenu._overlay != null, "«Atrás» abre y cierra la pausa a la vez")
	print("ESCAPE_MENU fallos=%d" % failures)
	tree.quit(1 if failures else 0)


func _go(path: String) -> Node:
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	await get_tree().create_timer(0.7).timeout
	return get_tree().current_scene


func _escape() -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = down
		Input.parse_input_event(key)
	await get_tree().create_timer(0.12).timeout


func _check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		push_error(text)


func _shot(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://_dev/shots/menu_%s.png" % id)
