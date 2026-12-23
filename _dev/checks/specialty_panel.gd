extends Node
## Blíster de especialidades: encaje del texto en todos los estados, compra, activación y cierre con ratón real.
## No guarda perfil ni ajustes. Con ventana y `-- --capturas` deja especialidades_*.png en _dev/shots/
## (añade `--qhd` para 2560×1440, `--estrecha` para 1024×768 o `--ancha` para 1680×720; `--rapido` omite el repaso).
const OUTPUT := "res://_dev/shots/"
const LONG := ["", "Entra en guardia tras 1 s sin moverse en lugar de 1,2 s.",
	"Conserva la guardia 0,8 s al moverse: puede recolocarse sin perder los 50 de alcance ni los 10 de precisión que gana por estar quieto.",
	"El disparo de reacción frena al enemigo: pierde 35 de movilidad durante 1,5 s. Solo una vez por cada enemigo que entra en su alcance hoy.",
	"Contra enemigos marcados o suprimidos, la reacción hace 20 de daño adicional y vuelve a estar lista a los 0,25 s en lugar de a los 0,8 s."]
var panel: SpecialtyTreePanel
var _suffix := ""
var _fails := 0
var _checks := 0
var _smallest := 99


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SettingsManager.persist = false
	ProfileManager.persist = false
	SettingsManager.set_show_fps(false)
	SettingsManager.set_ui_scale(100)
	var args := OS.get_cmdline_user_args()
	for size_arg in ["qhd", "estrecha", "ancha"]:
		if "--" + size_arg in args:
			_suffix = "_" + size_arg
	var window := get_tree().root
	window.mode = Window.MODE_WINDOWED
	window.borderless = true
	window.size = {"_qhd": Vector2i(2560, 1440), "_estrecha": Vector2i(1024, 768), "_ancha": Vector2i(1680, 720)}.get(_suffix, Vector2i(1280, 720))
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
	_profile(["soldado"], ["sector_1"], {}, 4)
	await _open()
	await _click(panel._cromos["medico"])
	_check(panel.selected_id == "medico" and panel.node_state("medico", 0) == "claimable", "el Doctor queda listo para activar")
	await _sweep("listo")
	panel.select_specialty("medico")
	_check(panel.get_unlock_button() == null, "sin activar no se venden mejoras")
	await _shot("especialidades_lista")
	await _click(panel._claim_button)
	_check(ProfileManager.is_specialty_unlocked("medico"), "el botón activa la especialidad")
	_check(panel.get_unlock_button() == panel._slots[0].foot and not panel._claim_button.is_visible_in_tree(), "propone la primera mejora")
	await get_tree().create_timer(1.2).timeout
	await _click(panel._slots[1].foot)
	_check(ProfileManager.get_rank("medico") == 0, "las mejoras se compran en orden")
	var before: float = panel._slots[0].foot.position.y
	await _click(panel._slots[0].foot)
	_check(ProfileManager.get_rank("medico") == 1 and ProfileManager.medals == 1, "compra la mejora I por 3 medallas")
	_check(is_equal_approx(before, panel._slots[0].foot.position.y), "nada se mueve de sitio al comprar")
	await _shot("especialidades_cae", 0.1)
	await get_tree().create_timer(0.3).timeout
	await _shot("especialidades_celebra", 0.0)
	await _click(panel._slots[1].foot)
	_check(ProfileManager.get_rank("medico") == 1 and ProfileManager.medals == 1, "sin medallas suficientes no compra nada")
	await get_tree().create_timer(2.2).timeout
	_check(panel._cheer_t < 0.0 and panel._drop_rank == -1 and panel._card.rotation == 0.0, "la celebración termina")
	panel.free()

	# Todo desbloqueado, con rangos intermedios
	var all: Array = GameContent.specialties().map(func(s): return s.id)
	_profile(all, [], {"soldado": 1, "medico": 1, "vigia": 1, "mecanico": 3, "infiltrado": 2}, 999)
	await _open()
	await _sweep("completo")
	for id in all:
		panel.select_specialty(id)
		await _shot("especialidades_" + id)
	var ranks := {}
	for id in all:
		ranks[id] = SpecialtyProgression.MAX_RANK
	_profile(all, [], ranks, 0)
	await _sweep("maximo")
	panel.refresh()
	_check(panel.get_unlock_button() == null, "con todo conseguido no queda nada a la venta")
	panel.select_specialty("vigia")
	await _shot("especialidades_maximo")

	# Textos de la extensión máxima prevista en las cuatro mejoras (140 caracteres) y en la pasiva (330)
	for id in all:
		for r in range(1, SpecialtyProgression.MAX_RANK + 1):
			var node := SpecialtyProgression.node(id, r)
			node.name = ["", "Alerta temprana", "Vigilancia móvil", "Disparo de freno", "Vigilancia cruzada"][r]
			node.description = LONG[r]
			node.passive = LONG[1] + " " + LONG[2] + " " + LONG[3]
			node.effects = {"prueba": {}}
	_profile(all, [], {"soldado": 1, "medico": 2, "vigia": 3, "mecanico": 4, "infiltrado": 4, "saboteador": 4, "comunicaciones": 4}, 6)
	await _sweep("largo")
	for id in all:
		panel.select_specialty(id)
		await _shot("especialidades_largo_" + id)
	_profile(["soldado"], ["sector_1"], {}, 0)
	await _sweep("largo sin conseguir")
	panel.select_specialty("saboteador")
	await _shot("especialidades_largo_bloqueada")
	_profile(all, [], ranks, 0)

	panel.select_specialty("vigia")
	# Cambiar el tamaño de la ventana rehace el reparto sin perder la selección
	var size_before := window.size
	window.size = Vector2i(1000, 800)
	await _frames(4)
	_check(panel.selected_id == "vigia", "conserva la especialidad al cambiar la ventana")
	await _sweep("ventana 5:4")
	SpecialtyProgression.reset_trees()
	window.size = size_before
	await _frames(4)
	var closes := [0]
	panel.closed.connect(func(): closes[0] += 1)
	await _click(panel._frame.get_node("CloseButton"))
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
	print("letra más pequeña: %d px" % _smallest)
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


