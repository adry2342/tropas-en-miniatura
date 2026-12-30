extends Control
## Centro de mando (v7): se entra desde el menú principal (Jugar). Válido para PC y móvil (horizontal).
## Una sala en vista ¾ dibujada a 1920×1080 que se escala para caber entera en la pantalla. El fondo sigue más allá
## de esas medidas, así que en pantallas más anchas o más altas se ve más sala y no una franja negra.
## Cada objeto es un CCHotspot (clic/toque solo sobre su silueta, realce al pasar el ratón) y lo que se mueve en él
## está en Scripts/UI/CommandCenter/. El arte se genera con _dev/art/base/.
##   🗺 Mesa táctica → nueva run · 🧊 Tubos criogénicos → veteranos (ficha) · 🗄 Archivo → Códice
##   🖥 Terminal → árbol de especialidades · 🚪 Hangar → modo nuevo (cinco veteranos para comenzar)
##   📻 Radio → Configuración (en Interfaz, repetir la visita guiada) · 🚪 cartel de SALIDA → Menú principal
## v7.1: sin rótulos superpuestos (el arte ya lleva sus letreros); la información va en tooltips y avisos.
## Empezar una run o entrar al Modo Infinito pide confirmación.

const DETAIL_PANEL_SCRIPT = preload("res://Scripts/UI/troop_detail_panel.gd")
const RUN_START_SCENE := "res://Scenes/UI/troop_selection_screen.tscn"
const ART := "res://Assets/CommandCenter/"
const ROOM := Vector2(1920, 1080)
## Zona que cubre bg_room.png, en coordenadas de la sala.
const BACKDROP := Rect2(-320, -180, 2560, 1440)
const MAIN_MENU_SCENE := "res://Scenes/UI/main_menu.tscn"
const NEW_MODE_NAME := "Modo Infinito"

## Posición (esquina superior izquierda, en coordenadas de la sala) de cada objeto y su color de brillo.
const OBJECTS := {
	"war_table": {"file": "war_table.png", "pos": Vector2(548, 472), "glow": Color("8adccf"), "life": preload("res://Scripts/UI/CommandCenter/table_life.gd")},
	"specialty_terminal": {"file": "specialty_terminal.png", "pos": Vector2(1103, 51), "glow": Color("f0cf86"), "life": preload("res://Scripts/UI/CommandCenter/terminal_life.gd")},
	"hangar_door": {"file": "hangar_door.png", "pos": Vector2(1518, 23), "glow": Color("e07a68"), "life": preload("res://Scripts/UI/CommandCenter/door_life.gd")},
	"archive": {"file": "archive.png", "pos": Vector2(1407, 614), "glow": Color("f0cf86"), "life": preload("res://Scripts/UI/CommandCenter/archive_life.gd")},
	"radio_station": {"file": "radio_station.png", "pos": Vector2(16, 590), "glow": Color("b9d69a"), "life": preload("res://Scripts/UI/CommandCenter/radio_life.gd")},
}
const TOOLTIPS := {
	"war_table": "Combate · nueva operación",
	"specialty_terminal": "Terminal de especialidades · árbol de mejoras",
	"archive": "Archivo · Códice",
	"radio_station": "Radio · Configuración y ayuda",
}
const TUBE_LIFE := preload("res://Scripts/UI/CommandCenter/tube_life.gd")
const EXIT_LIFE := preload("res://Scripts/UI/CommandCenter/exit_life.gd")
## Mismos ejes que la bahía del fondo (_dev/art/base/fondo.py): si cambian, hay que regenerarlo.
const TUBE_POSITIONS: Array[Vector2] = [Vector2(-4, 87), Vector2(118, 87), Vector2(240, 87), Vector2(362, 87), Vector2(484, 87), Vector2(606, 87)]
const TUBE_SLOT := Rect2(58, 175, 100, 180)
const TUBE_GLOW := Color("a5dfeb")
## Deja libre la esquina, donde se ve el contador de FPS.
const EXIT_SIGN_POS := Vector2(116, 4)

