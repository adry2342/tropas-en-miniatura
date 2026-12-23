extends Biome

var _pump := 0.0
var _start := 0.0
var _beam: Sprite2D
var _weed: Sprite2D
var _birds: Array[Sprite2D] = []
var _herd: Array[Sprite2D] = []
var _storm := false


func chalk() -> Color:
	return Color("714348")


func back_svg() -> String:
	_storm = rng.randf() < .5 and turn == 1
	_pump = rng.randf_range(145,234)
	if rng.randf() < .5:
		_pump = 1152 - _pump
	_start = rng.randf_range(590,695)
	var sky := ["#67b7d1","#ffe1aa"]
	if turn:
		sky = ["#a66f58","#ffc477"] if _storm else ["#382d69","#b76b96"]
	var s := """<defs>
<linearGradient id="sky" x2="0" y2="1"><stop stop-color="%s"/><stop offset=".58" stop-color="%s"/><stop offset="1" stop-color="#ffb562"/></linearGradient>
<linearGradient id="haze" x2="0" y2="1"><stop stop-color="#ffdda5" stop-opacity="0"/><stop offset="1" stop-color="#ffdda5" stop-opacity=".5"/></linearGradient>
<g id="mesa"><path d="M-128 0L-83 -29L-79 -50L-60 -55L-53 -95L-42 -101H31L44 -94L49 -66L65 -63L72 -25L114 0Z"/>
<path fill="#632e43" opacity=".31" d="M16 -100L42 -94L49 -66L65 -63L72 -25L114 0H-16L20 -35L5 -32L12 -78L-11 -79Z"/>
<path fill="#ffcc8b" opacity=".48" d="M-53 -94L-42 -100H31L38 -95L-36 -91L-55 -78ZM-78 -48L-60 -54L4 -48L-72 -44L-80 -38ZM-48 -69H-11L-48 -65Z"/></g></defs>
<path fill="url(#sky)" d="M-200 -110H1352V200H-200Z"/>""" % sky
	if turn and not _storm:
		for i in 77:
			s += '<circle fill="#fff4c9" cx="%d" cy="%d" r="%.1f"/>' % [rng.randi_range(-200,1352),rng.randi_range(-110,64),rng.randf_range(.6,1.5)]
	var sun := rng.randf_range(420,730)
	for r in [96,72,48]:
		s += '<circle fill="#fff4ac" cx="%d" cy="%d" r="%d" opacity="%.2f"/>' % [sun,96 if turn else 57,r,.94 if r==48 else .16]
	for row in 2:
		for i in 10:
			s += '<use xlink:href="#mesa" fill="%s" transform="translate(%d %d) scale(%.2f %.2f)"/>' % [(["#bf7782","#8f5063"] if turn else ["#e3ab86","#c37358"])[row],i*190-250+rng.randi_range(-68,68),146+row*20,rng.randf_range(.8,1.6),rng.randf_range(.32,1.05)]
	s += """<path fill="#f2b872" d="M-200 130Q180 159 480 132T1000 142T1352 131V210H-200Z"/>
<path fill="url(#haze)" d="M-200 110H1352V154H-200Z"/>
<g transform="translate(%d 170)" fill="%s">
<path d="M-190 0L-145 -29L-133 -70L-106 -79L-90 -121L-59 -130L38 -126L75 -112L88 -77L118 -62L129 -28L172 0H44L66 -34L53 -70L20 -88L-21 -87L-54 -64L-66 -28L-43 0Z"/>
<path fill="#703b47" opacity=".65" d="M-105 0L-79 -37L-77 -67L-33 -96L20 -88L-21 -87L-54 -64L-66 -28L-43 0ZM38 -126L75 -112L88 -77L118 -62L129 -28L172 0H93L105 -34L77 -43L69 -93Z"/>
<path fill="#f2b872" d="M-90 -121L-59 -130L38 -126L65 -115L-47 -120L-96 -106ZM-133 -70L-106 -79L-80 -76L-129 -63ZM64 -73L110 -64L71 -63Z"/></g>
<path fill="%s" d="M-200 164Q44 127 308 153T780 153T1352 160V210H-200Z"/>""" % [1152-_pump,"#9c5e49" if not turn else "#804459","#d99259" if not turn else "#bc705c"]
	return s


