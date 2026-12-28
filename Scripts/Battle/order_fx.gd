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

# Tambor de la Ruleta rusa: un solo giro que arranca, frena y deja la bala justo delante de quien pierde.
# Sus piezas se dibujan una vez y luego solo giran o cambian de color: redibujarlo entero ahogaba a un móvil.
const SPIN_TIME := 1.8
const SPEED_UP := 0.14 # parte del giro que tarda en coger velocidad
const RING := 34.0
const ARROW: PackedVector2Array = [Vector2(83,0),Vector2(64,-13),Vector2(64,13)]
var bullet := 0.0 # ángulo de la bala
var _from := 0.0
var _turns := 0.0
var fired := false
var _body: Node2D
var _wheel: Node2D
var _arrows: Array[Node2D] = []

## `side`: -1 si pierde el de la izquierda, 1 si pierde el de la derecha.
func spin(side: int) -> void:
	_from = randi_range(0,5)*PI/3
	_turns = TAU*1.5+fposmod((PI if side<0 else 0.0)-_from-TAU*1.5,TAU)
	bullet = _from
	elapsed = 0
	_body = _piece(self,func(_n): pass)
	_wheel = _piece(_body,_draw_wheel)
	_piece(_body,_draw_ring)
	for dir: float in [-1.0,1.0]:
		var arrow := _piece(self,func(n): n.draw_colored_polygon(ARROW,Color.WHITE))
		_piece(self,func(n): n.draw_polyline(ARROW+PackedVector2Array([ARROW[0]]),INK,3,true)).scale.x = dir
		arrow.scale.x = dir
		_arrows.append(arrow)
	_turn_drum()

func _piece(home: Node,paint: Callable) -> Node2D:
	var n := Node2D.new()
	n.draw.connect(paint.bind(n))
	home.add_child(n)
	return n

func fire() -> void:
	bullet = _from+_turns
	fired = true
	elapsed = 0
	_wheel.queue_redraw()

func spinning() -> bool:
	return elapsed<SPIN_TIME

func _process(dt: float) -> void:
	if order=="ruleta_rusa":
		if _wheel==null: # aún no se ha girado
			return
		# Un parón del móvil no puede comerse medio giro.
		elapsed += minf(dt/maxf(Engine.time_scale,0.001),0.05)
		if not fired:
			var t := minf(elapsed/SPIN_TIME,1)
			bullet = _from+_turns*(t*t/SPEED_UP if t<SPEED_UP else 1-(1-t)*(1-t)/(1-SPEED_UP))
		elif elapsed<0.5:
			queue_redraw() # chispas
		_turn_drum()
		return
	elapsed += dt
	queue_redraw()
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
		if fired:
			_sparks(Vector2(signf(cos(bullet))*78,0),elapsed/0.4,58)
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

func _turn_drum() -> void:
	_wheel.rotation = bullet
	# Al disparar, el tambor retrocede hacia el lado contrario y vuelve a su sitio.
	_body.position.x = -signf(cos(bullet))*9*sin(PI*minf(elapsed/0.22,1)) if fired else 0.0
	# Las flechas están fijas; se enciende la del lado por el que pasa la bala.
	for i in 2:
		var near := smoothstep(0.35,1.0,cos(bullet)*(i*2-1))
		_arrows[i].modulate = Color("6c6680").lerp(Color("ff5448") if fired else GOLD,near)

func _draw_ring(n: Node2D) -> void:
	for ring in [[52.0,INK],[56.0,GOLD],[60.0,INK]]:
		n.draw_arc(Vector2.ZERO,ring[0],0,TAU,72,ring[1],4.5,true)
	n.draw_arc(Vector2.ZERO,56,PI*1.1,PI*1.45,24,Color("fff2b0"),2,true)

func _draw_wheel(n: Node2D) -> void:
	n.draw_circle(Vector2.ZERO,51,Color("687ea1"),true,-1,true)
	for i in 6:
		n.draw_circle(Vector2.RIGHT.rotated((i+0.5)*PI/3)*51,9,INK,true,-1,true)
	for i in 6:
		var p := Vector2.RIGHT.rotated(i*PI/3)*RING
		n.draw_circle(p,13.5,INK,true,-1,true)
		n.draw_circle(p,11,Color("343348") if i else (Color("ff513a") if fired else GOLD),true,-1,true)
		if i==0:
			n.draw_circle(p,7,Color("c36a29"),true,-1,true)
			n.draw_circle(p,4,Color("fff9cc"),true,-1,true)
	n.draw_circle(Vector2.ZERO,12,INK,true,-1,true)
	n.draw_circle(Vector2.ZERO,9,Color("d4ecfa"),true,-1,true)
	n.draw_line(Vector2(-6,0),Vector2(6,0),INK,3,true)
