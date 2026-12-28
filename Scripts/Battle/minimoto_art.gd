extends Node2D
## Coordenadas del dibujo en torno al contacto de las ruedas con el suelo.
var paint := Node2D.new()
var rider := TroopRig.new()
var bike := Vector2.ZERO
var hop := 0.0
var f := 0.0
var frame_dt := 0.0
var runway := 233.0
var trail: Array[Vector2] = []
const ink := Color("281e30")

func setup(unit: Node) -> void:
	add_child(paint)
	paint.draw.connect(draw_stage)
	add_child(rider)
	rider.configure(83,false,false,unit._appearance_id(),"mecanico",unit.card.is_female)
	if "profile_run" in rider._leg_front:
		rider._leg_front.set("profile_run", true)
		rider._leg_back.set("profile_run", true)
	rider.set_weapon(unit.get_active_weapon())
	build()
	runway = maxf(120.0, to_local(get_viewport().get_canvas_transform().affine_inverse()*Vector2.ZERO).x * -1 + 48)

func pose(t:float, dt:float, distance:float) -> void:
	frame_dt=dt
	f=t*30
	roll+=distance/16.0
	if t>=0:
		trail.append(Vector2(t,roll*16.0))
	paint.queue_redraw()
	speed=clampf((t-0.50)/0.31,0,1)*clampf((1.95-t)/0.38,0,1)
	hop=smoothstep(2.7,4.25,t)

	var launch=smoothstep(0.48,0.68,t)*(1-smoothstep(0.68,0.98,t))
	var brake=smoothstep(1.57,1.81,t)*(1-smoothstep(2.03,2.38,t))
	var air=smoothstep(1.72,2.00,t)*(1-smoothstep(2.00,2.32,t))
	var settle=maxf(0,t-2.32)
	var impact=exp(-10*settle)*sin(29*settle)
	tilt=0.295*air-0.064*launch
	pitch=tilt-0.033*launch+0.034*brake-0.056*impact+0.012*sin(roll*1.3)*speed
	squash=1.5*brake+0.82*speed*sin(roll*1.3)+0.25*sin(t*16)*(1-hop)+2.6*impact
	var plant=smoothstep(2.7,3.18,t)
	var swing=smoothstep(3.19,4.03,t)
	var lift=sin(swing*PI)
	var release=smoothstep(2.75,3.35,t)
	if t<0:
		squash=0
	else:
		squash+=5.2*exp(-7*t)*sin(t*22)
		pitch+=0.08*exp(-7*t)*sin(t*22)
	rider._leg_back.visible=swing>0.25
	rider.position=mount(Vector2(-9,-54)).lerp(bike+Vector2(-7,-41),plant)+Vector2(7*swing,1*swing-3*lift)
	rider.rotation=(0.10+0.22*speed+pitch-0.18*brake+0.055*impact+0.17*lift)*(1-swing)
	if t<0:
		approach(t)
	else:
		rider.animate(dt,false,0,false)
		rider._wpivot.hide()
		rider._props.hide()
		grasp(release,TroopRig.SH_FRONT+Vector2(88,174),Vector2(-90,230))
		var near=rider._leg_front
		near.knee=Vector2(137,53).lerp(Vector2(42,136),plant)
		near.ankle=Vector2(87,193).lerp(Vector2(20,265),plant)
		near._rebuild(-rider.rotation)
		var farleg=rider._leg_back
		farleg.knee=Vector2(-142*lift,130-149*lift)
		farleg.ankle=Vector2(-247*lift,260-290*lift)
		farleg._rebuild(lift*0.85)

func approach(t:float):
	var u=clampf((t+0.7)/0.7,0,1)
	var arc=4*u*(1-u)
	var wind=exp(-pow((t+0.80)/0.059,2))
	var settle=smoothstep(0.68,1,u)
	var step=(t+2)*TAU*1.95
	var seat=mount(Vector2(-9,-54))
	var takeoff=maxf(-100,-runway*0.52)
	var run_x=lerpf(-runway,takeoff,(t+2)/1.3)
	rider.position=Vector2(run_x,-40+wind*5) if t< -0.7 else Vector2(lerpf(takeoff,seat.x,u*(1.15-0.15*u)),lerpf(-40,seat.y,u)-58*arc)
	rider.rotation=lerpf(0.17+wind*0.19+arc*0.25,0.10,settle)
	rider._leg_back.visible=u<0.81
	rider.animate(frame_dt,t< -0.7,118,false,0,false,fposmod(step/TAU,1.0))
	rider._wpivot.hide()
	rider._props.hide()
	var pump=cos(step)*142
	var reach=smoothstep(0.0,0.52,u)
	var front=TroopRig.SH_FRONT+Vector2(-pump,151).lerp(Vector2(189,76),reach)
	var back=TroopRig.SH_BACK+Vector2(pump,151).lerp(Vector2(205,55),reach)
	rider._hf.pos=front
	rider._hb.pos=back
	rider._elbow=1.0
	rider._solve_arms()
	if u>0:
		var leg=rider._leg_front
		var far=rider._leg_back
		var fold=smoothstep(0,0.4,u)
		leg.knee=leg.knee.lerp(Vector2(148,-14),fold).lerp(Vector2(137,53),settle)
		leg.ankle=leg.ankle.lerp(Vector2(34,104),fold).lerp(Vector2(87,193),settle)
		leg._rebuild(-rider.rotation)
		far.knee=far.knee.lerp(Vector2(-44,108),fold)
		far.ankle=far.ankle.lerp(Vector2(-196,54),fold)
		far._rebuild(0.68*arc)
		grasp(1-smoothstep(0.74,1,u),front,back)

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

