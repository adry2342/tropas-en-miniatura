extends Biome
## Ruta de caravanas: tres camellos cruzan entre un arco de roca con oasis y una bomba de petróleo que llena su
## depósito. El matojo le roba el sombrero al cactus y en la vuelta siguiente se lo devuelve. En la segunda
## ronda anochece o entra una tormenta de arena.

const STRIDE := 34.8     ## Lo que avanza un camello por ciclo de paso: con esto las pezuñas no patinan
const BEAM := 66.0       ## Del eje del balancín a la cara curva de la cabeza
const CAMELS_Y := 167.0

var _pump := 0.0
var _start := 0.0
var _beam: Sprite2D
var _clamp: Sprite2D
var _weed: Sprite2D
var _birds: Sprite2D
var _crank: Sprite2D
var _rod: Sprite2D
var _cable: Sprite2D
var _hook: Sprite2D
var _hat: Sprite2D
var _hook_x := 0.0
var _herd := Node2D.new()   ## Los tres camellos, dibujados por piezas en un solo nodo
var _herd_x := PackedFloat32Array([0,0,0])
var _camel := {}
var _garden := Node2D.new() ## Agaves del borde cercano y los montículos que les tapan el pie
var _agaves: Array[Dictionary] = []
var _agave_art: Array[Texture2D] = []
var _heap: Texture2D
var _foot: Texture2D
var _storm := false
var _soil := RandomNumberGenerator.new() ## Azar propio del suelo


func chalk() -> Color:
	return Color("714348")


func back_svg() -> String:
	_storm = rng.randf() < .5 and turn == 1
	_pump = rng.randf_range(166,224)
	if rng.randf() < .5:
		_pump = 1152 - _pump
	_start = rng.randf_range(558,632)
	_soil.seed = hash([rng.seed,"arena"])
	var sky := ["#67b7d1","#ffe1aa"]
	if turn:
		sky = ["#a66f58","#ffc477"] if _storm else ["#382d69","#b76b96"]
	var s := """<defs>
<linearGradient id="sky" x2="0" y2="1"><stop stop-color="%s"/><stop offset=".58" stop-color="%s"/><stop offset="1" stop-color="#ffb562"/></linearGradient>
<linearGradient id="haze" x2="0" y2="1"><stop stop-color="#ffdda5" stop-opacity="0"/><stop offset="1" stop-color="#ffdda5" stop-opacity=".5"/></linearGradient>
<g id="mesa"><path d="M-128 0L-83 -29L-79 -50L-60 -55L-53 -95L-42 -101H31L44 -94L49 -66L65 -63L72 -25L114 0Z"/>
<path fill="#874552" opacity=".38" d="M-56 -76L10 -72L18 -74L48 -72V-69L3 -68L-13 -71H-56ZM-81 -39L-28 -36L-16 -39L69 -35L70 -30L-30 -33L-82 -35Z"/>
<path fill="#ffdfa1" opacity=".45" d="M-61 -54L-14 -57L-26 -52ZM-84 -28L2 -24L-62 -23ZM-31 -86L28 -88L1 -84Z"/>
<path fill="#632e43" opacity=".31" d="M16 -100L42 -94L49 -66L65 -63L72 -25L114 0H-16L20 -35L5 -32L12 -78L-11 -79Z"/>
<path fill="#ffcc8b" opacity=".48" d="M-53 -94L-42 -100H31L38 -95L-36 -91L-55 -78ZM-78 -48L-60 -54L4 -48L-72 -44L-80 -38ZM-48 -69H-11L-48 -65Z"/></g></defs>
<path fill="url(#sky)" d="M-200 -110H1352V200H-200Z"/>""" % sky
	for i in 77:
		var star := '<circle fill="#fff4c9" cx="%d" cy="%d" r="%.1f"/>' % [rng.randi_range(-200,1352),rng.randi_range(-110,64),rng.randf_range(.6,1.5)]
		if turn and not _storm:
			s += star
	var sun := rng.randf_range(420,730)
	for r in [96,72,48]:
		s += '<circle fill="#fff4ac" cx="%d" cy="%d" r="%d" opacity="%.2f"/>' % [sun,96 if turn else 57,r,.94 if r==48 else .16]
	for row in 2:
		for i in 10:
			s += '<use xlink:href="#mesa" fill="%s" transform="translate(%d %d) scale(%.2f %.2f)"/>' % [(["#bf7782","#8f5063"] if turn else ["#e3ab86","#c37358"])[row],i*190-250+rng.randi_range(-68,68),146+row*20,rng.randf_range(.8,1.6),rng.randf_range(.26,.86)]
	s += """<path fill="#f2b872" d="M-200 130Q180 159 480 132T1000 142T1352 131V210H-200Z"/>
<path fill="url(#haze)" d="M-200 110H1352V154H-200Z"/>
<path fill="#da915d" d="M-200 130Q180 159 480 132Q370 139 300 160H-200ZM540 128Q800 113 1000 142Q740 140 663 156Z"/>
<g transform="translate(%d 170)" fill="%s" stroke="#603747" stroke-linejoin="round" stroke-width="2">
<path d="M-190 0L-145 -29L-133 -70L-106 -79L-90 -121L-59 -130L38 -126L75 -112L88 -77L118 -62L129 -28L172 0H44L66 -34L53 -70L20 -88L-21 -87L-54 -64L-66 -28L-43 0Z"/>
<g stroke="none"><path fill="%s" d="M-99 -97L-43 -103L-29 -101L82 -95L83 -90L-5 -96L-42 -97L-102 -90ZM-139 -50L-95 -54L-59 -51L-61 -46L-138 -44ZM62 -47L84 -43L123 -49L125 -44L64 -39Z"/>
<path fill="#733d45" d="M-94 -111L-11 -105L-60 -106L-65 -97L-69 -107ZM-118 -66L-92 -61L-104 -37L-106 -58ZM36 -107L69 -105L66 -83L61 -102ZM-148 -28L-96 -32L-69 -27L-94 -26Z"/>
<path fill="#703b47" opacity=".85" d="M-105 0L-79 -37L-77 -67L-33 -96L20 -88L-21 -87L-54 -64L-66 -28L-43 0ZM38 -126L75 -112L88 -77L118 -62L129 -28L172 0H93L105 -34L77 -43L69 -93Z"/>
<path fill="%s" d="M-90 -121L-59 -130L38 -126L65 -115L-47 -120L-96 -106ZM-133 -70L-106 -79L-80 -76L-129 -63ZM64 -73L110 -64L71 -63ZM-93 -80L-35 -101L-76 -79L-84 -53ZM-144 -32L-115 -37L-90 -32Z"/>
<path fill="#d98c62" d="M-170 -12L-149 -25L-122 -25L-95 -14L-72 -18L-54 -7H-170ZM58 -15L80 -30L96 -26L103 -17L119 -22L147 -9H54Z"/></g></g>
<path fill="%s" stroke="#ffd596" stroke-width="2.5" d="M-200 164Q44 127 308 153T780 153T1352 160V210H-200Z"/>
<path fill="#a25040" opacity=".38" d="M-180 170Q58 133 290 153Q198 147 139 176ZM488 171Q731 158 810 149Q738 159 714 178ZM849 166Q1060 117 1352 160Q1170 143 1095 181Z"/>
<g transform="translate(%d 155)">
<ellipse rx="55" ry="7" fill="#ffcc89"/><ellipse rx="46" ry="5" fill="#5baca9"/>
<path fill="#b9ece1" d="M-38 0L17 -2L-15 1L30 2L-24 3Z"/>
<g id="palm"><path fill="#98604b" stroke="#714743" stroke-width="1.5" d="M0 0Q5 -19 -9 -39L-5 -40Q10 -23 6 0Z"/>
<path fill="#427361" d="M-7 -37Q-26 -33 -30 -21Q-31 -40 -14 -40Q-31 -46 -37 -39Q-31 -56 -10 -45Q-11 -59 5 -60L-4 -46Q17 -53 20 -36Q14 -41 0 -41Q16 -35 10 -21Q6 -33 -7 -37Z"/>
<path fill="#8bb169" d="M-36 -41Q-26 -52 -10 -43L-21 -44ZM-6 -42Q6 -50 16 -41L6 -43ZM-28 -28Q-23 -40 -9 -39Z"/></g>
<use xlink:href="#palm" transform="translate(24 -5) scale(.67)"/></g>""" % [1152-_pump,"#9c5e49" if not turn else "#804459","#d88a61" if not turn else "#a9605f","#f2b872" if not turn else "#cb7d66","#d99259" if not turn else "#bc705c", 1152-_pump+8]
	return s


