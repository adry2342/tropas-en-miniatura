extends Node2D
## Coordenadas en píxeles de la ilustración base. Se mueve con la cabeza.
const INK := Color("211922")
const CLOTH := """
shader_type canvas_item;
uniform vec4 fabric : source_color;
uniform vec4 hair : source_color;
uniform vec4 skin_color : source_color;
uniform bool cropped;
uniform float eye_height;
uniform int piece;
uniform bool covered;
uniform vec2 nod;
uniform float blink;
varying vec4 tint;
void vertex(){ tint = COLOR; }
void fragment(){
	vec2 p = UV * vec2(543.0,724.0);
	if(piece == 0){
		p -= nod * (1.0 - smoothstep(318.0,360.0,p.y));
	}
	vec2 sample_p = p;
	if(piece == 0){
		if(p.x > 320.0 && p.x < 359.0 && p.y > 316.0 && p.y < 330.0){ sample_p.y = 312.0; }
		if(p.x > 315.0 && p.x < 366.0 && p.y > 251.0 && p.y < 303.0){
			sample_p.y = clamp(275.0+(p.y-275.0)/eye_height, p.y, 304.0);
		}
	}
	vec2 uv = sample_p / vec2(543.0,724.0);
	// Derivadas estables incluso en los párpados. Un pequeño sesgo conserva la tinta.
	vec4 c = textureGrad(TEXTURE, uv, dFdx(UV) * 0.78, dFdy(UV) * 0.78);
	float v = max(c.r,max(c.g,c.b));
	if(piece == 0 && p.y < 336.0){
		if(cropped && !covered && (p.y < 178.0 || (p.x > 400.0 && p.y < 260.0))){ c.a = 0.0; }
		if(covered && (p.y < 188.0 || (p.x > 408.0 && p.y < 222.0))){ c.a = 0.0; }
		if(v > 0.11 && (p.y < 183.0 || (p.x < 268.0 && p.y < 235.0) || (p.x < 174.0 && p.y < 287.0))){
			c.rgb = hair.rgb * (0.32 + v * 1.24);
		}
		else if(v > 0.12 && c.r > c.g*1.16){ c.rgb = skin_color.rgb * (v / 0.9); }
		if(blink > 0.0 && p.x > 317.0 && p.x < 362.0 && p.y > 248.0 && p.y < 300.0){
			float lid = 275.0 + (p.x - 340.0) * 0.10;
			if(abs(p.y-lid) > 31.0*(1.0-blink) && p.y > 247.0+(p.x-318.0)*0.32){
				c.rgb = skin_color.rgb;
			}
			if(blink > 0.82 && abs(p.y-lid)<4.0){ c.rgb=vec3(0.06,0.03,0.03); }
		}
	} else if(v > 0.12){
		if(piece == 0 && c.r > c.g*1.2){ c.rgb = skin_color.rgb * (v / 0.9); }
		else if(piece == 2 && v > 0.46 && c.r > c.b*1.12){
			c.rgb = fabric.rgb * v * 1.25;
		} else if(piece != 2 && c.g > c.r * 0.88 && c.g > c.b * 1.18){
			c.rgb = fabric.rgb * (v * 1.85);
		}
	}
	COLOR = c * tint;
}
"""
static var cloth_shader: Shader
# Solo el cuerpo necesita parámetros de animación y rasgos individuales.
static var uniforms: Dictionary[Vector2i, ShaderMaterial] = {}
var style := ""
var base := Color.WHITE
var trim := Color.WHITE
var body_mat: ShaderMaterial
var clock := 0.0
var period := 3.0

var hair_color := Color.WHITE
var feature := 0
var skin := Color.WHITE
var cut := 0
var mouth := 0
var freckles := false
const TONES := ["f8ceaf","673b30","e7ac70","ae6341","f2b48a","86492f","c98754","f4c394"]
const ROLES := ["medico", "soldado", "vigia", "mecanico", "infiltrado", "comunicaciones", "saboteador"]

