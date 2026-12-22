extends Node
## Panel de especialidades: encaje del texto en todos los estados, compra, activación y cierre con ratón real.
## No guarda perfil ni ajustes. Con ventana y `-- --capturas` deja especialidades_*.png en _dev/shots/
## (añade `--qhd` para 2560×1440 o `--estrecha` para 1024×768).
const OUTPUT := "res://_dev/shots/"
var panel: SpecialtyTreePanel
var _suffix := ""
var _fails := 0
var _checks := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SettingsManager.persist = false
	ProfileManager.persist = false
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(100)
	var args := OS.get_cmdline_user_args()
	for size_arg in ["qhd", "estrecha"]:
		if "--" + size_arg in args:
			_suffix = "_" + size_arg
	var window := get_tree().root
	window.mode = Window.MODE_WINDOWED
	window.borderless = true
	window.size = Vector2i(2560, 1440) if "--qhd" in args else (Vector2i(1024, 768) if "--estrecha" in args else Vector2i(1280, 720))
	await _frames(3)

	# Perfil nuevo: solo el Soldado, sin medallas
	_profile(["soldado"], [], {}, 0)
	await _open()
	await _sweep("nuevo")
	panel.select_specialty("soldado")
	_check(panel.get_unlock_button() != null and panel.get_unlock_button().disabled, "sin medallas no se puede comprar")
	await _shot("especialidades_nuevo")
	panel.select_specialty("vigia")
	await _shot("especialidades_bloqueada")
	panel.free()

	# Hito cumplido: se activa a mano
	_profile(["soldado"], ["sector_1"], {}, 3)
	await _open()
	await _click(panel._list_buttons["medico"])
	_check(panel.selected_id == "medico" and panel.node_state("medico", 0) == "claimable", "el Doctor queda listo para activar")
	await _sweep("listo")
	panel.select_specialty("medico")
	await _shot("especialidades_lista")
	await _click(panel._action_button)
	_check(ProfileManager.is_specialty_unlocked("medico"), "el botón activa la especialidad")
	_check(panel.selected_rank == 1 and panel.get_unlock_button() != null, "propone la primera mejora")
	await get_tree().create_timer(0.35).timeout
	await _shot("especialidades_celebra", 0.0)
	await _click(panel._action_button)
	_check(ProfileManager.get_rank("medico") == 1 and ProfileManager.medals == 0, "compra la mejora I por 3 medallas")
	_check(panel.selected_rank == 2 and panel.get_unlock_button() == null, "la mejora II no se vende todavía")
	await _click(panel._action_button)
	_check(ProfileManager.get_rank("medico") == 1, "pulsar «Próximamente» no compra nada")
	await get_tree().create_timer(2.2).timeout
	_check(panel._cheer_t < 0.0 and not panel._tree.has_node("Threads") and is_equal_approx(panel._ribbon_len, panel._ribbon_goal), "la celebración termina")
	panel.free()

	# Todo desbloqueado, con rangos I y también rangos antiguos sin efecto
	var all: Array = GameContent.specialties().map(func(s): return s.id)
	_profile(all, [], {"soldado": 1, "medico": 1, "vigia": 1}, 999)
	await _open()
	await _sweep("completo")
	for id in all:
		panel.select_specialty(id)
		if id in ["soldado", "comunicaciones", "saboteador", "infiltrado", "mecanico"]:
			await _shot("especialidades_" + id)
	for r in SpecialtyProgression.MAX_RANK + 1:
		await _click(panel._node_buttons[r])
		_check(panel.selected_rank == r, "la ficha %d responde" % r)
	var ranks := {}
	for id in all:
		ranks[id] = SpecialtyProgression.MAX_RANK
	_profile(all, [], ranks, 0)
	await _sweep("maximo")
	panel.select_specialty("vigia")
	await _shot("especialidades_maximo")
	var closes := [0]
	panel.closed.connect(func(): closes[0] += 1)
	await _click(panel._board.get_node("CloseButton"))
	await _frames(2)
	_check(closes[0] == 1 and not is_instance_valid(panel), "la ✕ cierra el panel")

	# En su sitio: se abre desde el Centro de mando y Esc vuelve al cuartel, no al menú
	ProfileManager.command_tour_done = true
	var center: Control = preload("res://Scenes/UI/command_center.tscn").instantiate()
	center.change_scene_enabled = false
	add_child(center)
	await _frames(5)
	panel = center.open_specialty_tree()
	await get_tree().create_timer(0.5).timeout
	await _shot("especialidades_cuartel")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	get_viewport().push_input(esc)
	await _frames(3)
	_check(center.tree_panel == null and is_instance_valid(center), "Esc cierra el panel y deja el cuartel")
	print("SPECIALTY_PANEL comprobaciones=%d fallos=%d" % [_checks, _fails])
	get_tree().quit(1 if _fails else 0)


