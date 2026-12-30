extends Node2D
## Entrada animada al confirmar el combate. Es solo un dibujo: la tropa ya está en su casilla.
const GroundShadow = preload("res://Scripts/Troops/ground_shadow.gd")
const PACE := 3.15
const DURATION := 3.15 / PACE
const ROLES := ["","soldado","medico","comunicaciones","mecanico","infiltrado","saboteador","vigia"]
const DESTINATION := Vector2(576,386)

func setup(unit: Node) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var enemy: bool = unit.team == unit.Team.ENEMY
	var k: float = unit._figure_height() / 186.0
	var mirror := Vector2(-k if enemy else k, k)
	transform = Transform2D(0.0, mirror, 0.0, -DESTINATION * mirror)
	# El mismo avance por fila mantiene la separación entre soldados del mismo carril.
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var distance := DeploymentGrid.FIELD.x * 0.5 - DeploymentGrid.CENTER_GAP * 0.25 - view.position.x
	start_x = DESTINATION.x - distance / k
	var role: String = unit.card.specialty.id if unit.card.specialty else ""
	mode = maxi(0, ROLES.find(role))
	add_child(ground)
	a = TroopRig.new()
	ground.add_child(a)
	add_child(front)
	ground.draw.connect(base_draw)
	front.draw.connect(details)
	a.configure(186,enemy,unit.card.is_boss,unit._appearance_id(),role,unit.card.is_female)
	# El reflejo ya se aplica a la escena completa, incluidos arma, mochila y paracaídas.
	a.scale = Vector2.ONE * absf(a.scale.y)
	a.set_equipment(unit.card)
	a.fade_shadows(0.0)
	a._leg_front.profile_run = true
	a._leg_back.profile_run = true
	a.set_weapon(unit.get_active_weapon())
	animate(0.0)

func _process(delta: float) -> void:
	delta *= PACE
	t += delta
	if t >= 3.15:
		get_parent().cancel_deployment()
		return
	animate(delta)
	ground.queue_redraw()
	front.queue_redraw()

var a:TroopRig
var ground=Node2D.new()
var front=Node2D.new()
var t=0.0
var start_x=-110.0
var mode=0
var throw_angle=0.0
var throw_from=Vector2.ZERO
var pack=Vector2.ZERO
var pack_start=Vector2.ZERO
var receiving=0.0
const ink=Color("231e32")
const sun=Color("ffcc45")
const pale=Color("fff1cb")
func phase_at(b,c):
	return smoothstep(b,c,t)
func bell(at,width):
	return exp(-pow((t-at)/width,2))
func runx(t0):
	var u=clampf((t0-0.05)/1.77,0,1)
	return start_x+(DESTINATION.x-start_x)*(u*1.23-0.23*u*u+0.026*sin(PI*u))
func arms(f,b,k):
	a._hf.pos=a._hf.pos.lerp(TroopRig.SH_FRONT+f,k)
	a._hb.pos=a._hb.pos.lerp(TroopRig.SH_BACK+b,k)
	a._elbow=1.0
	a._solve_arms()