func dress(pieces: Array, identity: int, enemy: bool, role: String, female: bool) -> void:
	if cloth_shader == null:
		cloth_shader = Shader.new()
		cloth_shader.code = CLOTH
	style = role
	clock = float(identity % 233) * 0.013
	period = 2.7 + float(identity % 17) * 0.09
	base = Color("414255") if enemy else Color("598453")
	trim = Color("fa3847") if enemy else Color("ffd566")
	var pants := Color("51546a") if enemy else Color("d2b88a")
	var palette := [Color("673627"), Color("d97931"), Color("302835"), Color("e6bb65"), Color("82768b")]
	skin = Color(TONES[identity % TONES.size()])
	@warning_ignore("integer_division")
	cut = (identity / 8) % 6
	@warning_ignore("integer_division")
	mouth = (identity / 48) % 5
	@warning_ignore("integer_division")
	freckles = (identity / 240) % 4 == 1
	@warning_ignore("integer_division")
	hair_color = palette[(identity / 960) % palette.size()]
	@warning_ignore("integer_division")
	feature = 1 if female else (2 if (identity / 4800) % 4 == 0 else 0)
	body_mat = ShaderMaterial.new()
	body_mat.shader = cloth_shader
	body_mat.set_shader_parameter("piece", 0)
	body_mat.set_shader_parameter("fabric", base)
	body_mat.set_shader_parameter("hair", hair_color)
	body_mat.set_shader_parameter("skin_color", skin)
	body_mat.set_shader_parameter("cropped", cut != 0)
	@warning_ignore("integer_division")
	body_mat.set_shader_parameter("eye_height", 1.0 - 0.15 * ((identity / 19200) % 3))
	body_mat.set_shader_parameter("covered", style in ROLES)
	pieces[0].material = body_mat
	for i in range(1, pieces.size()):
		var piece := 1 if i < 3 else 2
		var key := Vector2i(int(enemy), piece)
		if not uniforms.has(key):
			var mat := ShaderMaterial.new()
			mat.shader = cloth_shader
			mat.set_shader_parameter("piece", piece)
			mat.set_shader_parameter("fabric", base if piece == 1 else pants)
			uniforms[key] = mat
		pieces[i].material = uniforms[key]
	pose(0.0, Vector2.ZERO)
	queue_redraw()

func pose(delta: float, shift: Vector2) -> void:
	clock += delta
	position = Vector2(-271.5, -362) + shift
	body_mat.set_shader_parameter("nod", shift)
	var phase := fmod(clock, period)
	body_mat.set_shader_parameter("blink", 1.0 - smoothstep(0.024, 0.084, absf(phase - 0.1)))

func patch(points: PackedVector2Array, color: Color, width := 9.0) -> void:
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, INK, width, true)

# El menú reúne los adornos fijos de sus doce reclutas en una textura por ronda.
# El nodo original sigue animando el parpadeo y el desplazamiento de la cabeza.
var _cached := false

func cache_details(atlas: SubViewport, region: Rect2, ink: Material) -> void:
	var stamp := get_script().new() as Node2D
	for key in [&"style", &"base", &"trim", &"hair_color", &"feature", &"skin", &"cut", &"mouth", &"freckles"]:
		stamp.set(key, get(key))
	stamp.scale = region.size / Vector2(560, 480)
	stamp.position = region.position + Vector2(8, 32) * stamp.scale
	atlas.add_child(stamp)
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = atlas.get_texture()
	sprite.material = ink
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.position = Vector2(-8, -32)
	sprite.scale = Vector2.ONE / stamp.scale
	add_child(sprite)
	_cached = true
	queue_redraw()


