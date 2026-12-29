extends CanvasLayer
## Datos comunes a la preparación y al combate, incluso durante los relevos.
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
	_formation.text = "Formación"
	UiKit.style_button(_formation, Color("284f51"), Color("78f3cd"))
	_formation.pressed.connect(_return_to_formation)
	row.add_child(_formation)
	_refresh()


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
	_stats.text = " Ronda %d   ·   Oleada %d/%d   ·   Refuerzos %d   ·   Vidas %d/3 " % [
		_stage, _last_wave, _battle.endless_waves, _last_reserves, _last_lives]


func _return_to_formation() -> void:
	var gsm := GameStateManager
	if gsm.run_phase != gsm.PHASE_PLANNING or get_tree().paused or gsm.ui_blocking:
		return
	gsm.save_run()
	gsm.deployed_troops_data.clear()
	gsm.run_phase = gsm.PHASE_MAP
	get_tree().change_scene_to_file("res://Scenes/UI/endless_roster.tscn")
