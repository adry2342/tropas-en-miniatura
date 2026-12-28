extends Node2D
## Señales en el mundo. La bandera dura tanto como la protección.
var order: String
var travel: Vector2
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
	var duration := 0.7
	match order:
		"ultimo_en_pie": duration = 4
		"tiempo_bala": duration = 3
		"cambio_sitio": duration = 1.05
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
	elif order=="cambio_sitio":
		_swap()
	else:
		_clock()

func _clock() -> void:
	var t := minf(1,elapsed/0.42)
	var r := 18+107*(1-pow(1-t,3))
	var fade := 1.0-smoothstep(0.65,1.3,elapsed)*0.63
	_disk(Vector2.ZERO,r,Color(0.1,0.64,1,0.13*fade))
	for i in 4:
		var start := i*PI/2+0.05+0.55*(1-t)
		draw_arc(Vector2.ZERO,r,start,start+1.47,56,Color(INK,fade),8,true)
		draw_arc(Vector2.ZERO,r,start,start+1.47,56,Color(BLUE,fade),4,true)
	for i in 60:
		var v := Vector2.UP.rotated(i*TAU/60)
		if i%5==0:
			_stroke(v*(r-17),v*(r-5),GOLD,4)
		else:
			draw_line(v*(r-10),v*(r-6),Color(Color.WHITE,fade),2,true)
	var angle := TAU*(1-pow(1-minf(elapsed/0.75,1),3))+floorf(elapsed*4)*PI/24
	var hand := Vector2.UP.rotated(angle)
	draw_arc(Vector2.ZERO,r*0.76,angle-PI/2-0.55,angle-PI/2,36,Color("98faff99"),6,true)
	_stroke(Vector2.ZERO,Vector2.LEFT.rotated(angle*0.08)*r*0.46,BLUE,5)
	_stroke(-hand*10,hand*r*0.78,GOLD,4)
	_disk(Vector2.ZERO,9,INK)
	_disk(Vector2.ZERO,6,GOLD)
	_sparks(Vector2.ZERO,elapsed/0.68,151)

func _swap() -> void:
	var t := smoothstep(0.03,0.81,elapsed)
	for i in 2:
		var start := (Vector2.ZERO if i==0 else travel)+Vector2.UP*25
		var d := travel if i==0 else -travel
		var normal := d.normalized().orthogonal()*clampf(d.length()*0.32,38,86)
		var c := BLUE if i==0 else GOLD
		var trail := PackedVector2Array()
		for j in 41:
			var u := lerpf(maxf(0,t-0.62),t,j/40.0)
			trail.append(start+d*u+normal*sin(u*PI))
		if t>0 and t<1:
			draw_polyline(trail,INK,11,true)
			draw_polyline(trail,c,7,true)
			draw_polyline(trail,Color.WHITE,2,true)
			var v := (d+normal*PI*cos(t*PI)).normalized()
			var n := v.orthogonal()
			var p := trail[-1]
			_shape([p+v*15,p-v*10+n*12,p-v*5,p-v*10-n*12],c)
		var radius := 22+sin(elapsed*PI)*13
		draw_set_transform(start+Vector2.DOWN*25,0,Vector2(1,0.44))
		draw_arc(Vector2.ZERO,radius,0,TAU,80,INK,9,true)
		draw_arc(Vector2.ZERO,radius,0,TAU,80,c,5,true)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		_sparks(start,(elapsed-0.65)/0.42,54)

func _banner() -> void:
	var t := smoothstep(0,0.32,elapsed)
	var base := Vector2(-24,0)
	_sparks(base,elapsed/0.6,80)
	draw_set_transform(base,0,Vector2(1,0.38))
	draw_arc(Vector2.ZERO,12+153*t,0,TAU,112,Color(1,0.82,0.23,0.85*(1-smoothstep(0.32,0.85,elapsed))),7,true)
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