const CACTUS := """<g  stroke="#432e37" stroke-width="3.5" stroke-linejoin="round"><path fill="#6e8f7b" d="M-9 0V-29Q-33 -28 -33 -48V-64Q-26 -74 -20 -64V-50Q-20 -42 -9 -43V-87Q0 -102 9 -87V-60Q20 -60 20 -69V-77Q26 -86 32 -77V-68Q32 -46 9 -45V0Z"/>
<path stroke="none" fill="#466959" d="M2 -91Q7 -91 8 -86V-58Q25 -57 25 -78L31 -76V-67Q30 -46 7 -46V0H1ZM-31 -53Q-29 -31 -6 -37V-30Q-31 -30 -31 -53Z"/>
<path fill="none" stroke="#41645b" stroke-width="1.6" d="M-4 -79V-5M-24 -60V-49L-19 -41M-12 -34L-6 -35"/>
<path fill="none" stroke="#bace8a" stroke-width="3" d="M-6 -84V-49M-6 -31V-9M-27 -62V-46M25 -74V-65"/>
<path fill="#e26548" d="M-5 -87L-15 -97L-6 -98L-4 -108L3 -101L13 -104L10 -93L15 -89L4 -86Z"/><circle fill="#ffda67" cx="0" cy="-94" r="4" stroke-width="1.6"/></g>
"""


func land_svg() -> String:
	var s := """<defs>
<linearGradient id="sand" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>
<g id="crack"><path fill="#995941" d="M-62 3L-38 -1L-20 -6L-4 -3L14 -9L44 -8L16 -6L0 0L22 6L46 6L20 9L-6 3L-21 -3L-39 2Z"/></g>
<g id="grit"><path fill="#ad6b53" d="M-9 0L-3 -4L8 0ZM10 3L15 0L19 3Z"/><path fill="#fff2bf" d="M-10 2L0 0L8 2Z"/></g>
<g id="cactus">%s</g>
<g id="prickly" stroke="#412f37" stroke-width="3.3">
<path fill="#59806a" d="M-9 -30C-46 -28 -38 -70 -23 -59Q-7 -50 -9 -30ZM4 -24C6 -64 42 -56 29 -33Q23 -23 4 -24Z"/>
<path fill="#8da15e" d="M-9 0C-34 -58 19 -59 11 0Z"/><path fill="#526f56" stroke="none" d="M-6 -42Q13 -26 -2 -1H10Q14 -43 -6 -42Z"/>
<path fill="none" stroke="#e5ce76" stroke-linecap="round" stroke-width="4" d="M-25 -50l2 5M-10 -29v5M-5 -14v2M19 -42l-2 4"/>
<path fill="#ff8864" d="M-31 -58L-42 -62L-37 -72L-29 -68L-22 -71L-24 -60Z"/></g>
<g id="agave" stroke="#483a3a" stroke-width="2.5" stroke-linejoin="round"><path fill="#64806b" d="M-18 0L-34 -21L-12 -13L-18 -38L-3 -18L5 -47L10 -19L26 -34L17 -10L33 -16L20 0Z"/><path fill="#9da567" d="M-15 0L-21 -12L-5 -6L0 -23L6 -6L21 -15L15 0Z"/></g>
</defs>
<path fill="url(#sand)" d="M-200 173Q112 192 430 177T970 179T1352 171V760H-200Z"/>
<path fill="#ffdca7" opacity=".45" d="M-200 185Q140 160 440 189T1000 189T1352 186V203Q770 220 450 198T-200 210Z"/>
<path fill="#c98b6b" opacity=".18" d="M-200 354Q142 264 620 312T1352 287Q980 386 534 335T-200 354ZM-200 514Q250 472 670 491T1352 421V490Q990 543 515 510T-200 550Z"/>""" % ["#e8ae93" if turn else "#f5cda9", "#bf827a" if turn else "#dd9a78", CACTUS]
	s += _dunes()
	for i in 8:
		var x := rng.randf_range(-120,1280)
		var y := rng.randf_range(209,231) if i < 4 else rng.randf_range(558,572)
		s += stand("crack",x,y,.72+fposmod(x,.5),i % 3 == 0,'opacity=".29"')
		s += stand("grit",x+27,y+4,1,false,'opacity=".47"')
	s += strew(["grit"],128,196,574,.87,'opacity=".38"')
	_hook_x = 810 if _pump < 576 else 690
	for x: float in [-117,-48 if _pump < 576 else 54,352 if _pump < 576 else 304,_hook_x,1090,1265]:
		var k := rng.randf_range(.89,1.62)
		var gap := rng.randf_range(24,34)
		s += contact(x,196,29)
		if x != _hook_x:
			s += stand("cactus",x,197,k) + _lap(x,196,17*k)
		s += contact(x+gap,200,24)
		if x < 1000:
			s += stand("prickly",x+gap,201,.79+gap*.011) + _lap(x+gap,200,15)
		else:
			s += stand("cactus",x+gap,201,.75) + _lap(x+gap,200,13)
		s += stand("agave",x+13,203,.59) + _lap(x+13,202,14)
	return s + _oilfield() + _rocks()