func animate(delta: float):
	var x=runx(t)
	var stop=phase_at(1.59,1.88)
	var rush=1-stop
	# Limita la cadencia aun en pantallas panorámicas y conserva el ritmo al frenar.
	var progress: float = (x - start_x) / (DESTINATION.x - start_x)
	var cycle := fposmod(progress * 2.8 * TAU, TAU)
	var stride=sin(cycle)
	var action=phase_at(1.54,1.98)*(1-phase_at(2.57,2.96))
	var free=1-phase_at(2.55,2.91)
	a.visible=true
	a.position=Vector2(x,386+5*bell(1.86,0.12))
	a.rotation=0.145*rush-0.08*bell(1.80,0.12)
	a.animate(delta,rush>0.1 and mode!=7,310*rush,false,0,false,cycle/TAU)
	a._wpivot.visible=true
	a._wpivot.modulate.a=1
	if mode in [2,3,4,6,7]:
		var draw=phase_at(2.56,2.94) if mode!=7 else phase_at(2.73,3.13)
		a._wpivot.position.y+=120*(1-draw)
		a._wpivot.rotation+=0.7*(1-draw)
	if mode==0:
		a.rotation*=0.58
		a.aim_at(to_global(a.position+Vector2(300,-28*action)))
	if mode==1:
		var up=phase_at(0.52,0.76)
		var u=clampf((t-0.76)/1.02,0,1)
		var grab=bell(1.8,0.085)
		a.position.y+=9*bell(0.5,0.1)-5*bell(0.77,0.105)+8*grab
		a.rotation+=0.09*bell(0.54,0.14)-0.25*bell(0.94,0.28)+0.085*grab
		var w=a._wpivot
		if t<0.76:
			w.rotation+=0.22*bell(0.5,0.11)-0.65*up
			w.position.y-=115*up
			throw_from=to_local(w.global_position)
			throw_angle=(global_transform.affine_inverse() * w.global_transform).get_rotation()
		elif t<1.78:
			var end=Vector2(609,387)
			var pos=throw_from.lerp(end,u)+Vector2(105*sin(PI*u),-191*4*u*(1-u))
			var angle=lerpf(throw_angle,TAU,u)
			var axis=Vector2(24,0)
			w.global_position=to_global(pos+axis-axis.rotated(angle)).lerp(w.global_position,phase_at(1.66,1.78))
			w.rotation += angle - (global_transform.affine_inverse() * w.global_transform).get_rotation()
			var reach=phase_at(1.36,1.69)
			arms(Vector2(130,-140).lerp(Vector2(-stride*133,140),phase_at(0.77,1.02)).lerp(Vector2(172,-90),reach),Vector2(180,-30),1-phase_at(1.68,1.79))
		else:
			w.rotation+=0.17*grab
			w.position.y+=44*grab
	if mode==2:
		var wind=phase_at(1.56,1.87)
		a.rotation+=0.23*bell(2.39,0.17)-0.14*bell(1.86,0.1)
		a._wpivot.modulate.a=1-free
		arms(Vector2(149,114+21*stride*rush).lerp(Vector2(150,-135),wind).lerp(Vector2(-115,132),phase_at(1.94,2.4)),Vector2(90,183),free)
		pack=to_local(a._hand_f.global_position)+Vector2(0,23)
		if t<1.83: pack_start=pack
		else:
			var u=clampf((t-1.83)/0.61,0,1)
			pack=pack_start.lerp(a.position+Vector2(-62,-9),u)+Vector2(0,-153*4*u*(1-u))
	if mode==3:
		a.rotation+=0.075*action+0.035*bell(2.22,0.08)
		a._wpivot.modulate.a=1-free
		var speak=phase_at(1.16,1.69)*(1-phase_at(2.37,2.72))
		arms(Vector2(141,120).lerp(Vector2(104,-155),speak),Vector2(128,140),free)
	if mode==4:
		a.rotation+=0.105*bell(1.99,0.13)-0.065*bell(2.4,0.13)
		a._wpivot.modulate.a=1-free
		arms(Vector2(155,96+17*stride*rush).lerp(Vector2(202,-38),action),Vector2(-stride*128,157),free)
		a._outfit.back.modulate.a=phase_at(2.59,2.79)
	if mode==5:
		var u=phase_at(0.46,1.6)
		var tuck=sin(u*PI)
		a.visible=t>0.45
		a.position=Vector2(280+296*u,386-17*tuck+10*bell(1.58,0.1))
		a.rotation=TAU*u+0.15*bell(1.54,0.14)
		a._wpivot.modulate.a=phase_at(1.45,1.84)
		arms(Vector2(110,69),Vector2(138,84),1-phase_at(1.3,1.8))
		for leg in [a._leg_back,a._leg_front]: leg.fold(0.97,0.1,tuck)
	if mode==6:
		var slide=phase_at(0.83,1.12)*(1-phase_at(1.86,2.27))
		a.rotation-=0.46*slide
		a.position.y+=27*slide
		a._leg_front.fold(0.99,-0.05,slide)
		a._leg_back.fold(0.75,0.17,slide)
		a._wpivot.modulate.a=1-free
		arms(Vector2(137,118).lerp(Vector2(68,-103),phase_at(1.91,2.23)),Vector2(180,45),free)
	if mode==7:
		var u=clampf(t/2.63,0,1)
		a.position=Vector2(576+sin(3.5*t)*55*(1-u),lerpf(-110,386,u)+13*bell(2.69,0.069))
		a.rotation=sin(3.5*t)*0.14*(1-u)+0.08*action
		a._wpivot.modulate.a=phase_at(2.73,3.13)
		arms(Vector2(125,-139),Vector2(-108,-140),1-phase_at(2.73,3.13))
		a._leg_front.fold(0.59,0.2,0.85*(1-phase_at(2.36,2.61))+bell(2.69,0.08)*0.63)
		a._leg_back.fold(0.92,0.24,0.84*(1-phase_at(2.36,2.61))+bell(2.69,0.08)*0.63)

func line(n,p,q,col,w):
	n.draw_line(p,q,ink,w+5,true)
	n.draw_line(p,q,col,w,true)
func dot(n,p,r,col):
	n.draw_circle(p,r+2,ink,true,-1,true)
	n.draw_circle(p,r,col,true,-1,true)
func capsule(p,sz,c,r=5):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(r)
	style.set_border_width_all(3)
	style.border_color=ink
	front.draw_style_box(style,Rect2(p-sz/2,sz))
