extends Control
## El primer fotograma continúa el logo centrado del arranque.

const MENU := "res://Scenes/UI/main_menu.tscn"
const SEEN := &"tropas_intro_seen"

@onready var stage: Node2D = $Stage
@onready var soldier: Sprite2D = $Stage/Soldier
var _leaving := false


func _ready() -> void:
	if get_tree().root.has_meta(SEEN):
		_finish.call_deferred()
		return
	get_tree().root.set_meta(SEEN, true)
	resized.connect(_layout)
	_layout()
	var title := Node2D.new()
	title.position.y = 73
	title.rotation_degrees = -3
	stage.add_child(title)
	var authors := UiKit.label("Adrián Rouco Insua y Sergio García Figueiras", 19, Color("8ed8de"))
	authors.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	authors.size = Vector2(820, 40)
	authors.position = Vector2(-410, 241)
	authors.modulate.a = 0.0
	stage.add_child(authors)

	var tween := create_tween().set_parallel()
	tween.tween_property(soldier, "position:y", -131.0, 0.58).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(soldier, "rotation_degrees", -10.0, 0.23)
	tween.tween_property(soldier, "rotation_degrees", 0.0, 0.42).set_delay(0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 2:
		var line := UiKit.label("TROPAS" if i == 0 else "EN MINIATURA",
				91 if i == 0 else 52, Color("ffcc35") if i == 0 else Color("fff7db"))
		line.size = Vector2(820, 120)
		line.position = Vector2(-410, -83 if i == 0 else 20)
		line.pivot_offset = line.size / 2
		line.scale = Vector2.ZERO
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_constant_override("outline_size", 17 if i == 0 else 13)
		line.add_theme_constant_override("shadow_offset_y", 8)
		line.add_theme_constant_override("shadow_outline_size", 14)
		title.add_child(line)
		tween.tween_property(line, "scale", Vector2.ONE, 0.42).set_delay(0.32 + i * 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6:
		_spark(tween, i)
	tween.tween_property(authors, "modulate:a", 1.0, 0.35).set_delay(0.89)
	tween.tween_property(authors, "position:y", 217.0, 0.35).set_delay(0.89).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.chain().tween_interval(1.38)
	tween.chain().tween_property(stage, "modulate:a", 0.0, 0.24)
	tween.chain().tween_callback(_finish)


func _layout() -> void:
	stage.position = size / 2
	stage.scale = Vector2.ONE * minf(size.x / 1152.0, size.y / 648.0)


func _spark(tween: Tween, index: int) -> void:
	var spark := Polygon2D.new()
	spark.polygon = PackedVector2Array([
		Vector2(0, -21), Vector2(4, -4), Vector2(15, 0), Vector2(4, 4),
		Vector2(0, 21), Vector2(-4, 4), Vector2(-15, 0), Vector2(-4, -4)])
	spark.color = Color("ffcc35") if index % 2 == 0 else Color("fff7db")
	var direction := Vector2.RIGHT.rotated(-0.65 + 0.52 * (index % 3))
	if index >= 3:
		direction.x *= -1
	spark.position = Vector2(0, -131) + direction * 118
	spark.scale = Vector2.ZERO
	stage.add_child(spark)
	var delay := 0.43 + (index % 3) * 0.08
	tween.tween_property(spark, "position", spark.position + direction * 94, 0.55).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(spark, "scale", Vector2.ONE, 0.17).set_delay(delay)
	tween.tween_property(spark, "scale", Vector2.ZERO, 0.38).set_delay(delay + 0.17)


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event is InputEventKey
			or event is InputEventMouseButton or event is InputEventScreenTouch
			or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _leaving:
		return
	_leaving = true
	Audio.music(&"menu", 0.8)
	get_tree().change_scene_to_file(MENU)