## Color de la arena a la altura `y`, el mismo del degradado del suelo.
func _sand(y: float, shade := 0.0) -> String:
	var ends := [Color("e8ae93"),Color("bf827a")] if turn else [Color("f5cda9"),Color("dd9a78")]
	var c := (ends[0] as Color).lerp(ends[1],clampf((y-171)/589,0,1))
	if y < 206: # la franja clara que barre el viento junto al horizonte
		c = c.lerp(Color("ffdca7"),.45)
	return "#" + c.lerp(Color("8a4a48"),shade).to_html(false)


## Labio de arena que tapa el pie de lo que crece en el suelo.
func _lap(x: float, y: float, w: float) -> String:
	return '<path fill="%s" d="M%.1f %.1fq%.1f %.1f %.1f %.1fq%.1f -2 %.1f %.1fq%.1f %.1f %.1f 0Z"/><path fill="none" stroke="%s" stroke-width="1.4" stroke-linecap="round" d="M%.1f %.1fq%.1f %.1f %.1f %.1f"/>' % [
			_sand(y), x-w,y+3, w*.4,-1.5,w*.7,-4.5, w*.35,w*.7,1.0, w*.3,3.0,w*.6,
			_sand(y,.2), x-w*.45,y-.8,w*.4,-2.0,w*.95,0.0]


## Suelo: lomas con cresta, campos de rizos que se separan hacia la cámara y rastros pequeños.
func _dunes() -> String:
	var s := ""
	for i in 5:
		var y: float = [236,292,362,446,538][i]
		var from := -260.0 + fposmod(i*533.0+_soil.randf_range(0,160),700)
		var w := _soil.randf_range(620,900)
		var h: float = [9,13,18,23,20][i]
		var tilt := _soil.randf_range(-16,16)
		var crest := "M%.0f %.0fC%.0f %.0f %.0f %.0f %.0f %.0f" % [from,y,from+w*.3,y-h*1.8+tilt,from+w*.62,y+h*1.3+tilt,from+w,y-h*.4]
		s += '<path fill="#fff0cd" opacity=".16" d="%sQ%.0f %.0f %.0f %.0fZ"/>' % [crest,from+w*.45,y-h*2.6+tilt,from,y]
		s += '<path fill="#a9604c" opacity=".11" d="%sQ%.0f %.0f %.0f %.0fT%.0f %.0fZ"/>' % [crest,from+w*.72,y+h*2.6+tilt,from+w*.4,y+h*.9+tilt*.5,from,y]
		s += '<path fill="none" stroke="#fff0cd" stroke-width="1.6" opacity=".38" d="%s"/>' % crest
	# Rizos del viento: filas onduladas, cortadas y alternas dentro de cada campo.
	var dark := ""
	var light := ""
	for field: Array in [[-40,272,260,38],[600,322,290,48],[1170,268,250,36],[190,456,330,58],[960,492,340,54]]:
		var mid := Vector2(field[0]+_soil.randf_range(-50,50),field[1]+_soil.randf_range(-8,8))
		var y := mid.y-float(field[3])
		var row := 0
		while y < mid.y+field[3]:
			var k := depth(y)
			var reach: float = field[2]*sqrt(maxf(1-pow((y-mid.y)/field[3],2),0))
			var x := mid.x-reach+_soil.randf_range(0,50)
			while x < mid.x+reach-20:
				var w := _soil.randf_range(46,118)*k
				var wave := 3.4*k*sin(x*.017+row*.5)
				dark += "M%.1f %.1fq%.1f %.1f %.1f %.1ft%.1f %.1fq%.1f %.1f %.1f %.1ft%.1f %.1fZ" % [x,y+wave, w*.25,-4.6*k,w*.5,-.6*k, w*.5,.6*k, -w*.25,4.4*k,-w*.5,2.0*k, -w*.5,-2.0*k]
				light += "M%.1f %.1fq%.1f %.1f %.1f %.1fq%.1f %.1f %.1f %.1fZ" % [x+w*.06,y+wave+1.6*k, w*.3,-2.4*k,w*.5,1.4*k, -w*.2,1.2*k,-w*.5,-1.4*k]
				x += w+_soil.randf_range(14,64)*k
			y += 9.6*k
			row += 1
	s += '<path fill="#a9604c" opacity=".15" d="%s"/><path fill="#fff0cd" opacity=".26" d="%s"/>' % [dark,light]
	# Paseo de una lagartija: la cola deja un surco y las patas, puntos a los lados.
	var trail := ""
	var feet := ""
	for walk in 2:
		var p := Vector2(_soil.randf_range(60,300)+walk*620,_soil.randf_range(556,568) if walk else _soil.randf_range(226,236))
		trail += "M%.1f %.1f" % [p.x,p.y]
		for j in 34:
			var k := depth(p.y)
			p += Vector2(6.5,(-1.1 if walk else .55)+2.6*sin(j*.72))*k
			trail += "L%.1f %.1f" % [p.x,p.y]
			if j % 2:
				feet += "M%.1f %.1fl%.1f %.1f" % [p.x,p.y+(4.2 if j % 4 == 1 else -4.2)*k,2.4*k,-.5*k]
	return s + '<g fill="none" stroke="#9a5748" stroke-linecap="round" stroke-linejoin="round" opacity=".30"><path stroke-width="1.3" d="%s"/><path stroke-width="2.2" d="%s"/></g>' % [trail,feet]


## Borde cercano: filas de roca por estratos. En los huecos se junta la arena, y solo de ahí nacen los agaves.
func _rocks() -> String:
	var lip := "M-210 620"
	for i in 80:
		lip += "L%d %.1f" % [i*20-210,585+3.4*sin(i*.29+_pump)+1.8*sin(i*.83)]
	var s := '<path fill="%s" d="%sV760H-210Z"/><path fill="%s" transform="translate(0 8)" d="%sV760H-210Z"/>' % [_sand(600,.30),lip,_sand(600,.48),lip]
	s += '<path fill="none" stroke="#ffe6bd" stroke-width="2.6" opacity=".9" d="%s"/>' % lip.replace("M-210 620L","M")
	# Regueros de arena que se escurren por el talud.
	for i in 8:
		var x := -170+i*197+_soil.randf_range(-50,50)
		var w := _soil.randf_range(9,17)
		s += '<path fill="%s" opacity=".5" d="M%.1f 587h%.1fq%.1f 14 %.1f 60h%.1fq%.1f -40 %.1f -60Z"/>' % [_sand(600,.17),x,w,w*.2,w*1.5,-w*3.6,w*.9,w*1.1]
	_agaves.clear()
	for row in 3:
		var base: float = [644,716,776][row]
		var size: float = [1.0,1.22,1.4][row]
		if row:
			var under: float = [0,648,718][row]
			s += '<path fill="%s" d="M-210 %.0fQ100 %.0f 420 %.0fT1000 %.0fT1370 %.0fV770H-210Z"/>' % [_sand(base,.42),under,under-7,under+1,under-4,under]
		var x := -236.0 + row*31
		while x < 1380:
			for i in rng.randi_range(1,3):
				var w := rng.randf_range(52,172)*size
				var h := rng.randf_range(27,42)*size*lerpf(.78,1.2,(w/size-52)/120)
				s += _rock(x+w*.5,base,w,h)
				x += w*.93
			var gap := rng.randf_range(38,60)*size
			var at := Vector2(x+gap*.46,base-13*size)
			s += _drift(at,gap*.95,base)
			var plant := {"at":at,"kind":rng.randi() % 3,"k":rng.randf_range(.62,.86)*size}
			if row == 0:
				_agaves.append(plant) # la fila de delante se mece: la dibuja `_garden`
			else:
				plant.k = minf(plant.k,.66) # sus puntas no asoman cortadas en 16:9
				s += '<g transform="translate(%.1f %.1f) scale(%.2f)">%s</g>' % [at.x,at.y+5,plant.k,_agave(plant.kind)] + _heap_svg(at,plant.k)
			x += gap
	return s


