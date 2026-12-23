extends Biome
## El arrecife queda al aire entre dos mareas.

var _storm := false
var _tide := false
var _mirror := false
var _whale: Sprite2D
var _tail: Sprite2D
var _kelp: Array[Sprite2D] = []
var _jellies: Array[Sprite2D] = []


func chalk() -> Color:
	return Color("6a5238")


func back_svg() -> String:
	var weather := rng.randf() < .5
	_storm = turn == 1 and weather
	_tide = turn == 1 and not weather
	_mirror = rng.randf() < .5
	var colors := ["#82dbef", "#a4fff3", "#52B5C8", "#1D566B"]
	if _storm:
		colors = ["#46517b", "#709ad1", "#334579", "#172947"]
	elif _tide:
		colors = ["#ffba94", "#ffe4af", "#40a9ae", "#195368"]
	var s := """<defs><linearGradient id="sea" x2="0" y2="1"><stop stop-color="%s"/><stop offset=".32" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>
<path fill="%s" d="M-210 -120H1360V200H-210Z"/>""" % [colors[1], colors[2], colors[3], colors[0]]
	for i in 12:
		s += '<path transform="translate(%d %d)" fill="#fff5da" opacity=".55" d="M-95 0Q-75 -14 -45 -11Q-16 -57 16 -20Q48 -25 55 -7L108 0Z"/>' % [i*145-200, rng.randi_range(-65,32)]
	var top := 16 if _tide else 31
	var d := "M-220 %d" % top
	for i in 16:
		var amplitude := rng.randi_range(12,26)
		d += "q24 -%d 51 0t51 0" % amplitude
	s += '<path d="%sV210H-220Z" fill="url(#sea)"/>' % d
	for i in 45:
		s += '<path transform="translate(%d %d) scale(%.2f 1)" fill="#d2fff9" opacity=".13" d="M0 0H19L-28 165H-83Z"/>' % [rng.randi_range(-200,1450),top+12,rng.randf_range(.3,1.6)]
	s += '<path d="%s" stroke="#eafffb" stroke-width="7" fill="none"/>' % d
	for i in 16:
		s += '<g transform="translate(%d %d)"><path fill="#edfff9" d="M-9 4Q6 -16 21 -10Q33 -23 48 -8Q38 -10 38 -3L61 8Q34 -4 23 -4T-9 4"/><path fill="#c2fff5" opacity=".64" d="M-15 17Q18 -6 48 10T90 16Q70 29 44 16T-15 17"/><circle fill="white" cx="52" cy="-12" r="2"/></g>' % [i*102-220,top]
	for i in 42:
		s += '<path transform="translate(%d 184) scale(%.2f)" fill="#102f4a" opacity=".34" d="M-90 0L-50 -16H-32V-47H-24V-19H-13V-57H-2V-24L27 -30L44 -8L90 0Z"/>' % [rng.randi_range(-200,1352),rng.randf_range(.25,1.1)]
	return s


const REEF := """
<g id="shell"><path fill="#fff3cd" d="M-9 0Q-10 -5 -5 -4Q0 -8 5 -4Q11 -4 8 0L2 4H-3Z"/><path fill="none" stroke="#a58064" stroke-width="1.5" d="M-9 1L-3 5H3L9 1M-4 -3L-2 2M4 -3L2 2"/></g>
<g id="glint" fill="none" stroke="#90dadd" stroke-width="3"><path d="M-59 0Q-25 -8 2 -2T65 -5M-31 6H2"/></g>
<g id="wave" fill="none" stroke-width="2.4" stroke-linecap="round"><path stroke="#967e60" d="M-64 0Q-43 -6 -6 -1T63 -3M-34 7Q-16 5 7 9"/><path stroke="#fff1cd" d="M-48 2Q-34 0 -7 3T38 4"/></g>
<g id="stone"><path fill="#486975" stroke="#223949" stroke-width="4" d="M-36 0L-31 -15L-6 -26L20 -21L36 0Z"/><path fill="#87a39d" d="M-28 -14L-5 -23L17 -19L-4 -13Z"/></g>
<g id="fan" fill="none" stroke-linecap="round" ><path d="M0 0Q-7 -23 3 -54M-2 -18Q-28 -19 -24 -41M0 -29Q23 -28 20 -51M-22 -28L-35 -34M2 -38L-10 -48M17 -35L32 -44"/></g>
<g id="column" stroke="#354753" stroke-width="3" stroke-linejoin="round"><path fill="#cabd99" d="M-12 0V-78H12V0Z"/><path stroke="#928b78" d="M-6 -72V-17M1 -72V-17M8 -72V-17"/><path fill="#e1d5af" d="M-19 0V-9H-15V-15H15V-9H19V0ZM-18 -86H18V-79L12 -74H-12L-18 -79Z"/><path fill="none" stroke-width="2" d="M-12 -45L-3 -38L-7 -31L1 -28"/></g>
<g id="chest" stroke="#402c36" stroke-width="4"><path fill="#af5635" d="M-32 0V-35Q-32 -49 -20 -49H20Q32 -49 32 -35V0Z"/><path fill="#ffcc5e" d="M-25 0V-48H-17V0ZM17 0V-48H25V0ZM-32 -29H32V-22H-32Z"/><path fill="#ffe484" d="M-7 -30H7V-15H-7Z"/></g>
"""

