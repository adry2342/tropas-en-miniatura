extends RefCounted
class_name TroopOverlay

const PLAYER_TEAM: int = 0
const NAME_LABEL_HALF_W: float = 40.0
const AMMO_COLOR: Color = Color(0.95, 0.88, 0.55)
const RELOAD_COLOR: Color = Color(1.0, 0.6, 0.15)
const AMMO_LOW_COLOR: Color = Color(1.0, 0.4, 0.3)

## Componente auxiliar asociado a una tropa.
var troop: Variant


func _init(owner: Variant) -> void:
	troop = owner


func _layout_overlays() -> void:
	# Barra de vida montada sobre la coronilla y el nombre justo encima: así la tropa ocupa
	# poco más que su casilla (80 px) y la etiqueta apenas pisa a la fila de arriba.
	var top: float = -troop._sprite_height * 0.5 - 5.0 - troop._bar_lift
	var bar: Control = troop._health_bar
	if bar:
		bar.offset_left = -26.0
		bar.offset_right = 26.0
		bar.offset_top = top - 6.0
		bar.offset_bottom = top
	var rbar: Control = troop._reload_bar
	if rbar:
		rbar.offset_left = -26.0
		rbar.offset_right = 26.0
		rbar.offset_top = top + 1.0
		rbar.offset_bottom = top + 4.0
	# Nombre y nivel en dos líneas cortas sobre las piernas de la propia tropa: quedan dentro de
	# su casilla (80 px) y no pisan a las tropas de la fila de arriba, de abajo ni de los lados.
	# Nombre y nivel justo sobre la barra: siempre en planificación; en combate solo al pasar el
	# ratón por encima (así no tapa a la tropa ni los textos de daño, que salen más arriba).
	var label: Label = troop._name_label
	if label:
		label.offset_left = -NAME_LABEL_HALF_W - 20.0
		label.offset_right = NAME_LABEL_HALF_W + 20.0
		label.offset_top = top - 21.0
		label.offset_bottom = top - 7.0
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		label.visible = false
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_constant_override("outline_size", 5)
		label.add_theme_constant_override("line_spacing", -4)
	for n in [bar, rbar, label]:
		if n:
			n.z_index = 10 # por encima de los sprites vecinos
	troop._grab_radius = maxf(32.0, troop._sprite_height * 0.5)


func _update_name_label() -> void:
	var label: Label = troop._name_label
	if not label or not troop.card:
		return
	var w: WeaponData = troop.stats.get("weapon") as WeaponData if not troop.stats.is_empty() else troop.card.get_weapon()
	if w == null:
		w = troop.card.get_weapon()
	var nombre: String = ("☠ " + troop.card.unit_name) if troop.card.is_boss else troop.card.unit_name
	label.text = "%s · Nv.%d" % [nombre, troop.card.level]
	var col: Color = troop.card.specialty.color if troop.card.specialty else Color(1, 1, 1)
	label.add_theme_color_override("font_color", col)



func _update_hover_label() -> void:
	var label: Label = troop._name_label
	if label == null or troop.is_dead:
		return
	var want = (troop.team == PLAYER_TEAM and not troop.is_battle_started) or troop.is_dragging or (troop.is_battle_started and troop.is_inside_tree() and troop.get_global_mouse_position().distance_to(troop.global_position) <= troop._grab_radius)
	if troop.is_battle_started:
		var hp_bar = troop._health_bar as ProgressBar
		if hp_bar:
			hp_bar.visible = want or hp_bar.value < hp_bar.max_value or troop.shield > 0.0
		var ammo_bar = troop._reload_bar as ProgressBar
		if ammo_bar:
			ammo_bar.visible = troop._show_ammo(int(troop.stats.get("magazine", 0)), want)
	if label.visible != want:
		label.visible = want


func _style_bars() -> void:
	var rbar: ProgressBar = troop._reload_bar
	if rbar:
		var bg = StyleBoxFlat.new()
		bg.bg_color = Color(0, 0, 0, 0.6)
		troop._ammo_fill = StyleBoxFlat.new()
		troop._ammo_fill.bg_color = AMMO_COLOR
		rbar.add_theme_stylebox_override("background", bg)
		rbar.add_theme_stylebox_override("fill", troop._ammo_fill)


func update_health_bar() -> void:
	var bar: ProgressBar = troop._health_bar
	if not bar:
		return
	bar.step = 0.0 # sin redondeo a enteros: la barra refleja la vida exacta
	bar.max_value = troop.get_max_health()
	bar.value = maxf(0.0, troop.health)
	var fg = bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fg == null or not bar.has_theme_stylebox_override("fill"):
		fg = StyleBoxFlat.new()
		bar.add_theme_stylebox_override("fill", fg)
		var bg = StyleBoxFlat.new()
		bg.bg_color = Color("281f26")
		bg.set_expand_margin_all(1.5)
		bg.set_corner_radius_all(3)
		fg.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("background", bg)
	fg.bg_color = Color("a3e95a")
	if troop.has_meta("thrall_binder"):
		fg.bg_color = Color(0.72, 0.4, 0.95)
	elif troop.has_meta("decoy_hits"):
		fg.bg_color = Color(0.9, 0.78, 0.45)
	troop._update_rally_bar(bar)
	troop._update_shield_bar(bar)


func _show_ammo(mag: int, hover: bool) -> bool:
	return mag > 0 and not troop.is_dead and (not troop.is_battle_started or hover or troop.reloading or troop.ammo * 4 <= mag)


func _update_reload_bar() -> void:
	var rbar: ProgressBar = troop._reload_bar
	if not rbar:
		return
	var mag: int = int(troop.stats.get("magazine", 0))
	rbar.visible = troop._show_ammo(mag, troop.is_battle_started and troop.is_inside_tree() and troop.get_global_mouse_position().distance_to(troop.global_position) <= troop._grab_radius)
	if mag <= 0 or troop.is_dead:
		return
	rbar.max_value = 1.0
	var col: Color = AMMO_COLOR
	if troop.reloading:
		var total = troop._reload_duration
		rbar.value = clampf(1.0 - troop.reload_left / total, 0.0, 1.0)
		col = RELOAD_COLOR
	else:
		var frac: float = clampf(float(troop.ammo) / float(mag), 0.0, 1.0)
		rbar.value = frac
		col = AMMO_LOW_COLOR if frac <= 0.25 else AMMO_COLOR
	if troop._ammo_fill:
		troop._ammo_fill.bg_color = col


