extends RefCounted
## Ilustraciones vectoriales originales. Cada textura se rasteriza una vez.
static var cache := {}
const ART := {
	"pistola": [232,154, """<path stroke-width="30" d="M112 76Q113 104 130 104Q148 104 149 76"/><path stroke="#59617f" stroke-width="9" d="M112 76Q113 104 130 104Q148 104 149 76"/><path stroke-width="9" d="M129 76Q133 86 126 93"/><path fill="#b8603a" d="M36 60H106L85 141H23Z"/><path fill="#59617f" d="M26 52H198V77H26Z"/><path fill="#ffc440" d="M206 32H225V53H206Z"/><path fill="#59617f" d="M6 22L22 17V40L12 42Z"/><path fill="#59617f" d="M24 18V7H42V18ZM184 18V6H201V18Z"/><path fill="#bcc7dc" d="M17 27L27 16H203L212 25V60H17Z"/><path fill="#f3f7fc" stroke="none" d="M31 23H200V32H25Z"/>"""],
	"cuchillo": [250,116, """<rect x="9" y="41" width="115" height="41" rx="17" fill="#98384c"/><path fill="#a2e8fa" d="M114 32L238 15Q211 85 115 83Z"/><path fill="#fff" stroke="none" d="M127 63L223 29Q199 75 127 77Z"/><path d="M111 14V99" stroke="#291d31" stroke-width="25"/><path d="M111 15V98" stroke="#ffc344" stroke-width="12"/>"""],
	"subfusil": [350,188, """<path fill="#453954" d="M15 43H110V82L17 111ZM102 70H165L139 156H93Z"/><rect x="79" y="22" width="250" height="70" rx="19" fill="#24b8bc"/><path fill="#92fff1" stroke="none" d="M102 32H298V47H102Z"/><path d="M176 68H206M240 67L254 45M273 67L287 45M315 30V85"/>"""],
	"fusil_asalto": [497,216, """<path fill="#b76339" d="M11 70L134 49H230V110H87L16 146Z"/><path fill="#394666" d="M147 105L169 47H419V63H479V97H415L355 120H209L193 167H143L163 112Z"/><path fill="#ff8546" d="M290 46H416V102H285Z"/><path stroke="#ffda91" d="M305 62H395M38 85L106 73"/><path d="M318 99L329 79M357 99L368 79M457 60V98"/><path stroke="#acdfeb" d="M180 63H245"/>"""],
	"escopeta": [518,194, """<path fill="#b74d31" d="M13 44L162 17H271V93H203L180 158H133L145 87L18 132Z"/><rect x="207" y="14" width="292" height="65" rx="14" fill="#555369"/><path stroke="#e1dcda" d="M233 31H479"/><rect x="290" y="57" width="151" height="60" rx="21" fill="#ed9043"/><path d="M329 66V106M364 66V106M400 66V106M474 19V73"/><path stroke="#ffbf6a" d="M36 63L116 48"/>"""],
	"rifle_francotirador": [588,204, """<path fill="#44507a" d="M12 74L157 60H394L412 81H567V111H396L353 135H235L208 180H153L175 114H117L70 150H14Z"/><path fill="#89cde9" d="M22 89L112 78L54 124H23ZM177 69H373L348 97H167Z"/><rect x="196" y="20" width="150" height="45" rx="16" fill="#485067"/><circle cx="340" cy="43" r="34" fill="#4dddfa"/><path stroke="#e8ffff" d="M325 42L341 29M420 92H516"/><path d="M540 76V117"/>"""],
	"ametralladora": [573,233, """<path fill="#424258" d="M12 47H452V62H552V119H434L377 142H222L190 192H146V122H100L13 147Z"/><rect x="126" y="27" width="263" height="98" rx="16" fill="#7a9055"/><path fill="#25263a" stroke-width="9" d="M243 44H325V122H243Z"/><path d="M431 65V116M515 65V116"/><path stroke="#c8dd77" d="M148 49H359"/>"""],
	"lanzagranadas": [475,222, """<path fill="#403855" d="M11 67L141 38H424V117H209L183 183H136L150 113H93L13 147Z"/><rect x="311" y="24" width="142" height="107" rx="23" fill="#ad78e1"/><path stroke="#efd0ff" d="M336 43H423"/><path d="M411 28V125"/><circle cx="266" cy="129" r="79" fill="#7655a5"/><circle cx="266" cy="129" r="45" fill="#f9b944"/><path fill="#fff4b7" stroke="none" d="M266 91L277 119L306 129L277 140L266 167L255 140L227 129L255 119Z"/>"""],
	"bazuca": [590,220, """
<path fill="#494260" d="M173 113H374L352 190H306L300 149H261L235 207H178L197 150H173Z"/>
<path fill="#39344f" d="M18 37L126 60V138L18 163Q4 100 18 37Z"/>
<path fill="#ffb332" d="M18 36L58 44V155L18 164Q3 100 18 36Z"/>
<path fill="#494260" d="M341 48V11H410L430 48Z"/>
<path stroke="#87edff" d="M371 26H398"/>
<path fill="#629648" d="M97 52L493 39V158L97 143Q72 100 97 52Z"/>
<path fill="#365047" stroke="none" d="M104 116L480 120V150L104 136Z"/>
<path stroke="#c8ee80" stroke-width="16" d="M119 74L452 63"/>
<path fill="#494260" d="M130 48H168V148H130ZM383 41H422V155H383Z"/>
<path fill="#fff3b1" transform="translate(-40,-8)" stroke="none" d="M250 77L258 93L278 95L263 108L267 127L250 117L233 127L237 108L222 95L242 93Z"/>
<path fill="#ef8830" d="M464 28L536 18V182L464 171Q429 98 464 28Z"/>
<path stroke="#ffe879" stroke-width="17" d="M473 53L522 45"/>
<ellipse cx="535" cy="100" rx="45" ry="82" fill="#ffc740"/>
<ellipse cx="541" cy="100" rx="24" ry="56" fill="#292338"/>
<path stroke="#ff6944" stroke-width="11" d="M539 71Q526 101 539 130"/>
"""]
}

