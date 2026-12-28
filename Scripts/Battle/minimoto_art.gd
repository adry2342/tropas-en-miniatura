extends Node2D
const GroundShadow = preload("res://Scripts/Troops/ground_shadow.gd")
## Coordenadas del dibujo en torno al contacto de las ruedas con el suelo.
var paint := Node2D.new()
var rider := TroopRig.new()
var bike := Vector2.ZERO
var hop := 0.0
var now := 0.0
var life := 0.0
var wheelie := 0.0 # 1 = rueda delantera arriba
var skid: PackedVector2Array = []
const ink := Color("281e30")

func setup(unit: Node) -> void:
	add_child(paint)
	paint.draw.connect(draw_stage)
	add_child(rider)
	rider.configure(83,false,false,unit._appearance_id(),"mecanico",unit.card.is_female)
	rider.set_equipment(unit.card)
	if "profile_run" in rider._leg_front:
		rider._leg_front.set("profile_run", true)
		rider._leg_back.set("profile_run", true)
	rider.set_weapon(unit.get_active_weapon())
	build()

## `t` cuenta la carga: 0,9 lanzada · 1,57 frenada · 1,95 parada y salto hasta 2,31.
func pose(t:float, dt:float, distance:float) -> void:
	now=t
	life+=dt
	roll+=distance/16.0
	paint.queue_redraw()
	speed=clampf((1.95-t)/0.38,0,1)
	var brake=smoothstep(1.57,1.81,t)*(1-smoothstep(2.0,2.2,t))
	var air=smoothstep(1.66,1.95,t)*(1-smoothstep(1.97,2.2,t)) # clava la rueda delantera
	tilt=0.36*air-0.36*wheelie
	pitch=tilt+0.034*brake+0.014*sin(roll*1.3)*speed
	squash=1.5*brake+0.9*speed*sin(roll*1.3)
	if t>1.60 and t<1.95:
		skid.append(to_global(axle(27)+Vector2(0,16)))
	hop=clampf((t-1.95)/0.36,0,1)
	var tuck=sin(hop*PI)
	rider._leg_back.visible=hop>0.1
	rider.position=mount(Vector2(-9,-54)).lerp(Vector2(0,-40),hop)+Vector2(0,-58*tuck)
	rider.rotation=(0.32*speed+pitch)*(1-minf(1,hop*4))+TAU*smoothstep(0.05,0.92,hop)
	rider.animate(dt,false,0,false)
	rider._wpivot.hide()
	rider._props.hide()
	grasp(smoothstep(0.0,0.3,hop),TroopRig.SH_FRONT+Vector2(88,174)-Vector2(0,90*tuck),Vector2(-90,230)-Vector2(0,90*tuck))
	var near=rider._leg_front
	if hop<=0.0:
		near.knee=Vector2(137,53)
		near.ankle=Vector2(87,193)
		near._rebuild(-rider.rotation)
	else:
		near.fold(0.95,0.1,tuck)
		rider._leg_back.fold(0.8,0.2,tuck)

## Se queda quieta y sin humo: solo la moto, lista para plegarse.
func calm() -> void:
	speed=0.0
	wheelie=0.0
	skid.clear()
	paint.queue_redraw()

func grasp(loose:float,hand_a:Vector2,hand_b:Vector2):
	var upper=rider._upper
	for far in [rider._limb_b,rider._hand_b,rider._sleeve_b]:
		upper.move_child(far,0)
	for j in 2:
		var limb=[rider._limb_f,rider._limb_b][j]
		var sleeve=[rider._sleeve_f,rider._sleeve_b][j]
		var hand=[rider._hand_f,rider._hand_b][j]
		var anchor=[TroopRig.SH_FRONT,Vector2(70,23)][j]
		var handle := Vector2(12,-47) if j==0 else Vector2(21,-54)
		var grip=upper.to_local(to_global(mount(handle)))
		var goal=grip.lerp([hand_a,hand_b][j],loose)
		var dir=goal-anchor
		var bend=clampf(115-dir.length()*0.22,43,94)
		var elbow=anchor.lerp(goal,0.51)+dir.normalized().orthogonal()*bend
		limb.set_pose(anchor,elbow,goal)
		sleeve.position=anchor
		sleeve.rotation=(elbow-anchor).angle()-PI/2
		hand.position=goal
		hand.rotation=lerp_angle(-0.15+pitch,(goal-elbow).angle(),loose)