func _rock(x: float, base: float, w: float, h: float) -> String:
	var top := base-h
	var p: Array[Vector2] = [Vector2(-.5,.50),Vector2(rng.randf_range(-.42,-.33),.12),Vector2(rng.randf_range(-.12,.1),0),Vector2(rng.randf_range(.28,.38),.10),Vector2(.5,.46),
			Vector2(.38,.55),Vector2(rng.randf_range(.02,.16),.40),Vector2(rng.randf_range(-.26,-.14),.47)]
	for i in 8:
		p[i] = Vector2(x+p[i].x*w,top+(p[i].y+rng.randf_range(-.035,.035))*h)
	var low := base+8
	var s := '<path fill="#b3634b" stroke="#64393a" stroke-width="3.4" stroke-linejoin="round" d="%sL%.1f %.1fH%.1fZ"/>' % [_path(p.slice(0,5)),x+w*.53,low,x-w*.53]
	s += '<path fill="#80443f" d="%sL%.1f %.1fL%.1f %.1fZ"/>' % [_path([p[6],p[5],p[4]]),x+w*.52,low,x+w*.2,low]
	# Estratos que siguen la cara: dos vetas oscuras y una clara.
	for i in 3:
		var v: float = [.62,.76,.90][i]
		var y := top+v*h
		s += '<path fill="%s" opacity="%.2f" d="M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ"/>' % [["#7a3f3f","#e39a69","#7a3f3f"][i],[.55,.7,.5][i],
				x-w*.5,y, x-w*.2,y+h*.05, x+w*rng.randf_range(.02,.14),y-h*.02, x+w*rng.randf_range(.0,.12),y+h*.05, x-w*.22,y+h*.11, x-w*.51,y+h*.06]
	s += '<path fill="#dd9460" stroke="#64393a" stroke-width="1.8" stroke-linejoin="round" d="%sZ"/>' % _path(p)
	s += '<path fill="#ffc487" d="M%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fZ"/>' % [p[0].x+w*.05,p[0].y-h*.03, p[1].x+w*.02,p[1].y+h*.05, p[2].x,p[2].y+h*.06, p[2].x-w*.12,p[2].y+h*.14, p[1].x+w*.05,p[1].y+h*.17]
	# Grieta que baja por la cara de una de cada dos, y arena que el viento dejó encima de algunas.
	var crack := rng.randf_range(-.36,.1)
	var luck := rng.randf()
	if luck < .5:
		s += '<path fill="#64393a" d="M%.1f %.1fl%.1f %.1fl%.1f %.1fl%.1f %.1fl%.1f %.1fZ"/>' % [x+w*crack,top+h*.52,w*.025,h*.16,-w*.012,h*.17,w*.004,-h*.15,-w*.034,-h*.14]
	elif luck > .72 and w > 90:
		s += '<path fill="%s" d="M%.1f %.1fq%.1f %.1f %.1f %.1fq%.1f %.1f %.1f %.1fq%.1f %.1f %.1f %.1fZ"/>' % ["#f2ba86",x-w*.16,top+h*.34,w*.08,-h*.18,w*.2,-h*.16,w*.1,0.0,w*.16,h*.1,-w*.16,h*.12,-w*.36,h*.06]
	return s


## Arena amontonada en el hueco entre dos rocas, con sus guijarros.
func _drift(at: Vector2, w: float, base: float) -> String:
	var s := '<path fill="%s" stroke="%s" stroke-width="2" stroke-linejoin="round" d="M%.1f %.1fQ%.1f %.1f %.1f %.1fQ%.1f %.1f %.1f %.1fZ"/>' % [_sand(520),_sand(600,.5),
			at.x-w*.8,base+11, at.x-w*.42,at.y-1, at.x,at.y, at.x+w*.42,at.y+1,at.x+w*.8,base+11]
	s += '<path fill="%s" d="M%.1f %.1fQ%.1f %.1f %.1f %.1fQ%.1f %.1f %.1f %.1fZ"/>' % [_sand(600,.2),
			at.x+w*.06,at.y+3, at.x+w*.42,at.y+4,at.x+w*.74,base+10, at.x+w*.2,base+8,at.x+w*.06,at.y+3]
	for i in 3:
		var p := Vector2(at.x+w*[-.44,.34,.5][i]+rng.randf_range(-3,3),base+rng.randf_range(0,3))
		s += '<path fill="#c07a57" stroke="#64393a" stroke-width="1.6" stroke-linejoin="round" d="M%.1f %.1fl2 -4l5 -1l4 4l-1 3h-8Z"/>' % [p.x,p.y]
	return s


## Tres plantas distintas con la raíz en (0, 0): agave ancho, yuca de hojas finas y agave en flor.
static func _agave(kind: int) -> String:
	var s := ""
	var green: Array = [["#64866f","#456455","#a9c08a"],["#7f955c","#5b7049","#c3cc84"],["#5f8a7c","#416659","#a5c79a"]][kind]
	if kind == 2:
		s += '<path fill="none" stroke="#483a3a" stroke-width="7.5" d="M0 -8Q4 -38 1 -68"/><path fill="none" stroke="#9aa765" stroke-width="3.4" d="M0 -8Q4 -38 1 -68"/>'
		for i in 7:
			var y := -72.0+i*5.2
			var side := -1.0 if i % 2 else 1.0
			s += '<path fill="#f5c653" stroke="#6b4433" stroke-width="2" d="M2 %.1fq%.1f -9 %.1f -7q%.1f 5 %.1f 9Z"/>' % [y+4,side*3,side*(5+i),side*3,-side*(3+i)]
	var angles: Array = [[0,-24,25,-47,48,-70,71,-12,14],[4,-13,20,-28,35,-42,49,-56,63,-72,76,-3],[0,-30,29,-53,54,-70,71]][kind]
	for i in angles.size():
		var way := Vector2.from_angle(deg_to_rad(float(angles[i])-90))
		var span: float = [58-absf(angles[i])*.26,66-absf(angles[i])*.22,40-absf(angles[i])*.06][kind]
		if kind == 0 and i > 6:
			span = 31
		var side := way.orthogonal()*float([7.5,4.0,8.0][kind])
		var tip := way*span+Vector2(0,absf(angles[i])*.10)
		var belly := way*span*.42
		s += '<path fill="%s" stroke="#3f3436" stroke-width="2.8" stroke-linejoin="round" d="M%.1f %.1fQ%.1f %.1f %.1f %.1fQ%.1f %.1f %.1f %.1fZ"/>' % [green[0],side.x*.6,side.y*.6,belly.x+side.x*1.3,belly.y+side.y*1.3,tip.x,tip.y,belly.x-side.x*1.3,belly.y-side.y*1.3,-side.x*.6,-side.y*.6]
		var dim := side if side.x > 0 or (is_zero_approx(side.x) and side.y > 0) else -side
		s += '<path fill="%s" stroke="none" d="M0 0L%.1f %.1fQ%.1f %.1f %.1f %.1fZ"/>' % [green[1],tip.x*.95,tip.y*.95,belly.x+dim.x*1.05,belly.y+dim.y*1.05,dim.x*.4,dim.y*.4]
		s += '<path fill="none" stroke="%s" stroke-width="1.7" stroke-linecap="round" d="M%.1f %.1fL%.1f %.1f"/>' % [green[2],belly.x*.7-dim.x*.55,belly.y*.7-dim.y*.55,tip.x*.8-dim.x*.12,tip.y*.8-dim.y*.12]
	return s