func land_svg() -> String:
	var s := """<defs>%s<linearGradient id="sand" x2="0" y2="1"><stop stop-color="#ebdab2"/><stop offset="1" stop-color="#b89f78"/></linearGradient></defs>
<path fill="url(#sand)" d="M-210 177H1360V770H-210Z"/>
<path fill="#79baba" d="M-210 169Q120 181 500 170T1360 173V193Q900 183 640 192T-210 190Z"/>
<path fill="#fff2cf" opacity=".2" d="M-210 278Q100 295 520 274T1360 267V290Q720 283 310 308T-210 299ZM-210 473Q120 489 600 455T1360 467V512Q1020 472 510 500T-210 513Z"/>""" % REEF
	s += '<g opacity=".32">' + strew(["wave"],66,210,599) + strew(["shell"],52,211,595,.86) + '</g>'
	s += '<g transform="translate(1152 0) scale(-1 1)">' if _mirror else '<g>'
	s += """<g transform="translate(213 184) rotate(-10)" stroke="#332d39" stroke-width="3" stroke-linejoin="round">
<path fill="none" d="M-84 -39Q-29 -48 1 -99Q36 -54 93 -41M-48 -35L-45 -77L-33 -35M-71 -26L0 -97L45 -26"/>
<path fill="#845346" d="M-4 -25V-106H2V-25ZM-48 -33V-80H-43V-33ZM-43 -76H45V-71H-43Z"/>
<path fill="#e6c496" d="M-39 -70H39Q22 -55 35 -40L21 -44L17 -37L4 -43L-5 -38L-15 -46L-27 -40Q-38 -53 -39 -70Z"/>
<path fill="#f28c6b" d="M0 -105Q15 -113 31 -103L21 -99L30 -94L0 -95Z"/>
<path fill="#9d6047" d="M-93 -49H-54V-34H20L31 -20L35 -36L56 -31L99 -49L72 -6L22 4H-57Z"/>
<path fill="#613e3e" d="M-81 -31Q-43 -10 85 -30L72 -6Q12 10 -57 -1Z"/>
<path fill="none" stroke="#e8aa66" d="M-82 -35Q-24 -12 83 -34"/>
<g fill="#eeba69"><circle cx="-49" cy="-17" r="5"/><circle cx="-25" cy="-14" r="5"/><circle cy="-13" r="5"/><circle cx="25" cy="-14" r="5"/><circle cx="50" cy="-16" r="5"/></g></g>
<g transform="translate(355 158) rotate(23)" fill="none" stroke="#273444" stroke-width="6" stroke-linecap="round"><circle cy="-21" r="6"/><path d="M0 -14V29M-14 -7H14M-23 9Q-19 26 0 29Q20 25 23 9M-29 17L-23 8L-15 16M16 16L23 8L28 17"/></g>
<use xlink:href="#column" x="898" y="185"/><use xlink:href="#column" x="958" y="185"/>
<path fill="#dac7a1" stroke="#354753" stroke-width="3" d="M870 99V90L928 71L986 90V99ZM890 91H965L929 80Z"/>
<use xlink:href="#column" transform="translate(1012 185) rotate(14) scale(.8)"/>
<use xlink:href="#column" transform="translate(849 185) scale(.7 .49)"/></g>"""
	s += '<path fill="#235163" opacity=".24" d="M-210 184H1360V195Q740 202 124 196H-210Z"/>'
	s += strew(["stone"],75,182,201,1.16)
	for x in [98,420,754,1060]:
		s += stand("chest",x+rng.randf_range(-32,32),198,1.13)
	for i in 30:
		var x := rng.randf_range(-190,1340)
		var k := rng.randf_range(.55,1.4)
		s += stand("fan",x,194,k,false,'stroke="#713f50" stroke-width="15"')
		s += stand("fan",x,194,k,false,'stroke="%s" stroke-width="9"' % ["#f28c6b","#ffbd77","#e36565"][i%3])
	if _tide:
		s += '<path fill="#58bebe" stroke="#e5fffa" stroke-width="4" d="M-210 195Q130 204 390 196T850 198T1360 193V204Q900 196 480 204T-210 204Z"/>'
	for i in 13:
		s += '<g transform="translate(%d %d) scale(%.2f 1)"><path fill="#78b8b2" stroke="#f8efd2" stroke-width="3" d="M-52 0Q-42 -6 -12 -6T39 -3Q75 3 19 6Q6 10 -16 5T-52 0"/><path stroke="#cffff5" stroke-width="2" d="M-28 -2H9M16 2H32"/></g>' % [i*125-185+rng.randi_range(-30,30),rng.randi_range(608,630),rng.randf_range(.35,1.3)]
	s += '<path fill="#fffdf0" opacity=".8" d="M-210 642Q30 608 199 633T623 628T992 634T1360 618V692H-210Z"/>'
	var surf := "M-220 629" if _tide else "M-220 636"
	for i in 12:
		surf += "q30 -21 68 -5t68 5"
	s += '<path fill="#4297aa" stroke="#f8fff2" stroke-width="10" d="%sV770H-220Z"/><path transform="translate(0 17)" fill="#2a7a91" stroke="#83ded9" stroke-width="6" d="%sV770H-220Z"/>' % [surf,surf]
	return s + '<g opacity=".43" stroke="#92e7e2">' + strew(["glint"],27,680,756) + '</g>'


