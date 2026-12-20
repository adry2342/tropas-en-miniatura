extends CanvasLayer
# Decorado sin colisiones ni consumo del generador aleatorio de la partida.
const INK := Color("24405c")
const LIGHT := Color("f6fdff")
const BLUE := Color("8dbce3")
var ground := Node2D.new()
var flakes := MultiMeshInstance2D.new()
var wind := ShaderMaterial.new()
var time := 0.0
const Art := preload("res://Scripts/Troops/figurine_art.gd")
const SNOW := """
shader_type canvas_item;
uniform float seconds;
void vertex() {
	float i = float(INSTANCE_ID);
	float radius = 1.4 + mod(i, 4.) * .68;
	float y = mod(67.*i + seconds*(26.+mod(i,37.)),668.) - 10.;
	float x = mod(211.*i + seconds*15. + sin(seconds*1.3+i)*12.,1172.) - 10.;
	VERTEX = VERTEX * radius + vec2(x,y);
}
"""

func _ready() -> void:
	layer = -10
	add_child(ground)
	add_child(flakes)
	ground.draw.connect(_paint)
	_prepare_snow()
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	ground.scale = get_viewport().get_visible_rect().size / Vector2(1152,648)
	flakes.scale = ground.scale

func _process(dt: float) -> void:
	time += dt
	wind.set_shader_parameter("seconds",time)


func _prepare_snow() -> void:
	var shader := Shader.new()
	shader.code = SNOW
	wind.shader = shader
	flakes.material = wind
	flakes.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	flakes.texture = Art.texture("snow",Rect2i(-32,-32,64,64), """
<g stroke="none"><circle cx="4" cy="7" r="22" fill="#79acd8" opacity=".35"/>
<circle r="22" fill="#ffffff" opacity=".93"/></g>""")
	var quad := QuadMesh.new()
	quad.size = Vector2(2.9,2.9)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_2D
	batch.mesh = quad
	batch.instance_count = 115
	batch.custom_aabb = AABB(Vector3(-12,-12,-1),Vector3(1176,672,2))
	for i in batch.instance_count:
		batch.set_instance_transform_2d(i,Transform2D.IDENTITY)
	flakes.multimesh = batch


func _poly(points: PackedVector2Array, color: Color, outline := 0.0) -> void:
	ground.draw_colored_polygon(points,color)
	if outline > 0.0:
		points.append(points[0])
		ground.draw_polyline(points,INK,outline,true)

func _oval(p: Vector2, radii: Vector2, col: Color, angle := 0.0) -> void:
	var radius := maxf(radii.x, radii.y)
	ground.draw_set_transform(p,angle,radii / radius)
	ground.draw_circle(Vector2.ZERO,radius,col,true,-1,true)
	ground.draw_set_transform(Vector2.ZERO)

