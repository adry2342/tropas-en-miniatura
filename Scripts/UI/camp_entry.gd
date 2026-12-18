extends CanvasLayer
# Se mantiene por encima de ambas escenas solo durante el recorrido.
const INK := Color("18273b")
const DOOR := Vector2(743,374)
var destination: String
var world := Node2D.new()
var tent := Node2D.new()
var soldier := TroopRig.new()
var elapsed := 0.0
var shade := ColorRect.new()
var switching := false

func _ready() -> void:
	layer = 90
	add_child(world)
	var hills := preload("res://Scripts/UI/frontline.gd").new()
	hills.dim_landscape = false
	world.add_child(hills)
	hills.scale = Vector2.ONE
	world.add_child(tent)
	tent.draw.connect(_camp.bind(tent))
	world.add_child(soldier)
	soldier.configure(153,false,false,723,"",false)
	soldier.set_weapon(load("res://Resources/Weapons/fusil_asalto.tres"))
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("10192e")
	shade.modulate.a = 0.0
	_process(0.0)

func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if switching:
		return
	elapsed += dt
	var t := elapsed
	var size := get_viewport().get_visible_rect().size
	var progress := clampf((t-0.09)/1.62,0.0,1.0)
	var enter := smoothstep(0.62,1.0,progress)
	var zoom := 1.0 + 0.22*smoothstep(0.1,1.67,t) + 4.8*pow(smoothstep(1.48,2.1,t),2)
	var focal := Vector2(576,324).lerp(DOOR,smoothstep(0.44,2.0,t))
	world.scale = size/Vector2(1152,648)*zoom
	world.position = (size*0.5 - focal*world.scale).clamp(size*(1.0-zoom),Vector2.ZERO)
	world.modulate.a = smoothstep(0.0,0.31,t)
	var height := lerpf(153,105,enter)
	soldier.scale = Vector2.ONE * height/TroopRig.SRC_H
	soldier.position = Vector2(147+596*progress,549-89*enter-height*0.49)
	soldier.animate(dt,progress < 1.0,158.0,false)
	soldier.modulate = Color.WHITE.lerp(INK,smoothstep(0.84,0.99,progress))
	soldier.modulate.a = 1.0-smoothstep(0.91,1.0,progress)
	shade.modulate.a = smoothstep(1.78,2.08,t)
	tent.queue_redraw()
	if t >= 2.08:
		_enter_room()

func _enter_room() -> void:
	switching = true
	var tree := get_tree()
	var result := tree.change_scene_to_file(destination)
	if result != OK:
		push_error("No se pudo abrir " + destination)
		queue_free()
		return
	await tree.scene_changed
	world.hide()
	var room := tree.current_scene.get_node_or_null("Room") as Control
	var reveal := create_tween().set_parallel()
	reveal.tween_property(shade,"modulate:a",0.0,0.36)
	if room:
		var base := room.scale
		var origin := room.position
		reveal.tween_property(room,"scale",base,0.58).from(base*1.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		reveal.tween_property(room,"position",origin,0.58).from(origin-room.size*base*0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await reveal.finished
	if room and is_instance_valid(room):
		tree.current_scene._fit_room()
		tree.current_scene.offer_tour()
	queue_free()

func _shape(c: Node2D, points: PackedVector2Array, tint: Color, width := 5.0) -> void:
	c.draw_colored_polygon(points,tint)
	points.append(points[0])
	c.draw_polyline(points,INK,width,true)

func _camp(c: Node2D) -> void:
	c.draw_rect(Rect2(0,291,1152,357),Color("82aa51"))
	_shape(c,[Vector2(-20,464),Vector2(756,421),Vector2(831,469),Vector2(80,700),Vector2(-20,700)],Color("deb273"),2.0)
	for i in 46:
		var x := (i*191)%1152
		var y := 331+(i*83)%299
		c.draw_line(Vector2(x,y),Vector2(x+16,y-3),Color("32322236"),4,true)
	c.draw_line(Vector2(742,204),Vector2(742,42),INK,7,true)
	var wave := sin(elapsed*8)*7
	_shape(c,[Vector2(742,46),Vector2(853,52+wave),Vector2(827,76),Vector2(853,105+wave),Vector2(742,100)],Color("ec5340"))
	c.draw_circle(Vector2(775,73),13,Color("ffe994"))
	for x in [393]:
		c.draw_line(Vector2(x,268),Vector2(x-110,481),INK,4,true)
		c.draw_line(Vector2(x-120,457),Vector2(x-109,489),INK,10,true)
	_shape(c,[Vector2(365,270),Vector2(602,236),Vector2(602,465),Vector2(346,438)],Color("476047"))
	_shape(c,[Vector2(346,275),Vector2(499,149),Vector2(743,154),Vector2(585,299)],Color("a7bc67"))
	_shape(c,[Vector2(572,293),Vector2(743,151),Vector2(911,292),Vector2(936,468),Vector2(552,468)],Color("78954c"),7.0)
	_shape(c,[Vector2(555,292),Vector2(743,132),Vector2(933,292),Vector2(910,306),Vector2(743,166),Vector2(576,307)],Color("c0ca71"))
	_shape(c,[Vector2(643,468),Vector2(679,289),Vector2(807,289),Vector2(843,468)],Color("10192e"))
	for d in [-1,1]:
		var edge: int = 743+d*65
		_shape(c,[Vector2(edge,287),Vector2(743+d*121,388),Vector2(743+d*97,466)],Color("b1c765"))
	_shape(c,[Vector2(615,226),Vector2(871,226),Vector2(871,288),Vector2(615,288)],Color("304057"))
	c.draw_string(UiKit.face(true),Vector2(615,267),"CUARTEL",HORIZONTAL_ALIGNMENT_CENTER,256,33,Color("ffda53"))
	for i in 3:
		var x := 386+53*i
		c.draw_rect(Rect2(x,316,44,57),INK)
		c.draw_rect(Rect2(x+5,322,34,41),Color("78c4cf"))
	for p in [Vector2(909,408),Vector2(997,408),Vector2(955,333)]:
		c.draw_rect(Rect2(p,Vector2(89,75)),Color("ac703d"))
		c.draw_rect(Rect2(p,Vector2(89,75)),INK,false,6)
		c.draw_line(p+Vector2(9,9),p+Vector2(79,66),Color("e2ad5c"),11,true)
		c.draw_line(p+Vector2(79,9),p+Vector2(9,66),Color("e2ad5c"),11,true)
	c.draw_set_transform(soldier.position+Vector2(0,74-23*smoothstep(1.1,1.72,elapsed)),0,Vector2(1,0.2))
	c.draw_circle(Vector2.ZERO,69,Color(0.05,0.07,0.08,0.36*soldier.modulate.a))
