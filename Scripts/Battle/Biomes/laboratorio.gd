extends Biome
## Cámara de contención. El cristal queda por delante del espécimen.

var _escape := false
var _fluid := "#a6e84a"
var _shade := "#478956"
var _side := 1
var _body: Sprite2D
var _eye: Sprite2D
var _pupil: Sprite2D
var _fan: Sprite2D
var _arm: Sprite2D
var _lamp: Sprite2D
var _alarm: Sprite2D

const PARTS := """
<g id="bolt"><circle r="3" fill="#b0c1bb" stroke="#243038" stroke-width="1.5"/></g>
<g id="hazard" stroke="#20252c" stroke-width="3" stroke-linejoin="round"><path fill="#f3be48" d="M-23 17L0 -22L23 17Z"/><path stroke="none" fill="#222932" d="M-3 -1L-9 -5Q-12 0 -10 5L-3 3ZM3 -1L9 -5Q12 0 10 5L3 3ZM-2 5L-6 10H6L2 5Z"/><circle cy="1" r="1.2"/></g>
<g id="gauge" stroke="#222830" stroke-width="3"><circle r="17" fill="#788784"/><circle r="13" fill="#f9edcb"/><path stroke="#e95740" d="M4 -9L10 -3"/><path d="M-7 -4L2 3M-9 2H-7M0 -10V-7M7 2H10"/></g>
<g id="vat" stroke="#212932" stroke-width="4" stroke-linejoin="round">
<rect x="-46" y="-127" width="92" height="122" rx="22" fill="#697b7d"/>
<rect x="-37" y="-110" width="74" height="90" rx="14" fill="#304749"/>
<path fill="CHEM" d="M-35 -74Q-20 -82 1 -76T35 -74V-30Q35 -22 27 -22H-27Q-35 -22 -35 -30Z"/>
<path fill="#45575a" d="M-49 -116H49V-102H-49ZM-49 -20H49V-3H-49Z"/>
<path stroke="#d7f0e2" opacity=".6" stroke-width="7" d="M-24 -94V-31"/><path d="M20 -89H34M25 -80H34M20 -70H34M25 -60H34M20 -50H34"/>
<use xlink:href="#gauge" y="-111"/><use xlink:href="#bolt" x="-35" y="-12"/><use xlink:href="#bolt" x="35" y="-12"/></g>
<g id="drum" stroke="#252934" stroke-width="3"><path fill="#ce8241" d="M-19 0V-45H19V0Z"/><path fill="#573e3a" d="M-21 -45H21V-41H-21ZM-21 -5H21V0H-21Z"/><use xlink:href="#hazard" transform="translate(0 -22) scale(.64)"/></g>
<g id="spill"><path fill="#80b93e" stroke="#425b43" stroke-width="2" d="M-70 0Q-76 -7 -28 -6Q-10 -12 23 -6Q78 -6 53 1Q79 7 11 6Q-18 12 -38 4Z"/><path fill="none" stroke="#d4ff73" stroke-width="3" d="M-51 -2H-22M-5 3H21M32 -3H43"/></g>
"""

func chalk() -> Color:
	return Color("3f5450")