func build() -> void:
	_whale = sprite(piece("rorcual",Vector2(360,128),"""
<g stroke="#123951" stroke-width="4">
<path fill="#20516a" d="M5 55C4 18 105 -4 196 29Q238 45 255 27L252 42Q301 62 350 41L354 56Q299 82 247 80C154 123 9 116 5 55Z"/>
<path fill="#589396" d="M7 56Q63 91 172 75Q215 76 251 69C164 116 14 120 7 56Z"/>
<path stroke-width="2" fill="none" d="M23 66Q57 102 151 97M42 72Q69 94 157 93M76 78Q103 90 166 87"/>
<path fill="#173e58" d="M158 67Q178 102 244 117Q230 94 201 78L179 67"/>
<circle fill="#a5dedd" cx="127" cy="64" r="6"/><circle cx="128" cy="64" r="2"/>
<path stroke="none" fill="#488399" d="M18 40Q62 -4 186 30Q87 13 18 40M181 38L192 36L187 42ZM206 45L222 43L216 48ZM163 31L171 31L169 35Z"/>
</g>""",4),Vector2.ZERO,318,far)
	_tail = sprite(piece("aleta",Vector2(112,92),'<path stroke="#123951" fill="#20516a" d="M4 39Q32 37 41 23Q59 1 101 7Q76 14 68 42Q100 61 107 85Q80 70 56 70Q43 69 34 55L4 54"/><path stroke="none" fill="#488399" d="M31 38Q62 4 87 10Q64 18 58 26Z"/>',4),Vector2.ZERO,91,far)
	_tail.offset.x = 48
	var fish := piece("banco",Vector2(44,44),'<path stroke="none" fill="#123d56" d="M2 22Q14 8 31 20L42 14L40 29L31 24Q14 36 2 22"/>')
	motes(fish,32,"""
	float a = seconds*.44+i*.26;
	at = vec2((i<16.?318.:829.) + 92.*sin(a)+r1*42., 103.+26.*cos(a)+r2*25.);
	turn = atan(-26.*sin(a),92.*cos(a))+3.14159;
	size = 10.+r1*11.;
""",far)
	motes(piece("pompa",Vector2(32,32),'<circle cx="16" cy="16" r="13" stroke="#d4ffff"/><circle cx="11" cy="10" r="3" stroke="none" fill="white"/>',2),52,"""
	float h=fract(seconds*(.11+.08*r1)+r2);
	at=vec2(-200.+1552.*r1+6.*sin(i+seconds),189.-h*169.);
	size=3.+r2*7.;
	alpha=.68*sin(3.14159*h);
""",far)
	motes(FxArt.tex("disco"),6,"""
	float f=fract(seconds*.65+r1);
	at=vec2(34.+i*211.+f*26.,30.-76.*f*(1.-f));
	size=3.+3.*r1;
	alpha=sin(f*3.14159);
""",far,Color("efffff"))
	var weed := piece("laminaria",Vector2(60,86),'<path stroke="#22515b" fill="#42977b" d="M24 84Q20 46 7 28Q24 35 27 58Q19 27 32 4Q40 26 33 60Q43 28 54 28L37 84Z"/>',4)
	for x in [80,297,490,698,820,1090]:
		var blade := sprite(weed,Vector2(x,198),rng.randf_range(24,36),near)
		blade.offset.y = -41
		_kelp.append(blade)
	if _storm:
		var jelly := piece("medusa",Vector2(100,100),'<g stroke="#c9fcff" stroke-width="3"><circle stroke="none" cx="50" cy="44" r="43" fill="#70edff" opacity=".19"/><path d="M37 50Q28 64 37 72T33 91M51 50Q59 64 50 81M64 50Q56 67 68 76"/><path fill="#ad91ff" d="M21 51C21 5 79 5 79 51Q68 57 59 51Q49 59 40 51Q31 57 21 51Z"/><path d="M32 39Q36 28 45 28"/></g>')
		for i in 3:
			_jellies.append(sprite(jelly,Vector2.ZERO,60+i*12,far))


func move(_delta: float) -> void:
	_whale.position = Vector2(543+76*sin(time*.18),95+6*sin(time*.72))
	_whale.rotation = .045*cos(time*.72)
	_tail.position = _whale.position + Vector2(147,-13).rotated(_whale.rotation)
	_tail.rotation = .22*sin(time*1.3)
	for b in _kelp:
		b.rotation = .18*sin(time*1.6+b.position.x)
	for i in _jellies.size():
		_jellies[i].position = Vector2(float([80,330,1110][i])+18*sin(time*.3+i),85+13*cos(time*.8+i))
		_jellies[i].scale.y = _jellies[i].scale.x*(1+.14*sin(time*1.6+i))