## Cargadores en las coordenadas de su arma: [ventana, dibujo, delante]. El arma completa los lleva
## puestos y texture(id, true) la dibuja sin él, para sacarlo entero al recargar.
const MAGAZINE := {
	"pistola": [Rect2(18, 44, 88, 106), """<path fill="#8288ab" d="M50 54H92L77 141H31Z"/><path stroke-width="8" stroke="#dfe6f5" d="M58 66L49 116"/><path stroke-width="7" d="M74 78L69 82M71 95L66 99M68 112L63 116"/>""", false],
	"subfusil": [Rect2(174, 56, 94, 128), """<path fill="#453954" d="M184 66H232L256 172H201Z"/><path stroke-width="8" d="M200 148L245 145"/><path stroke-width="8" stroke="#978394" d="M209 92L219 136"/>""", false],
	"fusil_asalto": [Rect2(212, 78, 110, 136), """<path fill="#394666" d="M224 90H282L310 186L249 202Z"/><path stroke-width="8" d="M245 172L300 158"/><path stroke-width="8" stroke="#7485a2" d="M242 116L252 154"/>""", false],
	"ametralladora": [Rect2(206, 90, 142, 132), """<path fill="#ebb733" d="M216 100H338V212H216Z"/><path fill="#c47a28" stroke="none" d="M223 192L331 186V205H223Z"/><path stroke="#fff094" d="M237 120H316"/><path d="M241 150V181M278 150V181M315 150V181"/>""", true],
}

