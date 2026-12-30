extends RefCounted
## Relieve e interacción comunes a las tarjetas y los mandos de Infinito.
const INK := Color("201b32")
const CREAM := Color("fff5d5")
const GOLD := Color("ffce43")
const AQUA := Color("95efff")


static func enamel(fill: Color, edge: Color, depth := 4) -> StyleBoxFlat:
	var style := UiKit.style(fill, edge, 14, 3, 1)
	style.border_width_bottom = 5
	style.shadow_color = INK
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, depth)
	return style


static func button(btn: Button, fill: Color, edge: Color) -> void:
	UiKit.style_button(btn, fill, edge, CREAM, 14, 1)
	btn.add_theme_stylebox_override("normal", enamel(fill, edge))
	btn.add_theme_stylebox_override("hover", enamel(fill.lightened(0.16), Color.WHITE))
	btn.add_theme_stylebox_override("pressed", enamel(fill.darkened(0.15), GOLD, 1))
	btn.add_theme_stylebox_override("disabled", enamel(Color("445264"), Color("80909f")))
	btn.add_theme_color_override("font_disabled_color", Color("d7dbe0"))
	btn.button_down.connect(_scale.bind(btn, 0.94))
	btn.button_up.connect(_scale.bind(btn, 1.0))
	if not UiKit.is_touch():
		btn.mouse_entered.connect(_scale.bind(btn, 1.035))
		btn.mouse_exited.connect(_scale.bind(btn, 1.0))


static func _scale(btn: Button, factor: float) -> void:
	if btn.disabled or not btn.is_inside_tree():
		return
	btn.pivot_offset = btn.size / 2
	var prev: Tween = btn.get_meta("hover_motion", null) if btn.has_meta("hover_motion") else null
	if prev:
		prev.kill()
	var tween := btn.create_tween()
	btn.set_meta("hover_motion", tween)
	tween.tween_property(btn, "scale", Vector2.ONE * factor, 0.12).set_trans(Tween.TRANS_QUAD)


static func arrive(node: Control, offset: Vector2, delay := 0.0) -> void:
	var target := node.position
	node.position += offset
	node.modulate.a = 0
	var tween := node.create_tween().set_parallel()
	tween.tween_property(node, "modulate:a", 1.0, 0.12).set_delay(delay)
	tween.tween_property(node, "position", target, 0.32).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func burst(parent: Control, origin: Vector2) -> void:
	for i in 9:
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([Vector2(0,-10),Vector2(3,-3),Vector2(8,0),
			Vector2(3,3),Vector2(0,10),Vector2(-3,3),Vector2(-8,0),Vector2(-3,-3)])
		spark.color = GOLD if i % 2 else CREAM
		spark.position = origin
		spark.z_index = 8
		parent.add_child(spark)
		var dest := origin + Vector2.RIGHT.rotated(TAU * i / 9) * (65 + i % 3 * 15)
		var tween := spark.create_tween().set_parallel()
		tween.tween_property(spark, "position", dest, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "rotation", PI, 0.42)
		tween.tween_property(spark, "scale", Vector2.ZERO, 0.27).set_delay(0.15)
		tween.chain().tween_callback(spark.queue_free)


static func landscape(parent: Control) -> void:
	var sky := ColorRect.new()
	sky.color = Color("68c9f5")
	parent.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 4:
		var cloud := UiKit.icon_rect(preload("res://Assets/Frontline/cloud.svg"), 1)
		sky.add_child(cloud)
		cloud.size = Vector2(300, 112)
		cloud.position = Vector2(i * 410 - 240, 6 + (i % 2) * 55)
		var drift := cloud.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		drift.tween_property(cloud, "position:x", cloud.position.x + 185, 16 + i)
		drift.tween_property(cloud, "position:x", cloud.position.x, 16 + i)
	var valley := UiKit.icon_rect(preload("res://Assets/Frontline/valley.svg"), 1)
	sky.add_child(valley)
	valley.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	valley.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	valley.anchor_top = 0.17
	valley.offset_top = 0