## Montoncito que tapa la raíz.
func _heap_svg(at: Vector2, k: float) -> String:
	return '<g transform="translate(%.1f %.1f) scale(%.2f)"><path fill="%s" d="M-27 10Q-17 0 -8 -2Q2 -6 11 -1Q21 2 28 10Q0 15 -27 10Z"/><path fill="none" stroke="%s" stroke-width="2" stroke-linecap="round" d="M-17 2Q-9 -3 -3 -3T11 -1T20 3"/></g>' % [at.x,at.y+2,k,_sand(520),_sand(600,.5)]


static func _path(points: Array) -> String:
	var d := ""
	for p: Vector2 in points:
		d += "L%.1f %.1f" % [p.x,p.y]
	return "M" + d.substr(1)


## Bancada de la bomba, cabeza de pozo bajo el balancín, tubería sobre la arena y depósito.
func _oilfield() -> String:
	var well := _pump-BEAM
	var tank := well-76
	var s := contact(_pump+4,194,118) + """<g transform="translate(%.1f 193)" stroke="#452b36" stroke-width="2.4" stroke-linejoin="round">
<path stroke-width="5" d="M-19 -15L16 -41M19 -15L-16 -41"/><path fill="none" stroke="#c9774f" stroke-width="2" d="M-19 -15L16 -41M19 -15L-16 -41"/>
<path fill="#b85c3d" d="M-34 -6L-6 -77H6L34 -6H21L0 -59L-21 -6Z"/>
<path fill="#ed9761" stroke="none" d="M-32 -8L-5 -74L-4 -64L-26 -8ZM4 -58L23 -8H27Z"/>
<path fill="#754846" d="M31 -7V-38H63V-7Z"/><path fill="#96605a" stroke="none" d="M33 -36H43V-9H33Z"/><path stroke-width="1.4" d="M50 -32H59M50 -27H59M50 -22H59"/>
<path fill="#8d5a4d" d="M-44 -8H76V2H-44Z"/><path stroke="#d99a72" stroke-width="1.8" d="M-42 -6H74"/></g>""" % _pump
	for x: float in [-40,-6,34,72]:
		s += _lap(_pump+x,195,14)
	# Tubería: sale del pozo, baja con un codo, corre sobre dos calzos y entra en el depósito.
	s += contact(well-32,194,52)
	s += '<path fill="#8a6047" stroke="#452b36" stroke-width="1.8" d="M%.1f 187h7v8h-7ZM%.1f 187h7v8h-7Z"/>' % [well-24,well-44]
	var run := "M%.1f 174H%.1fQ%.1f 174 %.1f 180Q%.1f 187 %.1f 187H%.1f" % [well,well-9,well-15,well-15,well-15,well-21,tank+20]
	s += '<path fill="none" stroke="#452b36" stroke-width="8.4" d="%s"/><path fill="none" stroke="#9b7a68" stroke-width="4.6" d="%s"/><path fill="none" stroke="#d3b196" stroke-width="1.4" transform="translate(-.4 -1.2)" d="%s"/>' % [run,run,run]
	s += '<path fill="#6d5149" stroke="#452b36" stroke-width="1.6" d="M%.1f 182h4v10h-4ZM%.1f 181h4v12h-4Z"/>' % [well-35,tank+22]
	# Cabeza de pozo, clavada en el suelo.
	s += contact(well,195,24) + """<g transform="translate(%.1f 195)" stroke="#452b36" stroke-width="2.2" stroke-linejoin="round">
<path stroke-width="4.4" d="M0 -70V-28"/><path stroke="#e8d6b4" stroke-width="1.8" d="M0 -70V-28"/>
<path fill="#a34f39" d="M-9 2V-14H9V2Z"/><path fill="#cf764d" d="M-6 -14V-26H6V-14ZM-11 -17V-12H11V-17ZM-4 -26V-32H4V-26Z"/>
<path fill="#f0a771" stroke="none" d="M-7 0V-11H-4V0ZM-4.5 -18V-25H-2V-18Z"/>
<path stroke-width="3.4" d="M7 -21H13"/><path fill="none" stroke="#452b36" stroke-width="4.6" d="M14 -27V-15"/><path fill="none" stroke="#c8483c" stroke-width="2" d="M14 -26V-16"/></g>""" % well + _lap(well,196,16)
	# Depósito ribeteado, con escalera desde el suelo hasta la tapa y su chorretón.
	s += contact(tank+3,196,52) + """<g transform="translate(%.1f 196)" stroke="#452b36" stroke-width="2.4" stroke-linejoin="round">
<path fill="#c3aa88" d="M-23 0V-43Q0 -48 23 -43V0Q0 4 -23 0Z"/>
<path stroke="none" fill="#8e735f" d="M9 -44L22 -42V-1L9 1Z"/><path stroke="none" fill="#e9d6b0" d="M-19 -43H-13V0L-19 -1Z"/>
<path fill="#b2543f" d="M-23 -31Q0 -27 23 -31V-22Q0 -18 -23 -22Z"/><path stroke="none" fill="#7d3b37" d="M9 -28L22 -30V-22L9 -20Z"/>
<path fill="none" stroke="#7d6455" stroke-width="1.3" d="M-22 -12Q0 -8 22 -12"/>
<path fill="#9d8469" d="M-26 -42Q-14 -54 0 -55Q14 -54 26 -42Q0 -37 -26 -42Z"/><path stroke="none" fill="#cdb692" d="M-21 -44Q-12 -52 -1 -53Q-4 -47 -8 -42Z"/><path fill="#6d5149" d="M-4 -54V-59H4V-54Z"/>
<path stroke="none" fill="#3c2a33" opacity=".75" d="M12 -41Q17 -40 17 -41V-33Q16 -29 15 -33Q14 -37 12 -36Z"/>
<path fill="none" stroke-width="1.8" d="M-15 2V-47M-6 2V-47M-15 -5H-6M-15 -12H-6M-15 -19H-6M-15 -26H-6M-15 -33H-6M-15 -40H-6"/></g>""" % tank
	return s + _lap(tank-16,197,16) + _lap(tank+13,197,17)