func sparks(p,u):
	if u<=0 or u>=1:return
	for i in 7:
		var v=Vector2.RIGHT.rotated(i*TAU/7)
		front.draw_line(p+v*(13+25*u),p+v*(13+25*u+13*sin(PI*u)),sun if i%2 else pale,3,true)
func base_draw():
	# Solo su sombra, la misma que lleva en el tablero: ni marca de destino ni estela.
	if a.visible: GroundShadow.paint(ground,Vector2(a.position.x,DESTINATION.y+186*.448),Vector2(.41,.083)*186,.43)
func details():
	var p=a.position
	var hand=to_local(a._hand_f.global_position)
	if mode==1:
		sparks(Vector2(618,380),(t-1.77)/0.31)
	if mode==2:
		var k=1-phase_at(2.32,2.46)
		if k>0:
			front.draw_set_transform(pack,-0.28*sin(t*16)*(1-phase_at(1.48,1.8))-TAU*phase_at(1.83,2.44),Vector2.ONE*k)
			capsule(Vector2(0,-17),Vector2(22,16),Color("47705a"),4)
			capsule(Vector2.ZERO,Vector2(46,34),pale,7)
			front.draw_rect(Rect2(-10,-3,20,6),Color("e64046"))
			front.draw_rect(Rect2(-3,-10,6,20),Color("e64046"))
			front.draw_set_transform(Vector2.ZERO)
		sparks(p+Vector2(-53,-12),(t-2.37)/0.29)
	if mode==3 and t<2.72:
		var c=hand+Vector2(6,-2)
		line(front,c,c+Vector2(-5,-28),Color("71837b"),2)
		capsule(c,Vector2(17,29),Color("455b51"))
		front.draw_rect(Rect2(c-Vector2(4,8),Vector2(8,5)),Color("a5f595"))
		if t>1.55 and t<2.48:
			for i in 3:
				var r=14+fposmod((t-1.55)*48+i*12,36)
				front.draw_arc(c+Vector2(6,-12),r,-1.15,0.15,32,Color(1,0.91,0.34,(50-r)/36),4,true)
	if mode==4 and t<2.75:
		var k=1-phase_at(2.45,2.75)
		if k>0:
			front.draw_set_transform(hand.lerp(p+Vector2(-46,-16),1-k),0.52+TAU*phase_at(1.76,2.42)-1.2*(1-k),Vector2.ONE*maxf(0.01,k))
			line(front,Vector2(0,-9),Vector2(0,-45),Color("9fb1ca"),9)
			line(front,Vector2(0,7),Vector2(0,14),Color("a9bace"),9)
			var path=PackedVector2Array([Vector2(-5,-39),Vector2(-14,-49),Vector2(-13,-61),Vector2(-6,-66),Vector2(-6,-53),Vector2(6,-53),Vector2(6,-66),Vector2(14,-60),Vector2(14,-47),Vector2(5,-39)])
			front.draw_colored_polygon(path,Color("b1c2d6"))
			path.append(path[0])
			front.draw_polyline(path,ink,3,true)
			front.draw_set_transform(Vector2.ZERO)
		sparks(hand+Vector2(19,-44),(t-2.38)/0.26)
	if mode==5:
		for i in 28:
			var u=clampf((t-0.18-i%4*0.045)/1.19,0,1)
			var c=Vector2(294,386)+Vector2.RIGHT.rotated(i*2.39)*(20+u*137)+Vector2(28*u,-29*u)
			front.draw_circle(c,51*sin(pow(u,0.65)*PI),Color(0.30+i%3*0.09,0.28+i%3*0.09,0.46+i%3*0.09,0.94*(1-u)),true,-1,true)
	if mode==6 and t>2.13 and t<2.69:
		var u=phase_at(2.13,2.28)*(1-phase_at(2.54,2.69))
		line(front,hand,hand+Vector2(-3,-15*u),a._limb_f.skin,5)
		for j in 2:
			var v=Vector2.RIGHT.rotated(-0.74+j*0.55)
			front.draw_line(hand+v*22,hand+v*(22+12*u),pale,3,true)
	if mode==7 and t<3.02:
		var q=phase_at(2.59,3.02)
		var c=p+Vector2(-350*q,-104-300*q)
		for x in [-117,-59,0,59,117]:
			line(front,c+Vector2(x,0),p+Vector2(sign(x)*36-300*q,-13-310*q),Color("ffe9b0"),1.5)
		for i in 4:
			var path=PackedVector2Array()
			for j in 17:
				var x=-120+i*60+j*3.75
				path.append(c+Vector2(x,-90*sqrt(maxf(0,1-x*x/14400.0))))
			for j in 17: path.append(c+Vector2(-60+i*60-j*3.75,-10*sin(PI*j/16)))
			front.draw_colored_polygon(path,Color("a7bf4b") if i%2 else Color("ffbf39"))
			path.append(path[0])
			front.draw_polyline(path,ink,4,true)