func _draw() -> void:
	if _cached:
		return
	var shadow := base.darkened(0.4)
	if feature == 1:
		# Mechón recogido detrás de la oreja.
		patch([Vector2(152,206),Vector2(85,201),Vector2(52,247),Vector2(70,235),Vector2(51,304),Vector2(90,283),Vector2(90,309),Vector2(129,262),Vector2(152,251)],hair_color)
		draw_polyline([Vector2(123,220),Vector2(98,227),Vector2(79,262)],hair_color.lightened(0.23),10.0,true)
		draw_line(Vector2(326,251),Vector2(307,233),INK,8.0,true)
	elif feature == 2:
		# Patillas y barba recortada.
		patch([Vector2(248,279),Vector2(265,277),Vector2(278,300),Vector2(316,312),Vector2(348,314),Vector2(371,309),Vector2(368,333),Vector2(345,354),Vector2(301,346),Vector2(306,339),Vector2(267,325)],hair_color,6.0)
		draw_line(Vector2(322,326),Vector2(351,323),INK,6.0,true)
	if cut != 0 and not style in ROLES:
		_haircut()
	if freckles:
		for spot in [Vector2(280,287),Vector2(297,299),Vector2(302,281)]:
			draw_circle(spot,5,skin.darkened(0.39))
	if feature != 2:
		match mouth:
			0: draw_polyline([Vector2(317,311),Vector2(331,321),Vector2(354,317)],INK,7,true)
			1: draw_line(Vector2(318,321),Vector2(354,317),INK,8,true)
			2: _oval(Vector2(341,316),Vector2(10,11),INK)
			3: patch([Vector2(311,305),Vector2(359,308),Vector2(346,324),Vector2(325,322)],Color.WHITE,6)
			4: draw_arc(Vector2(339,343),27,4.0,5.45,12,INK,8,true)
	match style:
		"medico":
			_dome(Color("fffaf0"), 135.0, 155.0)
			draw_rect(Rect2(286,84,37,106),Color("e32742"))
			draw_rect(Rect2(252,118,105,38),Color("e32742"))
		"mecanico":
			_dome(Color("ffb514"), 149.0, 167.0)
			_stroke(Vector2(257,86),Vector2(272,146),36.0,Color("d57c0b"))
			_stroke(Vector2(274,84),Vector2(289,139),22.0,Color("ffe881"))
			_oval(Vector2(281,176),Vector2(188,24),Color("ffbf1d"))
		"soldado":
			_dome(base, 155.0, 182.0)
			_oval(Vector2(261,187),Vector2(191,23),shadow)
			for y in [103,139]:
				draw_polyline([Vector2(237,y),Vector2(285,y-23),Vector2(333,y)],trim,19.0,true)
		"vigia":
			_dome(base, 122.0, 164.0)
			_oval(Vector2(370,178),Vector2(122,26),shadow)
			_oval(Vector2(300,111),Vector2(49,33),Color("e5f7ff"))
			draw_circle(Vector2(311,111),23,INK)
			draw_circle(Vector2(319,102),8,Color.WHITE)
		"comunicaciones":
			_dome(base, 116.0, 159.0)
			_stroke(Vector2(170,213),Vector2(95,88),17.0,INK)
			draw_circle(Vector2(95,88),18,trim)
			_stroke(Vector2(192,271),Vector2(305,316),15.0,INK)
			_oval(Vector2(304,316),Vector2(23,14),shadow)
			_oval(Vector2(173,229),Vector2(69,76),shadow)
			_oval(Vector2(177,229),Vector2(41,49),trim)
			draw_line(Vector2(175,206),Vector2(175,252),INK,14.0,true)
		"infiltrado":
			# Capucha oscura con abertura curva alrededor de la cara.
			var hood := Color("302e45")
			_oval(Vector2(172,216),Vector2(104,132),hood)
			_dome(hood,159.0,177.0)
			draw_arc(Vector2(316,287),111,PI,TAU-0.64,24,INK,17.0,true)
			draw_arc(Vector2(310,287),124,PI,TAU-0.70,24,Color("676080"),13.0,true)
		"saboteador":
			_dome(Color("ab4c27"),134.0,162.0)
			for x in [220,336]:
				_oval(Vector2(x,144),Vector2(59,55),INK)
				draw_circle(Vector2(x,144),40,Color("63d9eb"))
				_stroke(Vector2(x-18,144),Vector2(x+5,121),12.0,Color.WHITE)
	# Pañuelo del uniforme
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
	patch([Vector2(232,334),Vector2(300,356),Vector2(334,354),Vector2(307,410),Vector2(226,361)],trim,7.0)