## Piezas del camello, mirando a la derecha. El suelo queda en y = 92 del lienzo del cuerpo.
func _camel_art() -> void:
	for rug: String in ["#bd463d","#23898f","#73579c"]:
		var dark := "#" + Color(rug).darkened(.32).to_html(false)
		var light := "#" + Color(rug).lightened(.25).to_html(false)
		_camel[rug] = piece("camelloCuerpo",Vector2(120,72),"""<path fill="#d99548" d="M24 43Q22 31 35 29Q44 27 48 16Q55 4 63 15Q68 27 79 30Q93 31 97 42Q98 54 85 57Q72 53 61 55Q46 59 35 56Q25 54 24 43Z"/>
<path fill="#a9603a" stroke="none" d="M26 46Q44 52 62 48Q80 46 95 46Q95 53 85 55Q72 51 61 53Q46 57 35 54Q27 52 26 46Z"/>
<path fill="#f3c07a" stroke="none" d="M28 38Q29 32 37 31Q43 30 46 25L44 33Q34 34 28 38ZM71 30Q82 32 90 37Q80 35 72 35Z"/>
<path fill="%s" d="M43 29Q47 11 56 9Q64 11 69 29L73 49Q57 55 40 49Z"/>
<path stroke="none" fill="%s" d="M60 11Q65 16 67.5 29L71.5 48L62 50.5Q64 30 60 11Z"/><path stroke="none" fill="%s" d="M46 29Q49 15 54 12Q50 24 49 36Q46 36 45 34Z"/>
<path fill="none" stroke="#ffdc96" stroke-width="2.4" d="M42 42Q57 47 71.5 42"/><path fill="none" stroke="#ffdc96" stroke-width="1.8" d="M43 51v4M48 52v4M53 53v4M58 53v4M63 52v4M68 51v4"/>
<path fill="#ffe295" stroke-width="1.6" d="M56 21L62 29L56 37L50 29Z"/>
<path fill="#8a5a3f" d="M33 27Q30 18 39 17Q48 17 47 26Q46 33 40 33Q34 33 33 27Z"/><path stroke="none" fill="#b98258" d="M35 25Q35 19 41 19Q37 23 37 29Z"/><path stroke-width="1.8" stroke="#ffdc96" d="M34 27Q40 24 47 25"/>""" % [rug,dark,light],2.7)
	for shut in 2:
		var eye := '<path stroke="none" fill="#fff6dd" d="M37 15Q42 11 46 16Q42 20 37 15Z"/><circle stroke="none" fill="#291932" cx="42.5" cy="15.5" r="2.3"/><path stroke-width="2" d="M35.5 14.5Q41 10 47 15"/>'
		if shut:
			eye = '<path stroke-width="2" d="M36 15Q41 19 47 16M38 18l-1 2M42 19v2"/>'
		_camel["cara%d" % shut] = piece("camelloCara",Vector2(72,76),"""<path fill="#d99548" stroke="none" d="M6 51Q19 59 27 46Q33 34 30 18L44 22Q47 42 37 58Q26 74 7 70Q-1 60 6 51Z"/>
<path d="M15 54Q23 54 27 45Q32 34 30 19M44 24Q47 43 37 58Q28 71 11 71"/>
<path fill="#a9603a" stroke="none" d="M43 27Q45 43 35.5 57Q27 69.5 12 69.5L10 65Q26 64 34 48Q39 38 38 27Z"/>
<path fill="#8a4f35" d="M30 24Q26 20 27 14Q31 7 37 8Q33 14 34 21Z"/><path fill="#c98445" d="M33 11Q25 11 23 4Q32 2 38 8Z"/>
<path fill="#d99548" d="M30 17Q31 7 41 7Q49 7 53 12Q64 11 67 18Q69 25 63 28Q56 32 47 29Q32 30 30 17Z"/>
<path fill="#f6cf92" stroke="none" d="M53 14Q63 13 65.5 19Q67 24 62 26.5Q55 30 49 27Q49 18 53 14Z"/><path fill="#f3c07a" stroke="none" d="M34 12Q37 9 43 9.5Q39 12 36 17Z"/>
<path stroke-width="1.8" d="M52 24Q58 26 66 23M61 16.5q2 -1 3 1"/>%s
<path fill="none" stroke="#b5413a" stroke-width="2.6" d="M50 11Q47 19 50 29M49 19L33 23"/>""" % eye,2.7)
	# Los contornos de los dos tramos van debajo de los dos rellenos: la rodilla no enseña junta.
	var thigh := "M6 3Q14 -1 22 3L18 27Q14 31 10 27Z"
	var shin := "M9 6Q9 1 14 1Q19 1 19 6L17 29H11Z"
	_camel["musloTinta"] = piece("camelloMusloTinta",Vector2(28,38),'<path fill="#241b30" stroke-width="5" d="M7 11L10 27Q14 31 18 27L21 11Z"/>',5)
	_camel["cañaTinta"] = piece("camelloCañaTinta",Vector2(28,38),'<path fill="#241b30" stroke-width="5" d="%s"/>' % shin,5)
	_camel["muslo"] = piece("camelloMuslo",Vector2(28,38),'<path fill="#d99548" stroke="none" d="%s"/><path fill="#b46a40" stroke="none" d="M18 2L22 3L18 27Q16 30 14 30Z"/>' % thigh,2)
	_camel["caña"] = piece("camelloCaña",Vector2(28,38),'<path fill="#d99548" stroke="none" d="%s"/><path fill="#b46a40" stroke="none" d="M16 3Q19 3 19 6L17 29H14.5Z"/><path fill="none" stroke="#a9603a" stroke-width="1.4" d="M10.5 8Q13 10 16 8"/>' % shin,2)
	_camel["pie"] = piece("camelloPie",Vector2(24,16),'<path fill="#8a5237" d="M6 4Q11 1 16 4Q21 7 21 13H4Q3 7 6 4Z"/><path stroke-width="1.8" d="M15 13Q15 9 13 8"/><path stroke="none" fill="#c08a5c" d="M7 6Q10 3 13 5Q10 6 8 9Z"/>',2.5)
	_camel["rabo"] = piece("camelloRabo",Vector2(24,36),'<path stroke-width="6.5" d="M17 4Q8 9 10 23"/><path stroke="#c98445" stroke-width="2.4" d="M17 4Q8 9 10 23"/><path fill="#7d4630" stroke-width="2.4" d="M7 22L14 22Q16 30 10 33Q5 29 7 22Z"/>')