func disc(n,p,r,c,w=2):
	if w: n.draw_circle(p,r+w,ink,true,-1,true)
	n.draw_circle(p,r,c,true,-1,true)
func shadow(p,w):
	paint.draw_set_transform(p,0,Vector2(1,0.22))
	disc(paint,Vector2.ZERO,w,Color("3b23385c"),0)
	paint.draw_set_transform(Vector2.ZERO)
func draw_stage():
	var n=paint

	if hop>0: shadow(bike+Vector2(rider.position.x-bike.x,14*hop),30)
	if f<0:
		var u=clampf((f+21.0)/21,0,1)
		shadow(Vector2(rider.position.x,0),26-36*u*(1-u))
		for j in 9:
			var age=(f+53-j*4)/10.0
			if age>0 and age<1:
				disc(n,Vector2(lerpf(-runway,-100,(7+j*4)/39.0)-age*9,-1-age*9),2+age*4,Color(1,0.8,0.52,0.68*(1-age)),0)
	var t=f/30.0
	dust(n,t)
	shadow(bike,44)
	for x in [-26,27]:
		var wheel=axle(x)
		shadow(Vector2(wheel.x,bike.y),maxf(3,13-(bike.y-16-wheel.y)*0.63))
		if speed>0.38:
			n.draw_arc(wheel,16.7,PI*0.68,PI*1.49,30,Color(1,0.84,0.38,speed*0.8),1.6,true)

		n.draw_set_transform(wheel,roll)
		n.draw_texture_rect(rubber,Rect2(-90,-50,180,100),false)
	n.draw_set_transform(mount(Vector2.ZERO),pitch)
	n.draw_texture_rect(shell,Rect2(-90,-100,180,100),false)
	if t>1.55 and t<2.66:
		disc(n,Vector2(-39,-36),5,Color("ff3a3255"),0)
		disc(n,Vector2(-39,-36),2.1,Color("fff1a7"),0)
	for j in 7:
		disc(n,Vector2(33,-43),7+j,Color(1,0.91,0.36,0.035),0)
	var shine=fposmod(t-0.28,1.66)
	if shine<0.4:
		var p=Vector2(37,-48)
		var v=sin(shine*PI/0.4)
		n.draw_line(p-Vector2.UP*8*v,p+Vector2.UP*8*v,Color.WHITE,1.6,true)
		n.draw_line(p-Vector2.RIGHT*5*v,p+Vector2.RIGHT*5*v,Color.WHITE,1.6,true)
	n.draw_set_transform(Vector2.ZERO)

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
func path_at(t:float) -> Vector2:
	for i in range(trail.size()-1,-1,-1):
		if trail[i].x<=t:
			return Vector2(trail[i].y-roll*16,0)
	return Vector2(-roll*16,0)

func axle(x:float):
	var pivot=27.0 if tilt>=0 else -26.0
	return bike+Vector2(pivot,-16)+Vector2(x-pivot,0).rotated(tilt)
func mount(p:Vector2):
	return axle(0)+Vector2(0,squash)+(p+Vector2(0,16)).rotated(pitch)
func dust(n,t):
	if t<0.5: return
	if t>1.61:
		for j in 12:
			var a=1.61+j*0.025
			if a>=t: break
			var start=path_at(a)+Vector2.RIGHT*27
			var end=path_at(minf(t,a+0.025))+Vector2.RIGHT*27
			n.draw_line(start,end,Color(0.23,0.1,0.15,0.30),3.7,true)
	for j in 44:
		var birth=0.51+j*0.031
		var age=(t-birth)/0.52
		if age<0 or age>=1: continue
		var pos=path_at(birth)+Vector2(-28-age*(25+11*sin(j*3.1)), -3-age*(12+5*(j%5)))
		var r=(3+j%4)+age*13
		disc(n,pos,r,Color(0.88,0.51,0.29,(1-age)*0.46),0)
		disc(n,pos-Vector2(1,3),r*0.9,Color(1,0.87,0.61,(1-age)*0.77),0)
	for j in 10:
		var age=fposmod(t*3.1+j*0.37,1.0)
		var a=path_at(t-age*0.27)+Vector2(-43,-14-j*6)
		var b=path_at(t-age*0.27-0.14)+Vector2(-43,-14-j*6)
		n.draw_line(a,b,Color(1,0.97,0.74,speed*(1-age)*0.82),1.6,true)
	for at in [0.53,1.86,2.32]:
		var age=(t-at)/0.4
		if age<0 or age>1: continue
		var dir=1 if at==1.86 else -1
		for j in 8:
			var p=path_at(at)+Vector2(dir*(24+age*(25+5*j)),age*(age-1)*(42+j*8))
			disc(n,p,(1-age)*(4+j%3),Color("ffdc91"),0)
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