## Cada especialidad: ningún texto puede salirse de su hueco, pisar a otro ni bajar de 12 px.
func _sweep(state: String) -> void:
	if "--rapido" in OS.get_cmdline_user_args():
		return
	var view := get_viewport().get_visible_rect()
	for sp in GameContent.specialties():
		panel.select_specialty(sp.id)
		await _frames(2)
		var where := "%s · %s" % [state, sp.id]
		var texts: Array[Label] = [panel._about, panel._passive, panel._sticker.get_node("Text")]
		for slot in panel._slots:
			texts.append(slot.text)
			_check(slot.title.text != "" and slot.text.text != "", "pieza con nombre y texto en " + where)
			_check(slot.price.text != "" or slot.line.text != "", "pieza con precio o estado en " + where)
			_check(_width(slot.title) <= slot.title.size.x, "«%s» cabe en su columna" % slot.title.text)
			_check(slot.text.position.y + slot.text.size.y <= slot.foot.position.y, "%s no pisa el pie (%.1f de %.1f, %d líneas a %d px) en %s" % [slot.text.name, slot.text.position.y + slot.text.size.y, slot.foot.position.y, slot.text.get_line_count(), slot.text.get_theme_font_size("font_size"), where])
			var row: Control = slot.line.get_parent().get_parent()
			_check(row.get_combined_minimum_size().x <= slot.foot.size.x - 8 and row.get_combined_minimum_size().y <= slot.foot.size.y, "pie de pieza dentro del botón en " + where)
			_check(slot.foot.size.y >= 48, "pie pulsable con el dedo")
		for l in texts:
			_smallest = mini(_smallest, l.get_theme_font_size("font_size"))
			_check(l.get_line_count() * l.get_line_height() <= l.size.y + 1, "%s cabe (%d líneas de %d px en %.0f) en %s" % [l.name, l.get_line_count(), l.get_line_height(), l.size.y, where])
			_check(l.get_theme_font_size("font_size") >= 12, "%s se lee (%d px) en %s" % [l.name, l.get_theme_font_size("font_size"), where])
		_check(panel._passive.position.y + panel._passive.size.y <= panel._bottom() - 10, "la pasiva queda dentro del cartón (%.1f de %.1f) en %s" % [panel._passive.position.y + panel._passive.size.y, panel._bottom() - 10, where])
		_check(_width(panel._name) + panel._name.position.x < panel._weapons.position.x + panel._weapons.size.x - panel._weapons.get_combined_minimum_size().x, "el nombre no pisa las armas de " + sp.id)
		var how: Label = panel._sticker.get_node("Text")
		_check(panel._sticker.visible == (panel.node_state(sp.id, 0) != "base") and how.text == SpecialtyProgression.unlock_text(sp.id), "dice cómo conseguir " + where)
	for id in panel._cromos:
		var b: Button = panel._cromos[id]
		for n in ["NameLabel", "StatusLabel"]:
			_check(_width(b.get_node(n)) <= b.get_node(n).size.x, "«%s» cabe en el cromo" % b.get_node(n).text)
		_check(b.size.y >= 48 and view.grow(1).encloses(b.get_global_rect()), "cromo %s en pantalla" % id)


func _width(l: Label) -> float:
	return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x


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