var change_scene_enabled: bool = true # los tests lo desactivan
var room: Control
var hotspots: Dictionary = {}          # nombre -> CCHotspot
var tubes: Array[CCHotspot] = []
var tube_sprites: Array[TextureRect] = []
var detail_panel: CanvasLayer
var codex: CodexPanel = null
var settings: SettingsPanel = null
var tree_panel: SpecialtyTreePanel = null
var back_button: Control
var _toast: Label
var _toast_box: PanelContainer
var _toast_tween: Tween
var _confirm_layer: Control
var _confirm_title: Label
var _confirm_text: Label
var _confirm_yes: Button
var _confirm_no: Button
var _confirm_action: Callable
var _run_menu_layer: Control
var _run_menu_title: Label
var _run_menu_text: Label
var _run_continue_btn: Button
var _run_new_btn: Button
var _run_cancel_btn: Button
var _run_menu_stage: int = 1


func _ready() -> void:
	Audio.music(&"menu")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	detail_panel = DETAIL_PANEL_SCRIPT.new()
	detail_panel.name = "TroopDetailPanel"
	add_child(detail_panel)
	detail_panel.vault_card_changed.connect(func(_c): _pm_call("notify_changed"))
	detail_panel.vault_remove_confirmed.connect(_on_vault_remove_confirmed)
	var pm := _pm()
	if pm:
		pm.vault_changed.connect(refresh)
		if pm.has_signal("progress_changed"):
			pm.progress_changed.connect(refresh)
	resized.connect(_fit_room)
	_fit_room()
	refresh()
	if pm and pm.has_method("claimable_specialties") and not pm.claimable_specialties().is_empty():
		var names: Array = pm.claimable_specialties().map(func(sp): return sp.display_name)
		show_toast("Listas para desbloquear en el terminal: %s" % ", ".join(names))


func _pm() -> Node:
	return get_node_or_null("/root/ProfileManager")


func _gsm() -> Node:
	return get_node_or_null("/root/GameStateManager")


func _pm_call(method: String) -> void:
	var pm := _pm()
	if pm and pm.has_method(method):
		pm.call(method)


# ---------------------------------------------------------------- construcción

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = CCLife.INK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	room = Control.new()
	room.name = "Room"
	room.size = ROOM
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(room)
	var room_bg := TextureRect.new()
	room_bg.name = "RoomBackground"
	room_bg.texture = load(ART + "bg_room.png")
	room_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	room_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	room_bg.position = BACKDROP.position
	room_bg.size = BACKDROP.size
	room_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(room_bg)
	room.add_child(preload("res://Scripts/UI/CommandCenter/lamp_life.gd").new())

	# Objetos ordenados por profundidad (lo más bajo en pantalla va delante)
	var items: Array = []
	for key in OBJECTS:
		var tex: Texture2D = load(ART + OBJECTS[key].file)
		items.append({"key": key, "tex": tex, "bottom": OBJECTS[key].pos.y + tex.get_size().y / CCLife.TEXTURE_SCALE})
	items.sort_custom(func(a, b): return a.bottom < b.bottom)
	for it in items:
		_build_object(it.key, it.tex)
	for i in TUBE_POSITIONS.size():
		_build_tube(i)

	# Cartel de SALIDA colgado en la pared: vuelve al menú principal
	var exit_sign := CCHotspot.new()
	exit_sign.name = "ExitSign"
	exit_sign.setup(load(ART + "exit_sign.png"), Color("b4dca0"), EXIT_LIFE.new())
	exit_sign.position = EXIT_SIGN_POS
	exit_sign.tooltip_text = "Salida · volver al menú principal"
	exit_sign.activated.connect(go_main_menu)
	room.add_child(exit_sign)
	back_button = exit_sign
	hotspots["exit_sign"] = exit_sign

	_toast_box = UiKit.panel(UiKit.BG, UiKit.GOLD, 14, 3, 12)
	_toast_box.name = "Toast"
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast_box.hide()
	add_child(_toast_box)
	_toast = UiKit.label("", 17, UiKit.TEXT)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_box.add_child(_toast)
	_build_run_menu()
	_build_confirm()