func back_svg() -> String:
	_escape = rng.randf() < .5 and turn == 1
	_side = 1 if rng.randf() < .5 else -1
	if turn and not _escape:
		_fluid = "#ffae45" if _side == 1 else "#cc91ff"
		_shade = "#ae5034" if _side == 1 else "#654997"
	var s := """<defs>%s<linearGradient id="glass"><stop stop-color="%s"/><stop offset=".48" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>
<path fill="#2c363b" d="M-210 -120H1360V199H-210Z"/>
<g stroke="#19262c" stroke-width="4" stroke-linejoin="round">""" % [PARTS.replace("CHEM",_fluid),_shade,_fluid,_shade]
	for i in range(-5,6):
		var x := 576+166*i
		s += '<path fill="#445559" d="M%d 26h161v158h-161Z"/><path fill="#5b7370" d="M%d 26L%d -120h33L%d 26Zv155h-18V26Z"/>' % [x,x,x+i*93,x+19]
		s += '<path fill="#c3ece2" d="M%d 14h101l-5 10h-92Z"/>' % (x+38)
		s += '<path fill="#ade3d0" opacity=".09" stroke="none" d="M%d 26h93l55 151h-199Z"/>' % (x+42)
	for y in [-66,-20,34,136,157]:
		s += '<path fill="#607374" d="M-210 %dh1570v13H-210Z"/><path stroke="#90a39b" stroke-width="3" d="M-210 %dh1570"/>' % [y,y+4]
	for x in range(-160,1360,166):
		s += '<path fill="#344348" d="M%d 31h17v18h-17ZM%d 132h17v40h-17Z"/>' % [x,x]
	s += '<path fill="none" stroke="#1b272c" stroke-width="5" d="M75 41Q117 91 164 40M81 42Q117 76 153 42M344 41Q398 115 452 41M961 41Q1022 76 1087 41M960 41Q1045 97 1087 41"/>'
	for x in [-106,168,986,1258]:
		s += '<use xlink:href="#vat" x="%d" y="185"/>' % x
	s += """<circle cx="318" cy="99" r="48" fill="#627071"/><circle cx="318" cy="99" r="41" fill="#17232b"/>
<path stroke-width="22" stroke="#21282e" fill="none" d="M213 91H259V161H492M938 90H889V65H661"/>
<path stroke-width="14" stroke="%s" fill="none" d="M213 91H259V161H492M938 90H889V65H661"/>
<path stroke-width="3" stroke="#fbffdb" opacity=".7" fill="none" d="M213 87H263V157H492M938 86H893V61H661"/>
<use xlink:href="#gauge" x="410" y="158"/><use xlink:href="#gauge" x="719" y="65"/>
<use xlink:href="#hazard" x="69" y="91"/><use xlink:href="#hazard" x="1083" y="91"/>
<path fill="#748789" d="M452 33H700V180H452Z"/>
<path fill="%s" d="M465 39H687V166H465Z"/>
<path fill="#b7c8bc" d="M754 48H798V67H754Z"/></g>""" % [_fluid,"#23373b" if _escape else "url(#glass)"]
	return s