## Piezas sueltas: [ancho, alto, dibujo]. Los cartuchos apuntan a la derecha.
const PARTS := {
	"bala": [74, 26, """<g stroke-width="7"><path fill="#f0b23c" d="M5 5H46L53 8V18L46 21H5Z"/><path fill="#d8683a" d="M52 8Q66 8 70 13Q66 18 52 18Z"/><path stroke="#fff0a8" stroke-width="4" d="M12 10H42"/></g>"""],
	"vaina": [56, 26, """<g stroke-width="5"><path fill="#ffc646" d="M4 4H45L52 7V19L45 22H4Z"/><path stroke="#fff6c4" stroke-width="5" d="M15 10H42"/><path stroke-width="3" d="M12 5V21"/></g>"""],
	"cartucho": [86, 46, """<g stroke-width="9"><path fill="#e8432f" d="M26 6H79V40H26Z"/><path fill="#f3bf3f" d="M6 6H28V40H6Z"/><path stroke="#ff9a80" stroke-width="6" d="M37 15H70"/></g>"""],
	"vaina_40": [66, 60, """<g stroke-width="9"><path fill="#ffc94f" d="M7 7H50V53H7Z"/><ellipse cx="50" cy="30" rx="10" ry="23" fill="#39263f"/><path stroke="#fff4b7" stroke-width="6" d="M17 18H36"/><path stroke-width="5" d="M15 9V51"/></g>"""],
	"cohete": [178, 84, """<g stroke-width="10"><path fill="#e45b31" d="M34 26L8 7V32ZM34 58L8 77V52Z"/><path fill="#eae4cd" d="M28 20H120V64H28Z"/><path fill="#e45b31" d="M118 20Q154 24 171 42Q154 60 118 64Z"/><path fill="#ffc740" stroke-width="8" d="M62 20H80V64H62Z"/><path stroke="#fff" stroke-width="7" d="M90 32H110"/></g>"""],
}

# Segunda pasada en el lienzo original.
const FINISH := {
	"pistola": """
<path stroke="none" fill="#8a96b4" d="M24 47H206V54H24ZM112 65H192V71H112Z"/>
<path stroke-width="8" d="M36 35V50M50 35V50M64 35V50"/>
<path stroke-width="7" fill="#3a3850" d="M106 30H140V42H106Z"/>
<path stroke="none" fill="#8b4029" d="M84 84H93L80 135H66Z"/>
<path stroke="#e79a63" stroke-width="7" d="M47 80L35 126"/>
<circle cx="62" cy="108" r="5" fill="#ffc440" stroke-width="5"/>""",
	"cuchillo": """
<path fill="#61243c" stroke="none" d="M19 63H98V76H31Z"/>
<path stroke-width="7" d="M29 70L47 50M52 70L70 50M75 70L92 50"/>
<path stroke-width="7" stroke="#347daf" d="M133 48L180 39"/>
<path stroke-width="6" stroke="#fff9d6" d="M110 19V41M179 54L199 45"/>""",
	"subfusil": """
<path fill="#387281" stroke="none" d="M86 63H147L162 86H97Q86 85 86 63ZM209 82H307L303 71H294L297 77Z"/>
<path stroke-width="8" d="M116 25V12H142L152 24M122 59H139"/>
<path stroke-width="8" stroke="#978394" d="M31 58H73"/>
<circle cx="103" cy="62" r="6" stroke="none" fill="#edfff8"/>""",
	"fusil_asalto": """
<path d="M26 112L104 91L140 92L135 104H84L22 135ZM296 91L316 95L327 74H300Z" fill="#843d2d" stroke="none"/>
<path stroke-width="8" d="M206 46V30H263L280 46M398 47V30H414V54M175 89H208"/>
<path stroke-width="8" stroke="#7485a2" d="M235 89H264M427 73H442"/>
<circle cx="260" cy="60" r="5" stroke="none" fill="#fff2b0"/>""",
	"escopeta": """
<path d="M24 99L122 72L191 66V83H143L24 121ZM305 92H424L416 108H309Z" fill="#6a3034" opacity=".8" stroke="none"/>
<path stroke-width="8" d="M139 50L184 44M235 53H268M451 19V7H473V17"/>
<path stroke-width="7" stroke="#ffe597" d="M305 77L319 76M345 74V83M379 74V83"/>
<circle cx="148" cy="31" r="6" stroke="none" fill="#ffda91"/>""",
	"rifle_francotirador": """
<path stroke-width="8" d="M247 20V10H266V17M225 25V61M199 108H262M314 112H344M25 133H65"/>
<path stroke-width="8" stroke="#8da7c3" d="M245 35H291M433 104H494"/>
<path stroke="none" fill="#20628b" d="M319 55Q345 57 363 34Q367 69 337 71Z"/>
<circle cx="348" cy="44" r="4" fill="#f3ffff" stroke="none"/>""",
	"ametralladora": """
<path fill="#435d48" stroke="none" d="M139 87H199L211 116H137ZM353 116L349 88H381V110Z"/>
<path stroke-width="8" d="M174 75H205M345 78H355M213 28V12H309V28"/>
<path stroke="#93a5b8" stroke-width="9" d="M35 64H98M455 78H493"/>""",
	"lanzagranadas": """
<path stroke="#8690b3" stroke-width="9" d="M34 83L119 61M150 57H182"/>
<path stroke-width="8" d="M146 39V19H188L207 39M365 77H393M365 98H393"/>
<path stroke="#bf86dc" stroke-width="10" d="M210 114Q218 77 259 71M276 71L290 76"/>
<path stroke="#533a81" stroke-width="10" d="M233 182Q282 205 318 155"/>""",
	"bazuca": """
<path stroke="#fff2af" stroke-width="7" d="M22 51L43 56M479 140L501 143"/>
<path stroke="#9e5534" stroke-width="8" d="M474 82L482 86M471 103L479 107"/>
<path fill="#93b3cd" stroke="none" d="M138 59H159V76H138ZM391 52H413V69H391Z"/>
<path stroke-width="8" d="M284 92L277 104M311 92L304 104M338 92L331 104"/>"""
}