func offer_tour() -> void:
	var profile = _pm()
	if profile and not profile.command_tour_done:
		_open_tour()


func _open_tour() -> void:
	if has_node("CommandTour") or is_confirm_open() or is_run_menu_open() or codex or settings or tree_panel or detail_panel.visible:
		return
	var tour := preload("res://Scripts/UI/command_tour.gd").new()
	tour.name = "CommandTour"
	tour.room = room
	add_child(tour)


func _build_object(key: String, tex: Texture2D) -> void:
	var o: Dictionary = OBJECTS[key]
	var h := CCHotspot.new()
	h.name = key
	h.setup(tex, o.glow, o.life.new())
	h.position = o.pos
	room.add_child(h)
	h.activated.connect(_on_object_activated.bind(key))
	h.tooltip_text = TOOLTIPS.get(key, "")
	hotspots[key] = h


func _build_tube(i: int) -> void:
	var h := CCHotspot.new()
	h.name = "Tube%d" % i
	h.setup(load(ART + "cryo_tube_back.png"), TUBE_GLOW, TUBE_LIFE.new())
	h.life.t = i * 1.7 # cada cápsula burbujea a su aire
	h.position = TUBE_POSITIONS[i]
	room.add_child(h)
	h.activated.connect(open_tube.bind(i))
	tubes.append(h)
	# De atrás adelante: cápsula, soldado, burbujas y cristal
	var spr := TextureRect.new()
	spr.name = "Occupant%d" % i
	spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.position = TUBE_SLOT.position
	spr.size = TUBE_SLOT.size
	spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spr.modulate = Color(0.82, 0.95, 1.0) # tinte frío de criogenia
	h.art.add_child(spr)
	h.art.move_child(spr, h.life.get_index())
	tube_sprites.append(spr)
	h.life.diver = spr
	h.picture(load(ART + "cryo_tube_front.png")).name = "Glass"


## Escala la sala para que quepa entera (PC 16:9; en móviles más alargados se ve más pared a los lados).
func _fit_room() -> void:
	if room == null:
		return
	var s: float = minf(size.x / ROOM.x, size.y / ROOM.y)
	if s <= 0.0:
		return
	room.scale = Vector2(s, s)
	room.position = (size - ROOM * s) * 0.5


# ---------------------------------------------------------------- refresco

func refresh() -> void:
	var pm := _pm()
	var vault: Array = pm.vault if pm else []
	for i in tubes.size():
		var card: TroopCard = vault[i] if i < vault.size() else null
		UiKit.mount_portrait(tube_sprites[i],card,151.0)
		tubes[i].life.occupied = card != null
		tubes[i].tooltip_text = ("%s · Nv. %d\nClic para ver su ficha" % [card.get_title(), card.level]) if card \
				else "Tubo vacío: vence al Jefe Final y criogeniza a uno de tus soldados"
	var unlocked: bool = pm != null and (pm.is_new_mode_unlocked() or GameStateManager.endless_has_save())
	var door: CCHotspot = hotspots.get("hangar_door")
	if door:
		door.set_glow_color(Color("b4dca0") if unlocked else Color("e07a68"))
		door.life.unlocked = unlocked
		door.tooltip_text = "Modo Infinito" if unlocked else "Modo Infinito · Reúne cinco veteranos"
	# Especialidades con el hito conseguido: el terminal late hasta que se desbloquean
	@warning_ignore("shadowed_variable_base_class")
	var ready: Array = pm.claimable_specialties() if pm and pm.has_method("claimable_specialties") else []
	var term: CCHotspot = hotspots.get("specialty_terminal")
	if term:
		term.attention = not ready.is_empty()
		term.tooltip_text = TOOLTIPS.specialty_terminal + ("\nListas para desbloquear: %d" % ready.size() if not ready.is_empty() else "")
	# Mesa táctica: avisa si hay una operación en curso lista para reanudar
	var gsm := _gsm()
	var saved_info: Dictionary = gsm.get_saved_run_info() if gsm and gsm.has_method("get_saved_run_info") else {}
	var table: CCHotspot = hotspots.get("war_table")
	if table:
		var has_saved: bool = not saved_info.is_empty()
		table.attention = has_saved
		if has_saved:
			table.tooltip_text = "Combate · continuar operación (ronda %d)" % int(saved_info.get("stage", 1))
		else:
			table.tooltip_text = TOOLTIPS.war_table