func land_svg() -> String:
	var s := """<defs>%s<linearGradient id="floor" x2="0" y2="1"><stop stop-color="#bec5bb"/><stop offset="1" stop-color="#88918c"/></linearGradient>
<g id="wear"><path fill="#626f6e" d="M-25 0L-5 -3H8L-11 0ZM2 3L22 0H28L20 3Z"/></g>
<g id="crack"><path fill="none" stroke="#5d6969" stroke-width="2" d="M-50 0L-20 1L-6 -4L13 1L48 3M13 1L22 -6L32 -7"/></g></defs>
<path fill="url(#floor)" d="M-210 178H1360V770H-210Z"/>""" % PARTS.replace("CHEM",_fluid)
	s += '<path fill="#374b4c" opacity=".22" d="M-210 178H1360V188L890 190L642 193H423L196 188H-210Z"/>'
	var joints := ""
	for i in range(-9,10):
		joints += "M%d 179L%d 770" % [576+i*115,576+i*405]
	for y in [225,283,366,481,645]:
		joints += "M-210 %dh1570" % y
	s += '<path stroke="#edf2dd" stroke-width="2" opacity=".35" transform="translate(0 2)" d="%s"/><path stroke="#545f60" stroke-width="2" opacity=".33" d="%s"/>' % [joints,joints]
	s += '<g opacity=".22">'+strew(["wear"],105,206,750)+strew(["crack"],21,209,740)+'</g>'
	for y in [195,596]:
		var k := .5 if y == 195 else 1.0
		s += '<g transform="translate(-210 %d) scale(%.1f)"><path fill="#474c49" d="M0 0H3200V20H0Z"/>' % [y,k]
		for i in range(0,int(1600/k),44):
			s += '<path fill="#e5bb58" d="M%d 1h22l-16 18h-22Z"/>' % i
		s += '</g>'+strew(["wear"],54,y,y+17*k,1.3,'opacity=".55"')
	s += """<g stroke="#1b2630" stroke-width="4" stroke-linejoin="round">
<path fill="#52656a" d="M440 20Q576 3 712 20V42H440ZM439 158H713V184H439Z"/>
<path fill="#93a49d" d="M454 42H467V157H454ZM685 42H698V157H685Z"/>
<path stroke="none" fill="#e2fff0" opacity=".28" d="M517 44H542L477 128V96ZM554 44H565L481 151H470ZM479 44H502V156H479ZM509 44H516V156H509ZM655 44H669V156H655Z"/>
<path stroke="#15272c" stroke-width="7" d="M444 37H707M445 163H707"/>
<path stroke="#a8b7a8" stroke-width="3" d="M450 24H702M448 169H704"/>
<path fill="#66797a" d="M287 185V165H359V185ZM810 186V153H860V186Z"/>
<path fill="#1e3036" d="M738 117H816V181H738Z"/>
<path fill="#9cafaf" d="M734 116H820V126H734Z"/>
<path stroke="#53696b" d="M748 138H802M748 145H802M748 152H802"/><path stroke="#a6e84a" d="M749 168H761"/><path stroke="#ffac46" d="M765 168H774"/>
<path stroke="#19252e" stroke-width="5" d="M274 98H362M318 54V144"/>
<use xlink:href="#hazard" transform="translate(576 172) scale(.66)"/></g>"""
	for x in [451,482,518,635,670,700]:
		s += '<use xlink:href="#bolt" x="%d" y="30"/><use xlink:href="#bolt" x="%d" y="175"/>' % [x,x]
	if _escape:
		s += '<path fill="#83958c" stroke="#c4ebe0" stroke-width="2" d="M468 65L520 91L555 60L536 43L584 65L640 44L601 84L684 100L612 98L646 153L570 117L523 156L546 108Z"/><path fill="#152329" d="M512 88L561 63L609 72L628 113L581 140L535 125Z"/><path stroke="#bfe7d3" stroke-width="2" fill="none" d="M512 88L492 104L502 111L468 133M610 76L639 67L646 55L669 44M624 112L666 121L659 136L684 147M546 131L548 141L530 156"/>'
	var barrels := [92,131,921,1066] if _side == 1 else [92,225,1015,1056]
	for x in barrels:
		s += stand("drum",x,rng.randi_range(187,194),1.85)
	for x in [255,777]:
		s += stand("spill",x,186,1.25)
	for i in 3:
		s += stand("spill",285+330*i+rng.randf_range(-74,74),rng.randi_range(626,637),rng.randf_range(.65,1.5))
	return s


