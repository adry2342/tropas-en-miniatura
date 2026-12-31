extends Node
## Cubre las decisiones de salida de Formación sin escribir en el perfil.
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _ready() -> void:
	for manager in [ProfileManager, GameStateManager, SettingsManager]:
		manager.persist = false
	ProfileManager.dev_unlock_all = true
	ProfileManager.vault.clear()
	ProfileManager.endless_best_round = 7
	var gsm := GameStateManager
	check(gsm.endless_start(), "iniciar con Desbloquear todo")
	var roster = preload("res://Scenes/UI/endless_roster.tscn").instantiate()
	roster.change_scene_enabled = false
	add_child(roster)
	for i in 45:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://formacion.png")
	if "--disco-infinito" in OS.get_cmdline_user_args():
		var dir := OS.get_environment("ENDLESS_QA_DIR").replace("\\", "/")
		var file := ProjectSettings.globalize_path(preload("res://Scripts/Systems/endless_save.gd").path())
		var isolated := not dir.is_empty() and file.replace("\\", "/").begins_with(dir + "/")
		if isolated and not FileAccess.file_exists(file) and not FileAccess.file_exists(file + ".bak") and DirAccess.make_dir_absolute(file + ".tmp") == OK:
			gsm.persist = true
			ProfileManager.persist = true
			roster.leave()
			check(not roster._leaving and gsm.endless_active, "el fallo de guardado deja la pantalla abierta")
			var warning := get_tree().root.get_node_or_null("UiKitTapTipLayer")
			check(warning != null, "aviso de guardado fallido")
			if warning:
				warning.queue_free()
			gsm.persist = false
			ProfileManager.persist = false
			check(DirAccess.remove_absolute(file + ".tmp") == OK, "desbloquear el guardado")
			await get_tree().process_frame
		else:
			check(false, "requiere directorio de prueba aislado y vacío")
	var abandon: Button
	for button in roster._board.find_children("*", "Button", true, false):
		if button.text == "Abandonar expedición":
			abandon = button
	check(abandon != null, "hay botón para abandonar")
	if abandon:
		abandon.pressed.emit()
		await get_tree().process_frame
		var dialog: ConfirmationDialog = roster.find_children("*", "ConfirmationDialog", false, false)[0]
		check(dialog.visible and gsm.endless_active, "requiere confirmación")
		dialog.get_cancel_button().pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		check(gsm.endless_active and not roster._leaving, "cancelar mantiene la expedición")
		abandon.pressed.emit()
		await get_tree().process_frame
		dialog = roster.find_children("*", "ConfirmationDialog", false, false)[0]
		dialog.get_ok_button().pressed.emit()
		await get_tree().process_frame
		check(not gsm.endless_active and roster._leaving, "confirmar cierra la expedición")
		check(ProfileManager.endless_best_round == 7, "conserva el récord")
	print("ENDLESS_UI fallos=", failures)
	get_tree().quit(failures)