func _stroke(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	draw_line(a,b,color,width,true)
	draw_circle(a,width * 0.5,color)
	draw_circle(b,width * 0.5,color)


func _haircut() -> void:
	var shine := hair_color.lightened(0.21)
	match cut:
		1: # Rizos
			_oval(Vector2(262,149),Vector2(155,76),hair_color)
			for layer in 2:
				for i in 10:
					var center := Vector2(264,158) + Vector2.from_angle(2.85 + i * 0.41) * Vector2(134,81)
					draw_circle(center,55-layer*10,INK if layer == 0 else hair_color)
					if layer == 1 and i % 2 == 0:
						draw_arc(center,30,3.55,5.1,10,shine,9,true)
		2: # Flequillo liso
			patch([Vector2(119,203),Vector2(133,124),Vector2(182,75),Vector2(292,60),Vector2(374,91),Vector2(413,146),Vector2(411,219),Vector2(363,213),Vector2(355,177),Vector2(349,209),Vector2(264,201),Vector2(245,239),Vector2(202,210)],hair_color)
			draw_line(Vector2(193,118),Vector2(321,107),shine,13,true)
		3: # Tupé
			_oval(Vector2(261,161),Vector2(148,68),hair_color)
			draw_colored_polygon([Vector2(127,168),Vector2(163,202),Vector2(202,211),Vector2(245,233),Vector2(277,196),Vector2(318,210),Vector2(315,179),Vector2(382,211),Vector2(393,154)],hair_color)
			patch([Vector2(175,144),Vector2(244,81),Vector2(374,38),Vector2(436,53),Vector2(422,110),Vector2(368,149),Vector2(284,162)],hair_color)
			draw_circle(Vector2(245,156),51,hair_color)
			draw_arc(Vector2(331,143),72,3.8,5.48,18,shine,15,true)
		4: # Moño alto
			_oval(Vector2(178,81),Vector2(74,67),hair_color)
			_oval(Vector2(262,159),Vector2(156,76),hair_color)
			draw_colored_polygon([Vector2(127,168),Vector2(163,202),Vector2(202,211),Vector2(245,233),Vector2(277,196),Vector2(318,210),Vector2(315,179),Vector2(382,211),Vector2(393,154)],hair_color)
			draw_arc(Vector2(185,88),54,3.5,4.9,14,shine,12,true)
		5: # Raya lateral
			_oval(Vector2(261,153),Vector2(156,76),hair_color)
			draw_colored_polygon([Vector2(127,168),Vector2(163,202),Vector2(202,211),Vector2(245,233),Vector2(277,196),Vector2(318,210),Vector2(315,179),Vector2(382,211),Vector2(393,154)],hair_color)
			patch([Vector2(149,173),Vector2(212,103),Vector2(341,87),Vector2(392,117),Vector2(330,177),Vector2(221,227),Vector2(239,197)],hair_color)
			draw_line(Vector2(222,157),Vector2(315,120),shine,13,true)

func _oval(center: Vector2, axes: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 40:
		points.append(center + Vector2.from_angle(TAU * i / 40.0) * axes)
	patch(points,color,12.0)


func _dome(color: Color, height: float, width: float) -> void:
	var center := Vector2(260,193)
	height = minf(height, 123.0)
	var points := PackedVector2Array()
	for i in 33:
		points.append(center + Vector2.from_angle(PI + PI * i / 32.0) * Vector2(width,height))
	for i in range(1,16):
		points.append(center + Vector2.from_angle(PI * i / 16.0) * Vector2(width,21))
	patch(points,color,13.0)
	var highlight := PackedVector2Array()
	for i in 11:
		highlight.append(center + Vector2.from_angle(3.62 + i * 0.065) * Vector2(width-25,height-25))
	draw_polyline(highlight,color.lightened(0.32),15.0,true)