func build() -> void:
	var blade := '<path fill="#869591" stroke-width="3" d="M50 49Q30 34 44 10Q57 2 69 14Q50 22 55 48Z"/>'
	var rotor := ""
	for i in 5:
		rotor += '<g transform="rotate(%d 50 50)">%s</g>' % [72*i,blade]
	_fan = sprite(piece("extractor",Vector2(100,100),rotor+'<circle cx="50" cy="50" r="10" fill="#43555b"/>',4),Vector2(318,99),86,far)
	_arm = sprite(piece("pinza",Vector2(142,146),"""
<path stroke-width="8" d="M29 22Q128 17 111 97"/>
<path fill="#e0a947" d="M14 28L30 12L84 47L76 63ZM89 45L108 96L90 101L70 60Z"/>
<path fill="#637879" d="M86 89H113L131 115L117 138L121 115L106 104H93L78 116L82 138L68 116Z"/>
<circle fill="#92a29d" cx="21" cy="21" r="16"/><circle fill="#738588" cx="79" cy="53" r="16"/>
<circle fill="#3c4448" cx="79" cy="53" r="7"/><path d="M40 23L28 38M52 32L42 46"/>
""",5),Vector2(776,55),98,far)
	_arm.offset = Vector2(50,52)
	_body = sprite(piece("peluche",Vector2(206,136),"""
<g stroke="#28303a" stroke-width="5">
<path fill="#48776d" d="M69 68Q22 57 29 90Q6 77 17 63Q-8 83 21 104Q41 116 49 91L65 108Q29 115 52 130Q60 117 85 124L116 121Q131 111 155 127Q173 118 145 99Q182 104 172 72Q176 54 195 63Q183 32 158 54L144 72Z"/>
<circle fill="#669784" cx="58" cy="31" r="23"/><circle fill="#8bc68e" cx="147" cy="34" r="23"/>
<circle fill="#34575b" cx="58" cy="31" r="11"/><circle fill="#34575b" cx="147" cy="34" r="11"/>
<path fill="#679e82" d="M46 76Q41 15 101 16Q155 13 158 67Q165 111 104 115Q45 115 46 76Z"/>
<path fill="#34555a" d="M70 84Q113 98 136 80Q110 121 70 84Z"/>
<path fill="#fff3c9" stroke-width="2" d="M81 88L87 99L94 90ZM116 89L123 97L129 85Z"/>
<path fill="none" stroke-width="3" d="M61 45L70 71M57 55L71 50M61 65L74 60"/>
<path stroke="#a9d68b" d="M85 28Q103 20 119 27M136 47L140 57"/>
</g>"""),Vector2.ZERO,163,far)
	_eye = sprite(piece("orbita",Vector2(72,60),'<ellipse cx="36" cy="30" rx="33" ry="27" fill="#fff3c8"/>',5),Vector2.ZERO,47,far)
	_pupil = sprite(piece("iris",Vector2(40,40),'<circle cx="20" cy="20" r="17" fill="#ff854d"/><circle cx="20" cy="20" r="9" fill="#231c30"/><circle cx="14" cy="12" r="5" stroke="none" fill="white"/>',4),Vector2.ZERO,24,far)
	_lamp = sprite(piece("baliza",Vector2(96,80),'<circle cx="48" cy="36" r="35" stroke="none" fill="#ff6c30" opacity=".28"/><path fill="#ff573e" d="M31 53V35C31 10 65 10 65 35V53Z"/><path stroke="#ffe2a3" d="M41 32V42"/><path fill="#6b797a" d="M24 50H72V63H24Z"/>',5),Vector2(576,15),49,near)
	if _escape:
		_alarm = sprite(piece("alarma",Vector2(16,16),'<path stroke="none" fill="#ff281f" d="M0 0H16V16H0Z"/>'),Vector2(576,35),1552,near)
		_alarm.position.y = DeploymentGrid.FIELD.y * .5
		_alarm.scale.y = 1000.0/16
	else:
		motes(piece("gas",Vector2(22,22),'<circle cx="11" cy="11" r="9" stroke="#faffd7"/>',3),27,"""
	float f=fract(seconds*(.18+r1*.15)+r2);
	at=vec2(478.+r1*196.+4.*sin(seconds+i),160.-120.*f);
	alpha=.7*sin(f*3.14159);
	size=3.+r2*7.;
""",far)
	motes(FxArt.tex("disco"),32,"""
	float u=fract(seconds*.2+r1);
	at=vec2(i<16.?266.+u*187.:879.-u*213.,(i<16.?161.:65.)+5.*r2-2.);
	size=2.+r2*6.;
	alpha=sin(u*3.14159);
""",far,Color("ffffce"))
	motes(FxArt.tex("disco"),2,"""
	float f=fract(seconds*.57+i*.4);
	at=vec2(i<1.?259.:777.,i<1.?168.+25.*f*f:127.+66.*f*f);
	size=4.+3.*f;
""",near,Color("bdff51"))


func move(_delta: float) -> void:
	_fan.rotation = time*1.65
	_arm.rotation = .18*sin(time*.8)
	_lamp.modulate.a = .68+.32*cos(time*2.4)
	if _alarm:
		_alarm.modulate.a = .22+.14*cos(time*2.4)
	var breath := sin(time*1.8)
	var k := .53 if _escape else .79
	_body.position = Vector2(777,98+8*sin(time*.7)) if _escape else Vector2(576+6*sin(time*.63),102+4*breath)
	_body.scale = Vector2(k*(1-.025*breath),k*(1+.055*breath))
	_eye.position = _body.position-Vector2(0,11*_body.scale.y)
	_body.flip_h = _side < 0
	var blink := smoothstep(-1.,-.91,cos(time*1.18))
	_eye.scale = Vector2(.84,.72*blink+.04)*k
	var target := _root.transform.affine_inverse()*get_viewport().get_mouse_position()-_eye.position
	_pupil.position = _eye.position+Vector2(clampf(target.x/40,-10,10),clampf(target.y/80,-5,5)*blink)*k
	_pupil.scale = Vector2(.77,.77*blink)*k