func _profile(open: Array, milestones: Array, ranks: Dictionary, medals: int) -> void:
	ProfileManager.dev_unlock_all = false
	ProfileManager.all_specialties_unlocked = false
	ProfileManager.unlocked_specialties.assign(open)
	ProfileManager.milestones.assign(milestones)
	ProfileManager.specialty_ranks = ranks.duplicate()
	ProfileManager.medals = medals


func _open() -> void:
	panel = SpecialtyTreePanel.new()
	add_child(panel)
	await get_tree().create_timer(0.5).timeout


## Cada especialidad y cada nodo: ningún texto puede salirse de su tarjeta, del mapa ni pisar otra ficha.
func _sweep(state: String) -> void:
	for sp in GameContent.specialties():
		panel.select_specialty(sp.id)
		for r in SpecialtyProgression.MAX_RANK + 1:
			panel.select_node(r)
			await _frames(2)
			var where := "%s · %s · nodo %d" % [state, sp.id, r]
			for text in [panel._info_text, panel._node_text]:
				var card: Control = text.get_parent()
				_check(text.position.y + text.size.y <= card.size.y - 9.5, "%s cabe (%.0f de %.0f) en %s" % [card.name, text.position.y + text.size.y, card.size.y - 10, where])
				_check(text.position.x + text.size.x <= card.size.x - 12, "%s sin desbordar a lo ancho en %s" % [card.name, where])
			if panel._action_medal.visible:
				var medal: Rect2 = panel._action_medal.get_rect()
				_check(Rect2(Vector2.ZERO, panel._action_button.size).encloses(medal) and medal.position.x > panel._action_button.size.x * 0.5, "la medalla va dentro del botón, tras el precio, en " + where)
			_check(panel._dossier_name.get_minimum_size().x + panel._info_text.position.x < panel._weapons.position.x + panel._weapons.size.x - panel._weapons.get_combined_minimum_size().x, "el nombre no pisa las armas de " + sp.id)
			_check(panel._dossier_status.get_minimum_size().x <= panel._dossier_status.size.x, "«%s» cabe bajo la peana" % panel._dossier_status.text)
			for tag in panel._node_tags:
				var box: Rect2 = tag.get_rect()
				_check(box.end.y < panel.SHEET_A.position.y and box.size.x <= 150.5, "nombre %s sobre el fieltro %s en %s" % [tag.name, box, where])
				for b in panel._node_buttons:
					_check(not b.get_rect().grow(-3).intersects(box), "cartel %s sin pisar %s en %s" % [tag.name, b.name, where])
	for id in panel._list_buttons:
		var b: Button = panel._list_buttons[id]
		for n in ["NameLabel", "StatusLabel"]:
			var l: Label = b.get_node(n)
			_check(not l.visible or l.position.x + l.get_minimum_size().x <= b.size.x - 4, "«%s» cabe en la lista" % l.text)


func _click(target: Control) -> void:
	var at := target.get_global_transform_with_canvas() * (target.size * 0.5)
	for down in [true, false]:
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		get_viewport().push_input(move, true)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(id: String, wait := 0.9) -> void:
	if not "--capturas" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_check(img.save_png(OUTPUT + id + _suffix + ".png") == OK, "captura " + id)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("✘ ", what)