func _draw_herd() -> void:
	var rugs := ["#bd463d","#23898f","#73579c"]
	var lag := beat(24,1,3,.5,1.25)
	var perk := beat(24,4.25,.2,.45,.9)
	for i in 3:
		var x := _herd_x[i]
		var step := x/STRIDE
		var run := sin(clampf((fposmod(time-4.5,24))/1.25,0,1)*PI) if i == 2 else 0.0
		var ground := Transform2D(0,Vector2(x,CAMELS_Y))
		_herd.draw_set_transform_matrix(ground)
		_herd.draw_texture_rect(FxArt.tex("disco"),Rect2(-42,-4,88,10),false,Color("7b3e37",.34))
		for j in 3: # polvareda de la carrera
			var puff := fposmod(time*1.9+j/3.0,1)
			_herd.draw_texture_rect(FxArt.tex("disco"),Rect2(-44-24*puff-4,-9*puff-6-6*puff,10+11*puff,8+9*puff),false,Color("fff0d2",run*(1-puff*puff)))
		var body := ground * Transform2D(.014*sin(step*TAU)-.03*run,Vector2(0,-.9*sin(step*TAU*2)))
		for side in 2: # las patas del fondo, el cuerpo y las de delante
			var tint := Color("b3897f") if side == 0 else Color.WHITE
			if side:
				_piece("rabo",body*Vector2(-35,-55),.22*sin(time*2.3+i)+.4*run,Vector2(17,4),Color.WHITE)
				_herd.draw_set_transform_matrix(body)
				_herd.draw_texture(_camel[rugs[(int(_start)+i) % 3]],Vector2(-60,-92))
				var nod := .045*sin(step*TAU*2-.6)
				if i == 2:
					nod += 1.0*lag-.24*perk + .05*lag*sin(time*7)
				elif i == 1:
					nod -= .2*perk
				var blink := 1 if fposmod(time+i*1.7,4.6) < .13 else 0
				_piece("cara%d" % blink,body*Vector2(28,-48),body.get_rotation()+nod,Vector2(9,61),Color.WHITE)
			_leg(body*Vector2(-23,-43),step+.5*side,true,tint)
			_leg(body*Vector2(21,-43),step+.5*side+.14,false,tint)


## Pata con apoyo fijo y vuelo. La rodilla delantera dobla hacia delante; el corvejón, hacia atrás.
func _leg(hip: Vector2, phase: float, hind: bool, tint: Color) -> void:
	var p := fposmod(phase,1)
	var swing := clampf((p-.62)/.38,0,1)
	var reach := 11-22*p/.62 if swing <= 0 else -11+22*smoothstep(0,1,swing)
	var ankle := Vector2(hip.x+reach,CAMELS_Y-5-8*sin(swing*PI))
	var way := ankle-hip
	var bend := acos(clampf(way.length()*.5/20,-1,1))
	var knee := hip+Vector2.from_angle(way.angle()+(bend if hind else -bend))*20
	var upper := (knee-hip).angle()-PI*.5
	var lower := (ankle-knee).angle()-PI*.5
	for ink: String in ["Tinta",""]:
		_piece("muslo"+ink,hip,upper,Vector2(14,6),tint)
		_piece("caña"+ink,knee,lower,Vector2(14,6),tint)
	_piece("pie",ankle,.75*sin(swing*PI),Vector2(11,6),tint)


func _piece(id: String, at: Vector2, turned: float, pivot: Vector2, tint: Color) -> void:
	_herd.draw_set_transform_matrix(Transform2D(turned,at))
	_herd.draw_texture(_camel[id],-pivot,tint)


func _draw_garden() -> void:
	for plant in _agaves:
		var at: Vector2 = plant.at
		var gust := smoothstep(.45,1.0,cos((time-at.x*.002)*.57))
		var lean := (.018+.075*gust)*sin(time*2.1-at.x*.013)+.05*gust
		_garden.draw_set_transform_matrix(Transform2D(lean,Vector2.ONE*float(plant.k),0,at+Vector2(0,5)))
		_garden.draw_texture(_agave_art[plant.kind],Vector2(-80,-100))
		_garden.draw_set_transform_matrix(Transform2D(0,Vector2.ONE*float(plant.k),0,at))
		_garden.draw_texture(_heap,Vector2(-32,-10))
	# El cactus del sombrero también sale de la arena.
	_garden.draw_set_transform_matrix(Transform2D(0,Vector2(_hook_x,197)))
	_garden.draw_texture(_foot,Vector2(-26,-9))