## Arma completa, o sin su cargador si `empty`.
static func texture(id: String, empty: bool = false) -> Texture2D:
	if not ART.has(id):
		return null
	var a: Array = ART[id]
	var body: String = a[2] + FINISH.get(id, "")
	var mag: Array = MAGAZINE.get(id, [])
	if mag.is_empty() or empty:
		return _raster(id + ("/vacia" if empty else ""), Rect2(0, 0, a[0], a[1]), body)
	return _raster(id, Rect2(0, 0, a[0], a[1]), body + mag[1] + (_belt() if id == "ametralladora" else "") if mag[2] else mag[1] + body)


## Dibuja de antemano las piezas de recarga, para que la primera del combate no dé un tirón.
static func warm() -> void:
	for id: String in MAGAZINE:
		texture(id)
		texture(id, true)
		magazine(id)
	for id: String in PARTS:
		part(id)


static func magazine(id: String) -> Texture2D:
	return _raster(id + "/cargador", MAGAZINE[id][0], MAGAZINE[id][1]) if MAGAZINE.has(id) else null


static func part(id: String) -> Texture2D:
	return _raster("pieza/" + id, Rect2(0, 0, PARTS[id][0], PARTS[id][1]), PARTS[id][2])


## Cinta de la ametralladora: BELT_ROUNDS balas desde la caja hasta la tolva.
const BELT_ROUNDS := 3
static func belt_at(i: int) -> Vector2:
	return Vector2(284, 92 - 20 * i)


static func _belt() -> String:
	var out := ""
	for i in BELT_ROUNDS:
		var at := belt_at(i) - Vector2(PARTS.bala[0], PARTS.bala[1]) * 0.5
		out += '<g transform="translate(%.1f,%.1f)">%s</g>' % [at.x, at.y, PARTS.bala[2]]
	return out


static func _raster(key: String, window: Rect2, body: String) -> Texture2D:
	if not cache.has(key):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d %d %d %d"><g stroke="#211929" stroke-width="13" stroke-linejoin="round" stroke-linecap="round" fill="none">%s</g></svg>' % [
				window.size.x, window.size.y, window.position.x, window.position.y, window.size.x, window.size.y, body]
		var img := Image.new()
		if img.load_svg_from_string(svg) != OK:
			return null
		img.fix_alpha_edges()
		img.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(img)
	return cache[key]
