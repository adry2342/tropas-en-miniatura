extends RefCounted
## Ilustraciones vectoriales originales. Cada textura se rasteriza una vez.
static var cache := {}
const ART := {
	"pistola": [232,154, """<path fill="#494260" d="M37 53H108L84 141H23Z"/><path fill="#f3bf3f" d="M17 25L47 10H190L215 31V68H116L94 84H28Z"/><path fill="#fff3ac" stroke="none" d="M49 19H173V31H34Z"/><path d="M62 36L49 56M90 36L77 56M181 28V67"/>"""],
	"cuchillo": [250,116, """<rect x="9" y="41" width="115" height="41" rx="17" fill="#98384c"/><path fill="#a2e8fa" d="M114 32L238 15Q211 85 115 83Z"/><path fill="#fff" stroke="none" d="M127 63L223 29Q199 75 127 77Z"/><path d="M111 14V99" stroke="#291d31" stroke-width="25"/><path d="M111 15V98" stroke="#ffc344" stroke-width="12"/>"""],
	"subfusil": [350,188, """<path fill="#453954" d="M15 43H110V82L17 111ZM102 70H165L139 156H93ZM184 66H232L256 172H201Z"/><rect x="79" y="22" width="250" height="70" rx="19" fill="#24b8bc"/><path fill="#92fff1" stroke="none" d="M102 32H298V47H102Z"/><path d="M176 68H206M240 67L254 45M273 67L287 45M315 30V85"/>"""],
	"fusil_asalto": [497,216, """<path fill="#b76339" d="M11 70L134 49H230V110H87L16 146Z"/><path fill="#394666" d="M147 105L169 47H419V63H479V97H415L355 120H289L310 186L249 202L225 119H209L193 167H143L163 112Z"/><path fill="#ff8546" d="M290 46H416V102H285Z"/><path stroke="#ffda91" d="M305 62H395M38 85L106 73"/><path d="M318 99L329 79M357 99L368 79M457 60V98"/><path stroke="#acdfeb" d="M180 63H245"/>"""],
	"escopeta": [518,194, """<path fill="#b74d31" d="M13 44L162 17H271V93H203L180 158H133L145 87L18 132Z"/><rect x="207" y="14" width="292" height="65" rx="14" fill="#555369"/><path stroke="#e1dcda" d="M233 31H479"/><rect x="290" y="57" width="151" height="60" rx="21" fill="#ed9043"/><path d="M329 66V106M364 66V106M400 66V106M474 19V73"/><path stroke="#ffbf6a" d="M36 63L116 48"/>"""],
	"rifle_francotirador": [588,204, """<path fill="#44507a" d="M12 74L157 60H394L412 81H567V111H396L353 135H235L208 180H153L175 114H117L70 150H14Z"/><path fill="#89cde9" d="M22 89L112 78L54 124H23ZM177 69H373L348 97H167Z"/><rect x="196" y="20" width="150" height="45" rx="16" fill="#485067"/><circle cx="340" cy="43" r="34" fill="#4dddfa"/><path stroke="#e8ffff" d="M325 42L341 29M420 92H516"/><path d="M540 76V117"/>"""],
	"ametralladora": [573,233, """<path fill="#424258" d="M12 47H452V62H552V119H434L377 142H222L190 192H146V122H100L13 147Z"/><rect x="126" y="27" width="263" height="98" rx="16" fill="#7a9055"/><path fill="#ebb733" d="M216 100H338V212H216Z"/><path stroke="#fff094" d="M237 120H316"/><path d="M241 150V189M278 150V189M315 150V189M431 65V116M515 65V116"/><path stroke="#c8dd77" d="M148 49H359"/>"""],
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

static func texture(id: String) -> Texture2D:
	if not ART.has(id):
		return null
	if not cache.has(id):
		var a: Array = ART[id]
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d"><g stroke="#211929" stroke-width="13" stroke-linejoin="round" stroke-linecap="round" fill="none">%s</g></svg>' % a
		var img := Image.new()
		if img.load_svg_from_string(svg) != OK:
			return null
		img.generate_mipmaps()
		cache[id] = ImageTexture.create_from_image(img)
	return cache[id]
