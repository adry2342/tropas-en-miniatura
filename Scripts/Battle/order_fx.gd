extends Node2D
## Señales en el mundo. La bandera dura tanto como la protección.
var order: String
var travel: Vector2
var elapsed := 0.0
const INK := Color("231d32")
const GOLD := Color("ffd653")
const BLUE := Color("61e6ed")

func _process(dt: float) -> void:
	elapsed += dt
	var duration := 4.0 if order == "ultimo_en_pie" else 0.7
	modulate.a = clampf((duration-elapsed)*5,0,1)
	queue_redraw()
	if elapsed >= duration:
		queue_free()

func _draw() -> void:
	var k := minf(elapsed / 0.6,1)
	if order == "ultimo_en_pie":
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*minf(1,k*5))
		draw_line(Vector2.ZERO,Vector2(0,-88),INK,7,true)
		draw_line(Vector2.ZERO,Vector2(0,-88),GOLD,3,true)
		var dy := sin(elapsed*8)*4
		var cloth := PackedVector2Array([Vector2(0,-86),Vector2(49,-86+dy),Vector2(37,-72+dy),Vector2(49,-59+dy),Vector2(0,-59)])
		draw_colored_polygon(cloth,Color("f44942"))
		cloth.append(cloth[0])
		draw_polyline(cloth,INK,3,true)
		draw_line(Vector2(19,-81),Vector2(19,-64),GOLD,5)
		draw_line(Vector2(11,-72),Vector2(27,-72),GOLD,5)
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
	elif order == "cambio_sitio":
		for side in [-1,1]:
			var points := PackedVector2Array()
			for i in 17:
				var p := clampf(k*1.35 - i*0.022,0,1)
				points.append(travel*(p if side==1 else 1-p)+Vector2(0,-30+side*sin(p*PI)*35))
			draw_polyline(points,INK,9,true)
			draw_polyline(points,BLUE if side==1 else GOLD,5,true)
			draw_circle(points[0],6,Color.WHITE)
	else:
		var r := 22 + 105*k
		draw_arc(Vector2.ZERO,r,0,TAU,64,INK,7,true)
		draw_arc(Vector2.ZERO,r,0,TAU,64,BLUE,4,true)
		for i in 12:
			var v := Vector2.RIGHT.rotated(i*TAU/12)
			draw_line(v*(r-10),v*r,GOLD,4,true)
		draw_line(Vector2.ZERO,Vector2.UP.rotated(k*TAU)*r*0.8,GOLD,5,true)
		draw_line(Vector2.ZERO,Vector2.LEFT*r*0.45,Color.WHITE,4,true)