func build() -> void:
	if _storm:
		var cloud := ""
		# Tres franjas de polvo, horneadas juntas solo al entrar en la ronda.
		for row in 3:
			var puffs := ""
			var shine := ""
			for i in 76 - row * 3: # el frente baja en volutas pequeñas, no en un corte
				var front := clampf((75 - row * 3 - i) / 10.0, 0.0, 1.0)
				var r := rng.randf_range(24,40) * lerpf(.62,1.0,front)
				var at := Vector2(i*25+60-row*8, lerpf(222,66,pow(front,.72)) + row*37 + rng.randf_range(-11,11))
				puffs += '<circle cx="%d" cy="%d" r="%d"/><path stroke-width="0" d="M%d %dh52v200h-52z"/>' % [at.x,at.y,r,at.x-26,at.y]
				shine += '<circle cx="%d" cy="%d" r="%d"/>' % [at.x-r*.12,at.y-r*.16,r*.66]
			cloud += '<g fill="#6e3a34" stroke="#6e3a34" stroke-width="7">%s</g><g fill="%s">%s</g><g fill="%s">%s</g>' % [puffs,["#e9ab68","#d38a4a","#b96f42"][row],puffs,["#f3bd7c","#e09c58","#c9804d"][row],shine]
		var dust := sprite(raster(cloud,Rect2(-20,0,2000,232),1),Vector2(-770,96),2000,far)
		dust.modulate.a = .95
		create_tween().tween_property(dust,"position:x",560.0,49)
	_birds = sprite(piece("buitres",Vector2(124,48),'<path fill="#543742" d="M3 9L18 12L25 18L31 12L46 9L34 19L25 24L16 18ZM84 29L96 30L102 36L109 30L121 29L102 42Z"/>',1.5),Vector2.ZERO,116,far)
	_camel_art()
	far.add_child(_herd)
	_herd.draw.connect(_draw_herd)
	var hub := '<circle fill="#d9a35c" stroke-width="2.4" cx="%d" cy="%d" r="%.1f"/><circle fill="#6b3a35" stroke="none" cx="%d" cy="%d" r="%.1f"/>'
	_crank = sprite(piece("leva",Vector2(40,40),'<circle fill="#ad4e36" cx="20" cy="20" r="18"/><path fill="#e29a58" d="M5 22H35Q32 37 20 37T5 22Z"/>'+hub % [20,20,4.5,20,20,1.8],2.6),Vector2(_pump+47,164),40,near)
	_rod = sprite(piece("biela",Vector2(14,80),'<path fill="#dc8748" d="M3 6H11V74H3Z"/><path fill="#f3b273" stroke="none" d="M4.5 8H6.5V72H4.5Z"/>'+hub % [7,73,5.0,7,73,1.8],2.4),Vector2.ZERO,14,near)
	# La cara de la cabeza es un arco con centro en el eje: el cable cuelga siempre a plomo sobre el pozo.
	_cable = sprite(piece("cable",Vector2(10,60),'<path stroke-width="5.5" d="M5 0V60"/><path stroke="#e8d6b4" stroke-width="2.2" d="M5 0V60"/>'),Vector2(_pump-BEAM,0),10,near)
	_clamp = sprite(piece("mordaza",Vector2(20,12),'<path fill="#a34f39" d="M3 3H17V9H3Z"/><path fill="#f0a771" stroke="none" d="M4.5 4H15V5.5H4.5Z"/>',2.4),Vector2.ZERO,20,near)
	_beam = sprite(piece("balancín",Vector2(164,80),"""<path fill="#bd5b39" d="M30 34H146V47H30Z"/><path fill="#ffbc70" stroke="none" d="M34 35.5H120V39H34Z"/><path stroke="#71373b" stroke-width="1.8" d="M44 43H72M96 43H116"/>
<path fill="#8f4135" d="M21.7 13.1A66 66 0 0 0 21.7 66.9L33 60L42 47V32L34 19Z"/><path fill="#c9654a" stroke="none" d="M22 16A64 64 0 0 0 18 45L25 40L28 22Z"/><path stroke="#e8d6b4" stroke-width="1.8" d="M20.8 15A65.5 65.5 0 0 0 16.5 40"/>
<path fill="#eead62" d="M122 28H153L158 54H122Z"/><path fill="#ad573c" stroke="none" d="M124 46H147L152 32L156 52H124Z"/>"""+hub % [82,40,8.5,82,40,3.2]+hub % [129,40,4.5,129,40,1.6],2.7),Vector2(_pump,116),164,near)
	_hook = sprite(piece("gancho",Vector2(80,116),'<g transform="translate(40 112)">'+CACTUS+'</g>'),Vector2(_hook_x,197),54,near)
	_hook.offset.y = -54
	_weed = sprite(piece("matojo",Vector2(64,64),'<g fill="none" stroke="#84462e" stroke-width="4"><circle cx="32" cy="32" r="22"/><path d="M9 8L53 45L33 60L17 32L49 4M5 38L41 40L57 17L29 21L4 33M19 59L35 12L56 52M9 18L49 31L60 43"/></g>'),Vector2.ZERO,33,near)
	_hat = sprite(piece("sombrero",Vector2(60,34),"""<path fill="#e3b968" d="M3 22Q12 14 21 17Q22 4 27 6Q30 9 34 5Q39 5 40 17Q50 14 57 21Q46 31 30 31T3 22Z"/><path fill="#b9833f" stroke="none" d="M8 24Q30 32 53 22Q45 29 30 29T8 24Z"/>
<path fill="#c0473c" stroke-width="2" d="M20.5 14Q30 19 40 14L40.5 19Q30 23.5 20 19Z"/><path fill="#f9dd98" stroke="none" d="M24 13Q24 7 27 8L29 14ZM10 21Q15 17 20 19L18 22Z"/>""",2.7),Vector2.ZERO,38,near)
	for kind in 3:
		_agave_art.append(piece("agave%d" % kind,Vector2(160,110),'<g transform="translate(80 100)">'+_agave(kind)+'</g>'))
	_heap = piece("montículo",Vector2(64,32),_heap_svg(Vector2(32,8),1).replace("<path fill=\"#","<path stroke=\"none\" fill=\"#"))
	_foot = piece("labio",Vector2(52,16),'<g stroke="none" transform="translate(26 -188)">'+_lap(0,197,21)+'</g>')
	near.add_child(_garden)
	_garden.draw.connect(_draw_garden)
	motes(FxArt.tex("disco"),52,"""
	at=vec2(mod(r1*1560.+seconds*(32.+r2*25.),1560.)-200.,199.+r2*400.+7.*sin(seconds+i));
	size=2.+r2*3.; alpha=.48*abs(sin(seconds+i));
""",near,Color("ffe2aa"))



func move(_delta: float) -> void:
	var a := time*1.65
	_crank.rotation = a
	_beam.rotation = .235*sin(a)
	var pin := _crank.position + Vector2(11,0).rotated(a)
	var anchor := _beam.position + Vector2(47,0).rotated(_beam.rotation)
	_rod.position = (pin+anchor)*.5
	_rod.rotation = (pin-anchor).angle()-PI*.5
	_rod.scale.y = pin.distance_to(anchor)/66.0
	var hang := 146-BEAM*_beam.rotation # la cabeza recoge tanto cable como arco recorre
	_cable.position.y = (_beam.position.y+hang)*.5
	_cable.scale.y = _cable.scale.x*(hang-_beam.position.y)/60
	_clamp.position = Vector2(_pump-BEAM,hang)
	_birds.position = Vector2(576+155*cos(time*.4),36+13*sin(time*.8))
	_birds.rotation = .2*cos(time*.4)
	# El matojo se aplasta contra el cactus y sale despedido al ceder el brazo.
	var t := fposmod(time+13,26)
	var travel := minf(t,15) + maxf(t-17,0)
	var snag := beat(26,1.52,.52,1.9,.53)
	var squeeze := beat(26,2,.22,1.71,.23)
	var jump := beat(26,3.94,.39,.04,.48)
	_hook.rotation = .13*squeeze-.09*jump
	_weed.position = Vector2(_hook_x-32+(travel-15)*74+7*squeeze,185-4*absf(sin(travel*4))-24*snag-74*jump)
	_weed.rotation = travel*4.5
	_weed.scale.x = _weed.scale.y*(1-.37*squeeze)
	# El sombrero cambia de cabeza en cada topetazo: una vuelta se lo lleva el matojo y a la siguiente vuelve.
	var u := fposmod(time+13,52)
	var gone := smoothstep(16.95,17.4,u) if u < 26 else 1-smoothstep(42.95,43.5,u)
	var settle := beat(52,30.4,.12,.05,.7)*sin(time*16)
	var perch := _hook.position+Vector2(0,-65).rotated(_hook.rotation)
	_hat.position = perch.lerp(_weed.position+Vector2(0,-19+1.5*sin(time*8)),gone)-Vector2(0,26*sin(gone*PI))
	_hat.rotation = lerpf(-.12+_hook.rotation,.14*sin(time*5),gone)+.9*sin(gone*PI)+.22*settle
	# El último se para a husmear, el de delante alza la cabeza y él echa a correr hasta alcanzarlos.
	var lag := beat(24,1,3,.5,1.25)
	var lead := fposmod(_start+300+time*15,1970)-300
	for i in 3:
		_herd_x[i] = lead-i*122-(29*lag if i == 2 else 0.0)
	_herd.queue_redraw()
	_garden.queue_redraw()
