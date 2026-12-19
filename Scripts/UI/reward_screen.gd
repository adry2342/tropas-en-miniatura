extends CanvasLayer

signal continued
var final_round := false

@onready var title_label: Label = $Control/Panel/VBoxContainer/TitleLabel
@onready var card_container: HBoxContainer = $Control/Panel/VBoxContainer/CardContainer
@onready var next_battle_button: Button = $Control/Panel/VBoxContainer/ButtonsContainer/NextBattleButton
@onready var main_menu_button: Button = $Control/Panel/VBoxContainer/ButtonsContainer/MainMenuButton


func _ready() -> void:
	var panel: Panel = $Control/Panel
	panel.add_theme_stylebox_override("panel", UiKit.style(UiKit.BG, UiKit.GOLD, 12, 2, 0))
	title_label.add_theme_color_override("font_color", UiKit.GOLD)
	UiKit.style_button(next_battle_button, Color(0.18, 0.32, 0.18), UiKit.UP, Color.WHITE, 8)
	UiKit.style_button(main_menu_button, UiKit.PANEL_2, UiKit.BORDER)
	next_battle_button.text = "Ver resultado final ▶" if final_round else "Siguiente ronda ▶"
	main_menu_button.visible = not final_round
	next_battle_button.disabled = false
	next_battle_button.pressed.connect(_on_next_battle_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

	_display_round_summary()
	next_battle_button.grab_focus()


func _display_round_summary() -> void:
	var gsm = get_node_or_null("/root/GameStateManager")
	var stage = gsm.current_stage if gsm else 1

	if title_label:
		title_label.text = "¡VICTORIA EN LA RONDA %d!" % stage

	for child in card_container.get_children():
		child.queue_free()

	# Panel con resumen de la ronda
	var info_box = PanelContainer.new()
	info_box.custom_minimum_size = Vector2(460, 200)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER

	# Leer el resumen de la ronda desde GSM
	var summary: Dictionary = gsm.last_round_summary if gsm else {}

	var kills: int = summary.get("kills", 0)
	var kill_coins: int = summary.get("kill_coins", 0)
	var win_coins: int = summary.get("win_coins", 0)
	var interest: int = summary.get("interest", 0)
	var gained: int = kill_coins + win_coins + interest

	# Lo GANADO en esta ronda en grande (lo que tienes en total ya se ve siempre en el monedero y en la
	# barra de recursos; aquí interesa cuánto ha dado la ronda).
	var points: int = summary.get("points", 0)
	var clean: bool = summary.get("clean", false)
	var gains := HBoxContainer.new()
	gains.name = "GainsRow"
	gains.alignment = BoxContainer.ALIGNMENT_CENTER
	gains.add_theme_constant_override("separation", 18)
	var coins_chip := _big_chip("💰", gained, "Monedas ganadas", UiKit.GOLD,
			"💰 Monedas: se ganan por cada baja enemiga y al vencer. Compran equipo y reclutas en la Intendencia.\nAhora tienes %d." % int(summary.get("coins_total", 0)))
	coins_chip.name = "CoinsGained"
	gains.add_child(coins_chip)
	var points_chip := _big_chip("⭐", points, "Puntos de Mando ganados", Color(0.6, 0.82, 1.0),
			"⭐ Puntos de Mando: se ganan al vencer una ronda. Suben de nivel a tus tropas (panel de la tropa).\nAhora tienes %d." % int(summary.get("points_total", 0)))
	points_chip.name = "PointsGained"
	gains.add_child(points_chip)
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 10)
	var categories := ["Bajas propias", "Bajas enemigas", "Críticos aliados"]
	var values := [summary.get("losses",0), kills, summary.get("critical_hits",0)]
	for i in 3:
		var tile := UiKit.panel(UiKit.PANEL_2, UiKit.BORDER, 8, 1, 6)
		tile.custom_minimum_size.x = 150
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		var count := UiKit.label(str(values[i]), 26, Color("fff3cf"))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var caption := UiKit.label(categories[i], 14, Color("cbd4df"))
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(count)
		cell.add_child(caption)
		tile.add_child(cell)
		stats.add_child(tile)
	vbox.add_child(stats)
	vbox.add_child(gains)

	# De dónde salen las monedas, a la vista
	var parts: Array[String] = ["☠️ %d %s +%d" % [kills, "baja" if kills == 1 else "bajas", kill_coins], "🏁 Victoria +%d" % win_coins]
	if interest > 0:
		parts.append("📈 Interés +%d" % interest)
	if clean and Economy.CLEAN_WIN_BONUS_POINTS > 0:
		parts.append("✨ Victoria limpia +%d ⭐" % Economy.CLEAN_WIN_BONUS_POINTS)
	var breakdown := UiKit.label("   ·   ".join(parts), 14, Color("#C8C8B8"))
	breakdown.name = "CoinsBreakdown"
	breakdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	breakdown.mouse_filter = Control.MOUSE_FILTER_PASS
	if interest > 0:
		breakdown.tooltip_text = "Interés: +1 por cada %d monedas ahorradas (máx. %d)." % [Economy.INTEREST_STEP, Economy.INTEREST_MAX]
	vbox.add_child(breakdown)

	# Medallas de mando (solo al derrotar un jefe): ya están sumadas al perfil
	var medals: int = summary.get("medals", 0)
	if medals > 0:
		var pm := get_node_or_null("/root/ProfileManager")
		var medals_label := UiKit.label("🏅 +%d Medallas de mando por derrotar al jefe%s" % [medals,
				("  (total %d)" % int(pm.medals)) if pm else ""], 18, UiKit.GOLD)
		medals_label.name = "BossMedalsLabel"
		medals_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		medals_label.add_theme_constant_override("outline_size", 4)
		medals_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		medals_label.mouse_filter = Control.MOUSE_FILTER_PASS
		medals_label.tooltip_text = SpecialtyProgression.medals_hint() + "\nGástalas en el terminal de Especialidades del Centro de mando."
		vbox.add_child(medals_label)

	var legend = Label.new()
	legend.text = "Críticos aliados = impactos letales de tu ejército"
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 14)
	legend.add_theme_color_override("font_color", Color("#C8C8B8"))
	vbox.add_child(legend)

	# Separador y probabilidad de jefe
	var separator = HSeparator.new()
	vbox.add_child(separator)

	var boss_label = Label.new()
	var next_chance: float = gsm.next_boss_chance() if gsm else 0.0
	if gsm and gsm.is_subboss_round(stage + 1):
		boss_label.text = "⚔️ Siguiente ronda: JEFE DE SECTOR (❤ %d de vida)" % roundi(Economy.subboss_hp(stage + 1))
	elif next_chance <= 0.0 and gsm and gsm.get("BOSS_MIN_ROUND") != null:
		boss_label.text = "☠️ Sin riesgo de jefe hasta la ronda %d" % int(gsm.get("BOSS_MIN_ROUND"))
	else:
		boss_label.text = "☠️ Probabilidad de jefe en la siguiente ronda: %s" % load("res://Scripts/Map/map.gd").pct_text(next_chance)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size", 13)
	boss_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	boss_label.visible = not final_round
	vbox.add_child(boss_label)

	vbox.add_theme_constant_override("separation", 6)
	info_box.add_child(vbox)
	card_container.add_child(info_box)


func _on_next_battle_pressed() -> void:
	if final_round:
		continued.emit()
		queue_free()
		return
	var gsm = get_node_or_null("/root/GameStateManager")
	if gsm:
		gsm.advance_stage()
	get_tree().change_scene_to_file("res://Scenes/Map/map.tscn")


func _on_main_menu_pressed() -> void:
	GameStateManager.reset_run()
	get_tree().change_scene_to_file("res://Scenes/UI/main_menu.tscn")


## Ficha de lo ganado en la ronda: icono + cifra grande con signo + etiqueta pequeña.
func _big_chip(icon: String, value: int, caption: String, color: Color, tip: String) -> PanelContainer:
	var chip := UiKit.panel(Color(color.r * 0.16, color.g * 0.16, color.b * 0.16), Color(color, 0.6), 10, 1, 10)
	chip.custom_minimum_size = Vector2(190, 0)
	chip.tooltip_text = tip
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(v)
	var big := UiKit.label("%s +%d" % [icon, value], 34, color)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big)
	var cap := UiKit.label(caption, 13, Color("#C8C8B8"))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(cap)
	return chip