# ---------------------------------------------------------------- acciones

func _on_object_activated(key: String) -> void:
	match key:
		"war_table":
			_on_war_table()
		"archive":
			open_codex()
		"specialty_terminal":
			open_specialty_tree()
		"radio_station":
			open_settings()
		"hangar_door":
			_on_hangar()


func _on_war_table() -> void:
	var gsm := _gsm()
	var info: Dictionary = gsm.get_saved_run_info() if gsm and gsm.has_method("get_saved_run_info") else {}
	if info.is_empty():
		ask_confirm("¿Iniciar operación?", "Tu escuadrón empezará una nueva partida en la ronda 1.", start_normal_run, "¡A la batalla!")
		return
	_open_run_menu(info)


func continue_saved_run() -> void:
	close_run_menu()
	var gsm := _gsm()
	if gsm == null or not gsm.load_run():
		refresh()
		show_toast("No se pudo cargar la operación guardada.")
		return
	if change_scene_enabled:
		get_tree().change_scene_to_file(gsm.scene_path_for_phase())


func start_normal_run() -> void:
	var gsm := _gsm()
	if gsm:
		if gsm.has_method("abandon_run"):
			gsm.abandon_run()
		else:
			gsm.reset_run()
	if change_scene_enabled:
		get_tree().change_scene_to_file(RUN_START_SCENE)


func open_tube(i: int) -> void:
	var pm := _pm()
	if pm and i < pm.vault.size():
		detail_panel.open_vault_card(pm.vault[i])
	else:
		Audio.sfx(&"ui_error")
		tubes[i].refuse()
		show_toast("Tubo vacío: vence al Jefe Final y criogeniza a uno de tus soldados")


func _on_vault_remove_confirmed(card: TroopCard) -> void:
	var pm := _pm()
	if pm and pm.remove_troop(card):
		show_toast("%s ha salido de la bahía criogénica" % card.unit_name)


func open_codex() -> CodexPanel:
	if codex and is_instance_valid(codex):
		return codex
	codex = CodexPanel.new()
	codex.name = "Codex"
	codex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	codex.closed.connect(func(): codex = null)
	add_child(codex)
	return codex


func open_settings() -> SettingsPanel:
	if settings and is_instance_valid(settings):
		return settings
	settings = SettingsPanel.new()
	settings.name = "Settings"
	settings.on_repeat_tour = _open_tour
	settings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings.closed.connect(func():
		settings = null
		refresh())
	add_child(settings)
	return settings


func open_specialty_tree() -> SpecialtyTreePanel:
	if tree_panel and is_instance_valid(tree_panel):
		return tree_panel
	tree_panel = SpecialtyTreePanel.new()
	tree_panel.name = "SpecialtyTree"
	tree_panel.closed.connect(func(): tree_panel = null)
	add_child(tree_panel)
	return tree_panel


func _on_hangar() -> void:
	var pm := _pm()
	var resume := GameStateManager.endless_has_save()
	if pm and (resume or pm.is_new_mode_unlocked()):
		var prompt := "Recupera tu ejército y continúa la expedición." if resume else "Tres vidas. Los reclutas completan el equipo de seis. Tus veteranos quedan a salvo."
		prompt += "\nMejor ronda superada: %d" % ProfileManager.endless_best_round
		ask_confirm(NEW_MODE_NAME, prompt, func():
			hotspots.hangar_door.life.alarm()
			if not change_scene_enabled:
				return
			var ok := GameStateManager.endless_resume() if resume else GameStateManager.endless_start()
			if ok:
				get_tree().change_scene_to_file("res://Scenes/UI/endless_roster.tscn")
			else:
				show_toast("No se pudo abrir la expedición."),
			"Continuar" if resume else "Entrar")
	else:
		Audio.sfx(&"ui_error")
		hotspots.hangar_door.refuse()
		show_toast("Acceso restringido. Necesitas cinco veteranos.")