func shadow(p:Vector2,w:float) -> void:
	GroundShadow.paint(paint,p,Vector2(w,w*0.2),.43)
func draw_stage():
	var n=paint
	if hop>0 and rider.visible: shadow(Vector2(rider.position.x,0),30)
	shadow(bike,46)
	trail(n)
	for x in [-26,27]:
		n.draw_set_transform(axle(x),roll)
		n.draw_texture_rect(rubber,Rect2(-90,-50,180,100),false)
	n.draw_set_transform(mount(Vector2.ZERO),pitch)
	if speed>0.2: exhaust(n)
	n.draw_texture_rect(shell,Rect2(-90,-100,180,100),false)
	if now>1.55 and now<1.95: # luz de freno
		n.draw_circle(Vector2(-39,-36),2.4,Color("fff1a7"),true,-1,true)
	n.draw_set_transform(Vector2.ZERO)

## Llamarada del escape: crece con la velocidad y tiembla.
func exhaust(n:Node2D) -> void:
	var l=(20+30*wheelie+7*sin(life*70))*speed
	for layer in [[1.0,Color("ff7a2e")],[0.62,Color("ffd84f")]]:
		var k:float=layer[0]
		n.draw_colored_polygon(PackedVector2Array([Vector2(-37,-30),Vector2(-37-l*k*0.5,-29-6*k),Vector2(-37-l*k,-25+2*sin(life*55)),Vector2(-37-l*k*0.5,-21+3*k),Vector2(-36,-23)]),layer[1])

## Líneas de velocidad y la goma que deja la rueda al clavar el freno.
func trail(n:Node2D) -> void:
	for j in 7:
		var age=fposmod(life*4.2+j*0.37,1.0)
		var from=Vector2(-46-70*age,-6-j*9)
		n.draw_line(from,from-Vector2(16+34*speed,0),Color(1,0.98,0.85,speed*(1-age)*0.8),2.0,true)
	for i in range(1,skid.size()):
		n.draw_line(to_local(skid[i-1]),to_local(skid[i]),Color(0.2,0.1,0.15,0.4),3.5,true)

var shell:Texture2D
var rubber:Texture2D

func artwork(view,body):
	var img=Image.new()
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="180" height="100" viewBox="'+view+'"><g stroke="#281e30" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round">'+body+'</g></svg>'
	img.load_svg_from_string(svg,6.0)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
var roll:=0.0
var pitch:=0.0
var squash:=0.0
var speed:=0.0
var tilt:=0.0
func axle(x:float):
	var pivot=27.0 if tilt>=0 else -26.0
	return bike+Vector2(pivot,-16)+Vector2(x-pivot,0).rotated(tilt)
func mount(p:Vector2):
	return axle(0)+Vector2(0,squash)+(p+Vector2(0,16)).rotated(pitch)
