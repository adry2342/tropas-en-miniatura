extends Control
## Viñetas de 174 × 80. El paisaje se dibuja una vez y el movimiento
## se limita a la figura, la luz y los detalles del primer plano.
const PALETTES := {
	"soldado": ["ef5043","ffd85a","cb5542","662b40"],
	"medico": ["189b9a","daffbb","459795","19485c"],
	"comunicaciones": ["345cb9","96f4fc","467fba","262c5d"],
	"mecanico": ["f38723","fff093","bc6438","4d3241"],
	"infiltrado": ["342576","dc92fc","8051a8","261c50"],
	"vigia": ["1865aa","ffdf97","618cb0","1e395b"],
	"saboteador": ["941d46","ffa639","ad3343","401f38"],
	"": ["3988c6","ffed99","508f90","1b4a58"]
}
const RECRUITS := [
	["3587b9","ffef9a","528f90","1b4a58"],
	["5075bb","fcc4aa","7675a3","29365b"],
	["209b9f","ffed99","509b79","1a5050"]
]
var role: String
var colors: Array[Color] = []
var phase := 0.0
var active := false
var focus := 0.0
var elapsed := 0.0
var rig: TroopRig
var _lights := Node2D.new()
var _figure := TextureRect.new()


func setup(card: TroopCard, index: int, selected: bool) -> void:
	role = card.specialty.id if card.specialty else ""
	var palette: Array = PALETTES.get(role, PALETTES[""])
	if role.is_empty():
		palette = RECRUITS[absi(card.unit_name.hash()) % RECRUITS.size()]
	for code in palette:
		colors.append(Color(code))
	phase = index * 2.4
	active = selected
	position = Vector2(4, 4)
	size = Vector2(174, 80)
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_lights)
	_lights.draw.connect(_effects)
	_figure.mouse_filter = MOUSE_FILTER_IGNORE
	_figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figure.position = Vector2(33, -1)
	_figure.size = Vector2(108, 82)
	add_child(_figure)
	UiKit.mount_portrait(_figure, card, 75)
	rig = _figure.get_node_or_null("PortraitRig")
	if rig:
		rig.animate(phase, false, 0, false)


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed < 0.033:
		return
	var dt := elapsed
	elapsed = 0
	phase += dt
	var hover: bool = active or (not UiKit.is_touch() and get_parent().is_hovered())
	focus = move_toward(focus, 1.0 if hover else 0.0, dt * 5)
	_figure.position.x = 33 + focus * 3
	if rig:
		rig.animate(dt, false, 0, false)
	_lights.queue_redraw()


func _poly(points: Array, tint: Color) -> void:
	var shape := PackedVector2Array()
	for i in range(0, points.size(), 2):
		shape.append(Vector2(points[i], points[i+1]))
	draw_colored_polygon(shape, tint)
	shape.append(shape[0])
	draw_polyline(shape, tint, 0.65, true)


func _pine(x: float, y: float, h: float, tint: Color) -> void:
	for i in 3:
		var w := h * (0.16 + 0.045 * i)
		var top := y - h + h * 0.26 * i
		_poly([x,top,x+w,top+h*0.49,x-w,top+h*0.49], tint)


