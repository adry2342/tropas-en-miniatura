extends CanvasLayer
## Datos comunes a la preparación y al combate, incluso durante los relevos.
const Paint := preload("res://Scripts/UI/endless_art.gd")
var _hearts := preload("res://Scripts/UI/endless_lives.gd").new()
var _last_wave := -1
var _last_lives := -1
var _last_reserves := -1
var _stats := UiKit.label("", 17, UiKit.TEXT)
var _formation := Button.new()
@onready var _stage := GameStateManager.current_stage
@onready var _battle := get_parent() as BattleController


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	var panel := UiKit.panel(UiKit.BG, UiKit.GOLD, 12, 2, 6)
	var enamel := Paint.enamel(Color("263c56"), Paint.GOLD, 2)
	enamel.content_margin_left = 9
	enamel.content_margin_right = 9
	panel.add_theme_stylebox_override("panel", enamel)
	var center := CenterContainer.new()
	add_child(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	center.add_child(panel)
	center.offset_top = UiKit.safe_margins(get_viewport()).top + 6
	var row := HBoxContainer.new()
	panel.add_child(row)
	row.add_theme_constant_override("separation", 12)
	row.add_child(_stats)
	row.add_child(_hearts)
	UiKit.pop(panel)
	_formation.text = "Formación"
	_formation.custom_minimum_size = Vector2(114, 46)
	Paint.button(_formation, Color("147556"), Color("9fffb6"))
	_formation.pressed.connect(_return_to_formation)
	row.add_child(_formation)
	_refresh()
	if _last_lives == 1:
		EventBus.battle_fight_started.connect(_last_life, CONNECT_ONE_SHOT)


func _last_life() -> void:
	var warning := UiKit.label("¡Última vida!", 32, Color("ff866c"))
	warning.add_theme_constant_override("outline_size", 7)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(warning)
	warning.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	warning.position.y = UiKit.safe_margins(get_viewport()).top + 72
	var tween := warning.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tween.tween_interval(1.2)
	tween.tween_property(warning, "modulate:a", 0.0, 0.3)
	tween.tween_callback(warning.queue_free)


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	var gsm := GameStateManager
	_formation.visible = gsm.run_phase == gsm.PHASE_PLANNING and not get_tree().paused
	if _last_wave == _battle.endless_wave and _last_lives == gsm.endless_lives and _last_reserves == _battle.endless_reserves:
		return
	_last_wave = _battle.endless_wave
	_last_lives = gsm.endless_lives
	_last_reserves = _battle.endless_reserves
	_stats.text = " Ronda %d   ·   Oleada %d/%d   ·   Refuerzos %d   " % [
		_stage, _last_wave, _battle.endless_waves, _last_reserves]
	_hearts.set_lives(_last_lives)
	UiKit.pop(_stats)


func _return_to_formation() -> void:
	var gsm := GameStateManager
	if gsm.run_phase != gsm.PHASE_PLANNING or get_tree().paused or gsm.ui_blocking:
		return
	if gsm._can_persist() and not gsm.save_run():
		UiKit.show_tip_popup(_formation, "No se pudo guardar la formación.")
		return
	gsm.deployed_troops_data.clear()
	gsm.run_phase = gsm.PHASE_MAP
	get_tree().change_scene_to_file("res://Scenes/UI/endless_roster.tscn")