func build():
	rubber=artwork("-90 -50 180 100","""
	<circle r="14.8" fill="#302b41" stroke-width="2"/>
	<path d="M-12 1A12 12 0 0 1 11-5" fill="none" stroke="#625976" stroke-width="3"/>
	<circle r="13.8" stroke-dasharray="3.2 5.47" stroke-width="2.8" fill="none"/>
	<circle r="9" fill="#ffb632" stroke-width="1.8"/>
	<path d="M-6 0Q-6-6 0-6" fill="none" stroke="#fff499" stroke-width="2"/>
	<path d="M0-6V6M-6 0H6" stroke="#ce651c" stroke-width="2.5"/>
	<circle r="3.3" fill="#ffe895" stroke-width="1.6"/>
	""")
	shell=artwork("-90 -100 180 100","""
	<path d="M-26-16L1-13L20-34" stroke-width="7" fill="none"/>
	<path d="M-26-16L1-13L20-34" stroke="#92a8ae" stroke-width="3" fill="none"/>
	<path d="M-43-28Q-33-42-13-34L-7-28Q-24-34-39-24Z" fill="#aac939" stroke-width="2.2"/>
	<path d="M-21-30L-11-12Q4-6 13-21L21-34L-6-32Z" fill="#547d33"/>
	<rect x="-15" y="-25" width="23" height="15" rx="6" fill="#526277" stroke-width="2.2"/>
	<circle cx="-8" cy="-17" r="5" fill="#c1d9d4" stroke-width="1.8"/>
	<path d="M-10-17H-6" stroke-width="1.6"/>
	<path d="M-28-39Q-18-36-2-38Q4-36-3-31L-24-32Q-30-33-28-39Z" fill="#b3502c" stroke-width="2.2"/>
	<path d="M-25-37L-9-35" stroke="#ffad56" stroke-width="1.5"/>
	<path d="M-23-33L-17-19" stroke-width="5"/><path d="M-24-30L-19-32M-23-27L-18-29M-22-24L-17-26" stroke="#ffb535" stroke-width="1.8"/>
	<path d="M-35-27L-18-21" stroke-width="8"/>
	<path d="M-35-27L-18-21" stroke="#a9bfc2" stroke-width="4"/>
	<ellipse cx="-36" cy="-27" rx="3" ry="4" fill="#685775" stroke-width="1.8"/>
	<rect x="-39" y="-42" width="16" height="12" rx="4" fill="#f88528" stroke-width="2.2"/>
	<circle cx="-39" cy="-36" r="3" fill="#fa4642" stroke-width="1.5"/><path d="M-36-38H-26" stroke="#ffe075" stroke-width="2"/>
	<rect x="-35" y="-46" width="8" height="5" rx="2" fill="#ffb436" stroke-width="1.8"/>
	<path d="M-4-31Q-3-44 12-42Q24-41 19-30Q17-23 4-23Q-6-23-4-31Z" fill="#a4c939" stroke-width="2.4"/>
	<path d="M-2-28Q11-26 19-36Q17-25 7-25Q0-24-2-28" fill="#68902f" stroke="none"/>
	<path d="M1-36Q3-40 9-39" stroke="#efff99" fill="none" stroke-width="2"/>
	<path d="M10-38L11.8-34L16-34L12.5-31L14-27L10-29.5L6-27L7.5-31L4-34L8.2-34Z" fill="#fffbd0" stroke="none"/>
	<path d="M22-41L27-16" stroke-width="6"/><path d="M22-41L27-16" stroke="#bce3e1" stroke-width="2.5"/>
	<path d="M13-29Q27-44 43-30Q46-25 40-26Q27-33 16-25Z" fill="#abd931" stroke-width="2"/>
	<path d="M21-32Q28-36 37-31" fill="none" stroke="#f4ff99" stroke-width="1.5"/>
	<path d="M23-40L19-47L10-47M21-43L26-54L19-54" fill="none" stroke-width="4"/>
	<path d="M17-47H10M25-54H19" stroke="#744237" stroke-width="2.4"/>
	<rect x="17" y="-51" width="19" height="16" rx="7" fill="#ff8b21" stroke-width="2.2"/>
	<ellipse cx="33" cy="-43" rx="7.5" ry="8.5" fill="#ffcf39" stroke-width="2.2"/>
	<ellipse cx="34" cy="-43" rx="5.3" ry="6.1" fill="#fff4af" stroke="none"/>
	<path d="M-35-26L-21-21" stroke="#e5f9ff" stroke-width="1.4"/>
	<path d="M20-38L24-39M21-35L25-36" stroke="#49505e" stroke-width="1.4"/>
	<circle cx="32.5" cy="-46" r="2.5" fill="#fff" stroke="none"/>
	""")