func _draw() -> void:
	var sky := colors[0]
	var sun := colors[1]
	var far := colors[2]
	var ink := colors[3]
	draw_polygon([Vector2.ZERO,Vector2(174,0),Vector2(174,64),Vector2(0,64)], [sky,sky,sun,sun])
	var disk := Vector2(103, 37)
	for r in [48, 36, 29]:
		draw_circle(disk, r, Color(sun, 0.22))
	draw_circle(disk, 23, Color("fff7cf"), true, -1, true)
	if role == "infiltrado":
		draw_circle(disk + Vector2(-9,-7), 21, sky)
	else:
		for x in [9, 127]:
			var y := 27 if x == 9 else 17
			_poly([x,y,x+14,y-2,x+19,y-6,x+28,y-5,x+31,y-2,x+51,y], Color("fff9dcaa"))
	_poly([0,44,21,30,29,39,49,21,81,53,112,48,135,27,146,34,162,28,174,42,174,80,0,80], far)
	match role:
		"medico", "vigia", "":
			_poly([35,34,49,21,62,34,50,30,47,34,44,30], Color("fff5d5"))
			for x in [2,17,29,145,157,172]:
				_pine(x,68, 23 + x % 19, ink)
			if role == "medico":
				_poly([24,66,44,39,56,39,73,66], ink)
				_poly([24,66,44,39,61,66], Color("ffedcc"))
				draw_rect(Rect2(41,49,5,14), Color("e64140"))
				draw_rect(Rect2(37,54,13,5), Color("e64140"))
			if role == "vigia":
				for x in [36,51]:
					draw_line(Vector2(x,40), Vector2(x,69), ink, 4)
				_poly([28,35,43,24,59,35,54,35,54,46,33,46,33,35], ink)
				draw_rect(Rect2(37,35,13,6), sun)
		"comunicaciones":
			_poly([0,58,18,53,47,54,67,65,0,75], ink)
			for x in [31,57]:
				draw_line(Vector2(44,23), Vector2(x,60), ink, 4, true)
			for y in [36,45,54]:
				draw_line(Vector2(44-(y-23)*0.34,y), Vector2(44+(y-23)*0.34,y), ink, 3)
			draw_circle(Vector2(44,22),4,Color("ffe173"))
		"infiltrado", "mecanico":
			for x in [0,16,30,46,57,120,139,155,169]:
				var y: int = 31 + (x * 7) % 25
				draw_rect(Rect2(x,y,18,70-y), ink)
				for k in 2:
					draw_rect(Rect2(x+4+k*7,y+5,4,4),sun)
				if role == "mecanico":
					draw_rect(Rect2(x+4,y-11,6,11),ink)
			if role == "mecanico":
				draw_arc(Vector2(42,57),21,0,TAU,32,ink,7,true)
				for i in 10:
					var v := Vector2.RIGHT.rotated(TAU*i/10)
					draw_line(Vector2(42,57)+v*21,Vector2(42,57)+v*28,ink,7,true)
		"saboteador":
			_poly([0,64,26,44,39,27,56,27,77,68],ink)
			_poly([36,27,58,27,52,36,49,31,37,48,41,33],sun)
			_poly([42,29,29,13,46,23,52,5,54,22,69,18,54,29], Color("ffcb36"))
		_:
			draw_line(Vector2(45,23),Vector2(45,68),ink,4)
			_poly([43,23,26,20,10,26,17,32,10,40,28,34,43,37],ink)
			_poly([30,23,32,27,37,27,33,30,34,34,30,31,26,34,27,30,23,27,28,27],sun)
	_poly([0,50,18,58,47,54,81,66,103,63,131,55,147,58,174,43,174,80,0,80],ink)
	_poly([0,76,45,68,68,63,108,63,149,69,174,78,174,80,0,80],ink.lightened(0.16))
	draw_set_transform(Vector2(87,73),0,Vector2(1,0.2))
	draw_circle(Vector2.ZERO,29,Color("09092b99"),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	for x in [0,174]:
		var sign_x := 1 if x == 0 else -1
		_poly([x,0,x+12*sign_x,0,x,12],Color("201b32"))


func _effects() -> void:
	var light := Color("fff8ae")
	for i in 7:
		var t := fposmod(phase * (0.19 + i * 0.011) + i * 0.37, 1.0)
		var x := 10 + (i * 47) % 154 + sin(phase + i) * 5
		var point := Vector2(x, 74 - 59*t)
		var radius := sin(t*PI) * (1.45 + focus)
		_lights.draw_circle(point,radius,light,true,-1,true)
	if role == "comunicaciones":
		for i in 2:
			var u := fposmod(phase * 0.6 + i * 0.5, 1.0)
			_lights.draw_arc(Vector2(44,22),6+16*u,-0.8,0.8,15,Color(light,1-u),2,true)
	if focus > 0:
		var shine := fposmod(phase * 0.65, 1.0)
		var left := Vector2(260 * shine - 40, 0)
		_lights.draw_colored_polygon([left, left + Vector2(18,0), left + Vector2(-14,80), left + Vector2(-32,80)], Color(1,0.96,0.7,focus*0.23))
		for i in 2:
			var start := Vector2(87,40)
			var angle := phase * 1.8 + PI*i
			_lights.draw_arc(start,36,angle,angle+1.15,24,Color(light,focus),2,true)
