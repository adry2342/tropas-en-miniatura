extends CanvasLayer
## Datos comunes a la preparación y al combate, incluso durante los relevos.
const Paint := preload("res://Scripts/UI/endless_art.gd")
const Art := preload("res://Scripts/UI/supply_art.gd")
var _hearts: Array[TextureRect] = []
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
	var lives := HBoxContainer.new()
	lives.add_theme_constant_override("separation", 0)
	row.add_child(lives)
	for i in 3:
		var heart := UiKit.icon_rect(Art.icon("health"), 28)
		_hearts.append(heart)
		lives.add_child(heart)
	UiKit.pop(panel)
	_formation.text = "Formación"
	_formation.custom_minimum_size = Vector2(114, 46)
	Paint.button(_formation, Color("147556"), Color("9fffb6"))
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
	_stats.text = " Ronda %d   ·   Oleada %d/%d   ·   Refuerzos %d   " % [
		_stage, _last_wave, _battle.endless_waves, _last_reserves]
	for i in _hearts.size():
		_hearts[i].modulate = Color.WHITE if i < _last_lives else Color(0.5, 0.55, 0.7, 0.45)
	UiKit.pop(_stats)


func _return_to_formation() -> void:
	var gsm := GameStateManager
	if gsm.run_phase != gsm.PHASE_PLANNING or get_tree().paused or gsm.ui_blocking:
		return
	gsm.save_run()
	gsm.deployed_troops_data.clear()
	gsm.run_phase = gsm.PHASE_MAP
	get_tree().change_scene_to_file("res://Scenes/UI/endless_roster.tscn")