func go_main_menu() -> void:
	if change_scene_enabled:
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if is_confirm_open():
		close_confirm()
		get_viewport().set_input_as_handled()
	elif is_run_menu_open():
		close_run_menu()
		get_viewport().set_input_as_handled()
	elif codex == null and settings == null and tree_panel == null and not detail_panel.visible:
		PauseMenu.open_camp(open_settings, go_main_menu)
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- menú de operación guardada

func _build_run_menu() -> void:
	_run_menu_layer = Control.new()
	_run_menu_layer.name = "RunMenu"
	_run_menu_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_run_menu_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_run_menu_layer.visible = false
	add_child(_run_menu_layer)
	var dim := ColorRect.new()
	dim.color = Color("071225b4")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_run_menu_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_run_menu_layer.add_child(center)
	var box := UiKit.panel(UiKit.PANEL, UiKit.GOLD, 18, 4, 24)
	box.custom_minimum_size = Vector2(520, 0)
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	box.add_child(v)
	_run_menu_title = UiKit.label("Operación en curso", 34, UiKit.GOLD)
	_run_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_run_menu_title)
	_run_menu_text = UiKit.wrap_label("", 15, UiKit.TEXT, 472)
	_run_menu_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_run_menu_text)
	_run_continue_btn = Button.new()
	_run_continue_btn.name = "ContinueRunButton"
	_run_continue_btn.custom_minimum_size = Vector2(380, 54)
	_run_continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_run_continue_btn.add_theme_font_size_override("font_size", 18)
	UiKit.style_button(_run_continue_btn, Color(0.18, 0.32, 0.18), UiKit.UP, Color.WHITE, 8)
	_run_continue_btn.pressed.connect(continue_saved_run)
	v.add_child(_run_continue_btn)
	_run_new_btn = Button.new()
	_run_new_btn.name = "NewRunButton"
	_run_new_btn.text = "Nueva operación"
	_run_new_btn.custom_minimum_size = Vector2(380, 48)
	_run_new_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_run_new_btn.add_theme_font_size_override("font_size", 17)
	UiKit.style_button(_run_new_btn, Color(0.32, 0.14, 0.12), UiKit.DOWN, Color.WHITE, 8)
	_run_new_btn.pressed.connect(_on_new_run_requested)
	v.add_child(_run_new_btn)
	_run_cancel_btn = Button.new()
	_run_cancel_btn.name = "CancelRunMenuButton"
	_run_cancel_btn.text = "Cancelar"
	_run_cancel_btn.custom_minimum_size = Vector2(380, 44)
	_run_cancel_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_run_cancel_btn.add_theme_font_size_override("font_size", 16)
	UiKit.style_button(_run_cancel_btn, UiKit.PANEL_2, UiKit.BORDER, UiKit.TEXT, 8)
	_run_cancel_btn.pressed.connect(close_run_menu)
	v.add_child(_run_cancel_btn)


func _open_run_menu(info: Dictionary) -> void:
	_run_menu_stage = maxi(1, int(info.get("stage", 1)))
	var phase := str(info.get("phase", GameStateManager.PHASE_MAP))
	var node_type := str(info.get("node_type", GameStateManager.NORMAL_TYPE))
	_run_continue_btn.text = "Continuar operación (ronda %d)" % _run_menu_stage
	match phase:
		GameStateManager.PHASE_PLANNING:
			_run_menu_text.text = "Tienes una operación guardada en la ronda %d.\nPlanificación · %s" % [_run_menu_stage, node_type]
		GameStateManager.PHASE_COMBAT:
			_run_menu_text.text = "La operación de la ronda %d se cerró durante el combate y contará como derrota." % _run_menu_stage
		_:
			_run_menu_text.text = "Tienes una operación guardada en la ronda %d.\nEligiendo destino en el mapa" % _run_menu_stage
	_run_menu_layer.visible = true
	Audio.sfx(&"ui_open")
	UiKit.pop(_run_menu_title.get_parent().get_parent())
	_run_continue_btn.grab_focus()