func land_svg() -> String:
	var s := """<defs>
<linearGradient id="sand" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>
<g id="wave"><path fill="#ac6651" d="M-74 0Q-26 -13 28 -4T99 -5Q70 5 26 -1T-74 0ZM-40 5Q-10 -1 21 5Q-10 2 -40 5Z"/></g>
<g id="crack"><path fill="#995941" d="M-57 -2L-15 -1L4 -10L31 -9L10 -7L0 0L36 8L9 6L-8 2L-31 13L-16 2Z"/></g>
<g id="grit"><path fill="#ad6b53" d="M-9 0L-3 -4L8 0ZM10 3L15 0L19 3Z"/><path fill="#fff2bf" d="M-10 2L0 0L8 2Z"/></g>
<g id="cactus" stroke="#432e37" stroke-width="3.5" stroke-linejoin="round"><path fill="#6e8f7b" d="M-9 0V-29Q-33 -28 -33 -48V-64Q-26 -74 -20 -64V-50Q-20 -42 -9 -43V-87Q0 -102 9 -87V-60Q20 -60 20 -69V-77Q26 -86 32 -77V-68Q32 -46 9 -45V0Z"/>
<path fill="none" stroke="#bace8a" stroke-width="3" d="M-3 -84V-9M-27 -62V-46M25 -74V-65"/>
<path fill="#e26548" d="M-5 -92Q-15 -101 -6 -104L0 -100Q12 -110 5 -92Z"/></g>
<g id="agave" stroke="#483a3a" stroke-width="2.5" stroke-linejoin="round"><path fill="#64806b" d="M-18 0L-34 -21L-12 -13L-18 -38L-3 -18L5 -47L10 -19L26 -34L17 -10L33 -16L20 0Z"/><path fill="#9da567" d="M-15 0L-21 -12L-5 -6L0 -23L6 -6L21 -15L15 0Z"/></g>
<g id="stone" stroke="#683e3a" stroke-width="3" stroke-linejoin="round"><path fill="#a75b47" d="M-63 40L-58 -5L-29 -29L21 -32L49 -16L65 40Z"/><path fill="#d78a58" d="M-58 -5L-29 -29L21 -32L49 -16L13 -12L-7 -4Z"/><path fill="#733d3d" stroke="none" d="M-5 -2L15 -10L9 9L55 7L61 37H-10Z"/></g>
</defs>
<path fill="url(#sand)" d="M-200 173Q112 192 430 177T970 179T1352 171V760H-200Z"/>
<path fill="#ffdca7" opacity=".45" d="M-200 185Q140 160 440 189T1000 189T1352 186V203Q770 220 450 198T-200 210Z"/>
<path fill="#c98b6b" opacity=".18" d="M-200 354Q142 264 620 312T1352 287Q980 386 534 335T-200 354ZM-200 514Q250 472 670 491T1352 421V490Q990 543 515 510T-200 550Z"/>""" % (["#f5cda9","#dd9a78"] if not turn else ["#e8ae93","#bf827a"])
	s += strew(["wave"],51,207,585,1,'opacity=".32"') + strew(["crack"],25,224,586,.88,'opacity=".26"') + strew(["grit"],100,196,598,1,'opacity=".42"')
	for x in [-95,44,247 if _pump>576 else 350,875 if _pump<576 else 775,1080,1250]:
		s += stand("cactus",x,197,rng.randf_range(1.05,1.65),rng.randf()<.5)
		s += stand("cactus",x+27,199,.8)
	s += """<g transform="translate(%d 192)" stroke="#432b34" stroke-width="3.5" stroke-linejoin="round">
<path fill="#9c5e49" d="M-30 0L-5 -73H5L30 0H19L0 -52L-19 0Z"/>
<path fill="none" d="M-18 -12L13 -30M18 -12L-13 -30M-59 -10V-69M-64 -51H-54"/>
<path fill="#6c4541" d="M-69 -9H65V0H-69ZM27 -9V-33H55V-9Z"/><circle fill="#bf6443" cx="42" cy="-25" r="13"/><circle fill="#edb968" cx="42" cy="-25" r="5"/></g>
<path fill="#9c5e49" d="M-200 596Q260 570 580 595T1352 587V760H-200Z"/>""" % _pump
	for row in 3:
		for i in 7:
			s += stand("agave",i*232-155+rng.randi_range(-40,40),600+row*58,rng.randf_range(.72,1.02))
		for i in 19:
			s += stand("stone",i*92-235+rng.randi_range(-10,10),625+row*58+rng.randi_range(-12,23),rng.randf_range(.92,1.3),rng.randf()<.5)
	return s


