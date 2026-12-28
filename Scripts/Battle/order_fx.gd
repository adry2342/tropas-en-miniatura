extends Node2D
## Señales de las órdenes doradas y de algunas armaduras. Ninguna dibuja círculos en el suelo: a quién le afecta
## lo dice un icono sobre su cabeza ("marca"), que dura lo mismo que el efecto.
const MARK := 26.0
var order: String
var icon: Texture2D # "marca"
var who: Node2D
var life := 0.7
var elapsed := 0.0
const INK := Color("231d32")
const GOLD := Color("ffd653")
const BLUE := Color("61e6ed")

var turn := -1
var fired := false

func _process(dt: float) -> void:
	elapsed += dt / maxf(Engine.time_scale,0.001) if order=="ruleta_rusa" else dt
	queue_redraw()
	if order=="ruleta_rusa":
		return
	if order == "marca":
		if not is_instance_valid(who) or who.is_dead or who.celebrating:
			queue_free()
			return
		global_position = who.global_position + Vector2(0, -who.overlay_top() - MARK * 0.75)
	var duration := 4.0 if order == "ultimo_en_pie" else life
	modulate.a = clampf((duration-elapsed)*5,0,1)
	if elapsed >= duration:
		queue_free()

func _disk(at: Vector2,r: float,c: Color) -> void:
	draw_circle(at,r,c,true,-1,true)

func _stroke(a: Vector2,b: Vector2,c: Color,w: float) -> void:
	draw_line(a,b,INK,w+3,true)
	draw_line(a,b,c,w,true)

func _shape(points: PackedVector2Array,c: Color,w := 3.0) -> void:
	draw_colored_polygon(points,c)
	points.append(points[0])
	draw_polyline(points,INK,w,true)

func _sparks(at: Vector2,t: float,r: float) -> void:
	if t<=0 or t>=1:
		return
	for i in 12:
		var v := Vector2.RIGHT.rotated(i*TAU/12+0.2)
		var p := at+v*r*(1.0-pow(1.0-t,3))*(1.0 if i%2 else 0.72)
		var a := v*9*sin(PI*t)
		var b := a.orthogonal()*0.43
		draw_colored_polygon([p+a,p+b,p-a,p-b],GOLD if i%2 else Color.WHITE)

func _draw() -> void:
	var k := minf(elapsed / 0.6,1)
	if order=="ruleta_rusa":
		_drum()
	elif order=="ultimo_en_pie":
		_banner()
	elif order == "armadura_reactiva" or order == "placas_desechables":
		var plates := order == "placas_desechables"
		var count := 4 if plates else 12
		for i in count:
			var dir := Vector2.RIGHT.rotated(TAU * (i+0.5)/count)
			var pos := dir*(12+k*(36 if plates else 110)) + Vector2(0,40*k*k-26 if plates else 0)
			draw_set_transform(pos,dir.angle()+k*(4 if plates else 0),Vector2.ONE*(1-k*0.75))
			if plates:
				draw_rect(Rect2(-8,-5,16,10),INK)
				draw_rect(Rect2(-6,-3,12,6),BLUE)
			else:
				draw_line(Vector2(-12,0),Vector2(7,0),INK,7,true)
				draw_line(Vector2(-12,0),Vector2(7,0),GOLD,3,true)
	elif order == "marca":
		var pop := MARK * (1.0 + 0.45 * maxf(0.0, 1.0 - elapsed / 0.18))
		draw_texture_rect(icon, Rect2(-pop / 2, -pop / 2, pop, pop), false)

func _banner() -> void:
	var t := smoothstep(0,0.32,elapsed)
	var base := Vector2(-24,0)
	_sparks(base,elapsed/0.6,80)
	draw_set_transform(base,0,Vector2.ONE*maxf(t,0.01))
	_stroke(Vector2.ZERO,Vector2(0,-111),GOLD,5)
	_disk(Vector2(0,-112),7,INK)
	_disk(Vector2(0,-112),4,GOLD)
	var edge := PackedVector2Array()
	for i in 33:
		var x := i*2.0
		edge.append(Vector2(x,-104+sin(x*0.105-elapsed*7)*x*0.09))
	var cloth := edge.duplicate()
	cloth.append(edge[24]+Vector2.DOWN*19)
	for i in range(32,-1,-1):
		cloth.append(edge[i]+Vector2.DOWN*38)
	_shape(cloth,Color("e63d46"),4)
	for j in [4,34]:
		var stripe := PackedVector2Array()
		for i in 28:
			stripe.append(edge[i]+Vector2.DOWN*j)
		draw_polyline(stripe,GOLD,2,true)
	var center := edge[12]+Vector2.DOWN*19
	var star := PackedVector2Array()
	for i in 10:
		star.append(center+Vector2.UP.rotated(i*PI/5)*(13 if i%2==0 else 6))
	_shape(star,GOLD,2)

func _drum() -> void:
	var t := minf(1,elapsed/(0.44 if turn<0 else 0.24))
	var spin := (TAU if turn<0 else PI/3)*pow(1-t,3) if not fired else 0.0
	var side := -1 if turn%2==0 else 1
	var center := Vector2(side*8*sin(t*PI),0) if fired else Vector2.ZERO
	_disk(center,62,INK)
	_disk(center,58,GOLD)
	_disk(center,54,INK)
	_disk(center,50,Color("687ea1"))
	draw_arc(center,47,PI,TAU*0.91,60,Color("c5eeff"),3,true)
	for i in 6:
		var p := center+Vector2.UP.rotated((i-turn)*PI/3-spin)*33
		_disk(p,15,INK)
		_disk(p,12,Color("343348"))
		if i==turn:
			_disk(p,12,Color("ff513a") if fired else GOLD)
			_disk(p,7,Color("c36a29"))
			_disk(p,4,Color("fff9cc"))
	_disk(center,12,INK)
	_disk(center,9,Color("d4ecfa"))
	_stroke(center-Vector2.RIGHT.rotated(spin)*6,center+Vector2.RIGHT.rotated(spin)*6,INK,1)
	if turn>=0:
		var v := Vector2.RIGHT*side
		var p := center+v*(66+4*t)
		_shape([p+v*14,p-v*9+Vector2.UP*15,p-v*9+Vector2.DOWN*15],Color("ff5448") if fired else GOLD)
		_sparks(p,elapsed/0.3 if fired else 0,65)