func is_run_menu_open() -> bool:
	return _run_menu_layer != null and _run_menu_layer.visible


func close_run_menu() -> void:
	if _run_menu_layer != null and _run_menu_layer.visible:
		_run_menu_layer.visible = false
		Audio.sfx(&"ui_close")


func _on_new_run_requested() -> void:
	close_run_menu()
	ask_confirm(
		"¿Empezar nueva operación?",
		"Se borrará la operación guardada (ronda %d) y empezarás una nueva partida en la ronda 1." % _run_menu_stage,
		start_normal_run,
		"Borrar y empezar"
	)


# ---------------------------------------------------------------- confirmación

func _build_confirm() -> void:
	_confirm_layer = Control.new()
	_confirm_layer.name = "Confirm"
	_confirm_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_layer.visible = false
	add_child(_confirm_layer)
	var dim := ColorRect.new()
	dim.color = Color("071225b4")
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_layer.add_child(center)
	var box := UiKit.panel(UiKit.PANEL, UiKit.GOLD, 18, 4, 24)
	box.custom_minimum_size = Vector2(500, 0)
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	_confirm_title = UiKit.label("", 34, UiKit.GOLD)
	_confirm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_confirm_title)
	_confirm_text = UiKit.wrap_label("", 15, UiKit.TEXT, 456)
	_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_confirm_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	_confirm_no = Button.new()
	_confirm_no.name = "ConfirmNo"
	_confirm_no.text = "Cancelar"
	_confirm_no.custom_minimum_size = Vector2(190, 52)
	_confirm_no.add_theme_font_size_override("font_size", 17)
	UiKit.style_button(_confirm_no, UiKit.PANEL_2, UiKit.BORDER, UiKit.TEXT, 8)
	_confirm_no.pressed.connect(close_confirm)
	row.add_child(_confirm_no)
	_confirm_yes = Button.new()
	_confirm_yes.name = "ConfirmYes"
	_confirm_yes.custom_minimum_size = Vector2(190, 52)
	_confirm_yes.add_theme_font_size_override("font_size", 17)
	UiKit.style_button(_confirm_yes, Color(0.18, 0.32, 0.18), UiKit.UP, Color.WHITE, 8)
	_confirm_yes.pressed.connect(_on_confirm_yes)
	row.add_child(_confirm_yes)


## Pide confirmación antes de una acción importante (empezar run, entrar en el Modo Infinito).
func ask_confirm(title: String, text: String, action: Callable, yes_text: String = "Aceptar") -> void:
	_confirm_title.text = title
	_confirm_text.text = text
	_confirm_yes.text = yes_text
	_confirm_action = action
	_confirm_layer.visible = true
	Audio.sfx(&"ui_open")
	UiKit.pop(_confirm_title.get_parent().get_parent())
	_confirm_yes.grab_focus()


func is_confirm_open() -> bool:
	return _confirm_layer != null and _confirm_layer.visible


func close_confirm() -> void:
	if _confirm_layer.visible:
		Audio.sfx(&"ui_close")
	_confirm_layer.visible = false
	_confirm_action = Callable()


func _on_confirm_yes() -> void:
	var action := _confirm_action
	close_confirm()
	if action.is_valid():
		action.call()


func show_toast(text: String) -> void:
	_toast.text = text
	# Dos líneas si no cabe a lo ancho
	var width: float = _toast.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _toast.get_theme_font_size("font_size")).x
	var room_for := size.x - 80.0
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if width > room_for else TextServer.AUTOWRAP_OFF
	_toast.custom_minimum_size.x = room_for if width > room_for else 0.0
	_toast_box.show()
	_toast_box.reset_size()
	_toast_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	var rest := size.y - _toast_box.size.y - 26.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_box.modulate.a = 0.0
	_toast_box.position.y = rest + 26.0
	_toast_tween = _toast_box.create_tween()
	_toast_tween.tween_property(_toast_box, "modulate:a", 1.0, 0.12)
	_toast_tween.parallel().tween_property(_toast_box, "position:y", rest, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(maxf(1.9, text.length() * 0.045))
	_toast_tween.tween_property(_toast_box, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(_toast_box.hide)