func build() -> void:
	if _storm:
		var cloud := ""
		# Tres franjas de polvo, horneadas juntas solo al entrar en la ronda.
		for row in 3:
			var puffs := ""
			var shine := ""
			for i in 74 - row * 3: # el frente baja en volutas pequeñas, no en un corte
				var front := clampf((74 - row * 3 - i) / 9.0, 0.0, 1.0)
				var r := rng.randf_range(24,40) * lerpf(.62,1.0,front)
				var at := Vector2(i*25+60-row*8, lerpf(205,66,sqrt(front)) + row*37 + rng.randf_range(-11,11))
				puffs += '<circle cx="%d" cy="%d" r="%d"/><path stroke-width="0" d="M%d %dh52v200h-52z"/>' % [at.x,at.y,r,at.x-26,at.y]
				shine += '<circle cx="%d" cy="%d" r="%d"/>' % [at.x-r*.12,at.y-r*.16,r*.66]
			cloud += '<g fill="#6e3a34" stroke="#6e3a34" stroke-width="7">%s</g><g fill="%s">%s</g><g fill="%s">%s</g>' % [puffs,["#e9ab68","#d38a4a","#b96f42"][row],puffs,["#f3bd7c","#e09c58","#c9804d"][row],shine]
		var dust := sprite(_bake(cloud,Rect2(-20,0,2000,199),1),Vector2(-770,78),2000,far)
		dust.modulate.a = .95
		create_tween().tween_property(dust,"position:x",560.0,49)
	var camel := """<path fill="#d59a53" d="M7 56L13 34L24 30Q37 -4 54 28Q63 43 70 14L67 5L77 10Q91 8 95 20Q95 27 80 23Q75 57 53 53H21L16 43Z"/>
<path fill="#f9ce87" stroke="none" d="M61 49Q77 40 79 21L92 22L82 18L77 19Q71 42 61 49Z"/>
<circle cx="80" cy="15" r="1.5"/><path fill="%s" d="M22 28L55 27L54 46H21Z"/><path fill="#ffd473" d="M31 36L38 30L45 36L38 43Z"/><path fill="#82523d" d="M19 18H56V28H19Z"/><path d="M26 18V28M49 18V28"/>"""
	var legs := piece("patasDuna",Vector2(70,40),'<path fill="#b57744" d="M9 2H19L14 17L10 30L17 36H4L6 17ZM46 2H56L59 20L57 30L65 36H51L52 22Z"/>',3)
	for i in 3:
		var rug: String = ["#ba4339","#328688","#675789"][(i+rng.randi_range(0,1))%3]
		var body := sprite(piece("camello"+rug,Vector2(100,60),camel % rug,3),Vector2.ZERO,97,far)
		for j in 2:
			var feet := sprite(legs,Vector2(-9+j*5,16),69,body)
			feet.offset.y = 18
			feet.show_behind_parent = true
			if not j:
				feet.modulate = Color("ac8291")
		var shade := sprite(FxArt.tex("disco"),Vector2(-7,50),74,body)
		shade.scale.y *= .1
		shade.modulate = Color("7b3e374f")
		shade.show_behind_parent = true
		_herd.append(body)
	_beam = sprite(piece("bomba",Vector2(154,58),"""<path fill="#b85c3d" d="M14 23H139V35H14Z"/><path fill="#873f34" d="M24 4Q-4 18 10 54L29 44L21 25Z"/><path fill="#eead62" d="M118 19H148V39H118Z"/><circle cx="77" cy="29" r="8" fill="#d99857"/>""",3),Vector2(_pump,120),154,near)
	var bird := piece("buitre",Vector2(80,35),'<path fill="#543742" d="M4 5L29 9L40 19L50 9L76 5L67 14L70 17L53 17L40 29L27 17L10 17L13 13Z"/>',2)
	for i in 2:
		_birds.append(sprite(bird,Vector2.ZERO,31+i*9,far))
	_weed = sprite(piece("matojo",Vector2(64,64),'<g fill="none" stroke="#84462e" stroke-width="4"><circle cx="32" cy="32" r="22"/><path d="M9 8L53 45L33 60L17 32L49 4M5 38L41 40L57 17L29 21L4 33M19 59L35 12L56 52M9 18L49 31L60 43"/></g>'),Vector2.ZERO,36,near)
	motes(FxArt.tex("disco"),52,"""
	at=vec2(mod(r1*1560.+seconds*(32.+r2*25.),1560.)-200.,199.+r2*400.+7.*sin(seconds+i));
	size=2.+r2*3.; alpha=.48*abs(sin(seconds+i));
""",near,Color("ffe2aa"))


func move(_delta: float) -> void:
	_beam.rotation = .26*sin(time*1.65)
	_weed.position = Vector2(fposmod(time*57+620,1600)-220,188-6*abs(sin(time*4)))
	_weed.rotation = time*3.7
	for i in _birds.size():
		var a := time*.49+i*2.7
		_birds[i].position = Vector2(576+170*cos(a),40+19*sin(a))
		_birds[i].rotation = .31*cos(a)
	for i in _herd.size():
		var body := _herd[i]
		var phase := time*3.1+i*2
		body.position = Vector2(fposmod(_start+300+time*15,1970)-300-i*112,115+abs(sin(phase))*2)
		for j in 2:
			body.get_child(j).skew = sin(phase)*(.28 if j else -.28)