func _paint() -> void:
	ground.draw_rect(Rect2(0,0,1152,648),Color("c9e8f7"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 38041
	for i in 51:
		var p := Vector2(rng.randf_range(0,1152),rng.randf_range(0,648))
		var w := rng.randf_range(49,147)
		var col := Color("daeffa") if i%3 else Color("b9dcf1")
		_oval(p,Vector2(w,0.26*w),col,-0.09)
		_oval(p+Vector2(w*0.49,-w*0.19),Vector2(w*0.47,0.15*w),col,-0.09)
	# Camino de nieve prensada, con dos rodadas y pisadas alternas.
	var road := PackedVector2Array()
	for i in range(-2,37):
		road.append(Vector2(577+sin(i*0.17)*54,i*20))
	for band in [[219,Color("f2fbff")],[204,Color("b1d5eb")],[194,Color("bfddf0")]]:
		ground.draw_polyline(road,band[1],band[0],true)
	for i in range(1,road.size()):
		var p := road[i]
		var angle := (p-road[i-1]).angle()-PI*0.5
		for x in [-59,59]:
			var q := p+Vector2(x,0).rotated(angle)
			for k in [-1,1]:
				var a := q+Vector2(k*10,-3).rotated(angle)
				ground.draw_line(a,q,Color("a7cde5"),5,true)
		var step := p+Vector2(12 if i%2 else -5,0)
		_oval(step,Vector2(4,7),Color("93bcd9"),angle)
		_oval(step+Vector2(0,10),Vector2(3.5,2),Color("93bcd9"),angle)
	for i in 78:
		var p := Vector2(rng.randf_range(0,1152),rng.randf_range(0,648))
		ground.draw_line(p,p+Vector2(14,-2),Color("eefaff"),2,true)
		ground.draw_line(p+Vector2(6,4),p+Vector2(28,1),Color("f7fdff"),3,true)
	for k in 2:
		var y := 0 if k==0 else 656
		for i in 23:
			var p := Vector2(i*54,y+rng.randf_range(-11,11))
			_oval(p+Vector2(0,6),Vector2(56,24),BLUE)
			_oval(p,Vector2(56,24),LIGHT)
	for i in 24:
		var x := i*55-42
		if x > 434 and x < 691:
			continue
		_pine(Vector2(x,rng.randf_range(38,88)),rng.randf_range(0.65,1.16))
	for p in [Vector2(6,181),Vector2(1148,163),Vector2(-13,432),Vector2(1178,446),Vector2(49,666),Vector2(1127,649),Vector2(110,687),Vector2(1045,693)]:
		_pine(p,1.17)
	_crate(Vector2(168,651))
	_crate(Vector2(1011,659))
	_snowman(Vector2(779,645))

func _pine(p: Vector2, k: float) -> void:
	_oval(p+Vector2(13,0),Vector2(54,12)*k,Color("82afd997"))
	ground.draw_set_transform(p,0,Vector2.ONE*k)
	ground.draw_rect(Rect2(-8,-28,16,30),INK)
	for i in 3:
		var w := 49.0-i*9
		var y := -11.0-i*32
		_poly([Vector2(-w,y-4),Vector2(0,y-76),Vector2(w,y-4),Vector2(w*0.4,y+2),Vector2(0,y+9),Vector2(-w*0.55,y+4)],Color("287179"),4)
		_poly([Vector2(-w,y-15),Vector2(0,y-80),Vector2(w,y-15),Vector2(w*0.6,y-9),Vector2(w*0.36,y-14),Vector2(0,y-4),Vector2(-w*0.37,y-12),Vector2(-w*0.7,y-9)],Color("a8d1ed"),3)
		_poly([Vector2(-w+4,y-17),Vector2(0,y-77),Vector2(w*0.5,y-25),Vector2(w*0.2,y-29),Vector2(-4,y-15),Vector2(-w*0.45,y-21)],LIGHT)
	ground.draw_set_transform(Vector2.ZERO)

func _crate(p: Vector2) -> void:
	ground.draw_set_transform(p,-0.08)
	ground.draw_rect(Rect2(-34,-55,68,58),Color("b47a49"))
	ground.draw_rect(Rect2(-34,-55,68,58),INK,false,4)
	for d in [-1,1]:
		ground.draw_line(Vector2(-28*d,-48),Vector2(28*d,-4),Color("e3b572"),7,true)
	_poly([Vector2(-38,-54),Vector2(-27,-65),Vector2(22,-66),Vector2(39,-57),Vector2(33,-43),Vector2(10,-49),Vector2(-8,-41),Vector2(-14,-49),Vector2(-35,-45)],LIGHT,3)
	ground.draw_set_transform(Vector2.ZERO)

func _snowman(p: Vector2) -> void:
	_oval(p,Vector2(49,8),BLUE)
	ground.draw_set_transform(p,0)
	for d in [-1,1]:
		ground.draw_line(Vector2(16*d,-23),Vector2(d*45,-51),Color("66452c"),5,true)
	for y in [-22,-61]:
		var radius := 26 if y==-22 else 20
		ground.draw_circle(Vector2(0,y),radius+3,INK)
		ground.draw_circle(Vector2(0,y),radius,Color("a2cde9"))
		ground.draw_circle(Vector2(-3,y-3),radius-3,LIGHT)
	ground.draw_line(Vector2(-20,-43),Vector2(20,-43),Color("e84636"),10,true)
	ground.draw_line(Vector2(12,-44),Vector2(22,-22),Color("c83b30"),9,true)
	for x in [-12,3]:
		ground.draw_circle(Vector2(x,-61),3,INK)
	_poly([Vector2(-6,-58),Vector2(-27,-55),Vector2(-6,-52)],Color("ff8c35"),1.5)
	_poly([Vector2(-25,-67),Vector2(-19,-83),Vector2(-9,-89),Vector2(8,-89),Vector2(19,-82),Vector2(24,-66)],Color("668450"),3)
	ground.draw_line(Vector2(-27,-67),Vector2(26,-67),INK,5,true)
	ground.draw_set_transform(Vector2.ZERO)
