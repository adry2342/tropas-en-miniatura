extends Node2D
## Coordenadas del dibujo de 543 × 724. Cara, ojos y pelo comparten el mismo anclaje.
const Art = preload("res://Scripts/Troops/figurine_art.gd")
const TONES := ["f8ceaf","673b30","e7ac70","ae6341","f2b48a","86492f","c98754","f4c394"]
const HAIR := ["673627","d97931","302835","e6bb65","82768b"]
const ROLES := ["medico", "soldado", "vigia", "mecanico", "infiltrado", "comunicaciones", "saboteador"]
const NECK := Vector2(273, 335)
const TIE := Vector2(144, 212)
var tail_angle := 0.0
var _hair_tone: Color
var _tail: Sprite2D
var _lips: Sprite2D
var base := Color.WHITE
var trim := Color.WHITE
var skin := Color.WHITE
var build := 0
var clock := 0.0
var period := 3.0
var hair_layer: Sprite2D
var _eye: Sprite2D
var _layers: Array[Sprite2D] = []
## Equipo del oficio. El esqueleto coloca `back` detrás del tronco y `front` sobre la chaqueta,
## bajo la cabeza y los brazos. Lo que va en el hombro cuelga de cada manga y gira con ella.
var back := Node2D.new()
var front := Node2D.new()
var _sway: Array[Sprite2D] = []
const CENTER := Vector2(271.5, 362)


func _init() -> void:
	back.scale = Vector2(2, 2)


func _add(sprite: Sprite2D) -> void:
	add_child(sprite)
	_layers.append(sprite)


func _gear(slot: Node2D, key: String, bounds: Rect2i, paths: String) -> Sprite2D:
	var piece := Art.layer(key, bounds, paths)
	if slot == back or slot == front:
		piece.position -= CENTER
	slot.add_child(piece)
	_layers.append(piece)
	return piece


## Pieza flexible: gira desde `pivot` con el paso. `gain` es la amplitud respecto a la coleta.
func _loose(piece: Sprite2D, pivot: Vector2, gain: float) -> void:
	piece.offset = piece.position + CENTER - pivot
	piece.position = pivot - CENTER
	piece.set_meta("gain", gain)
	_sway.append(piece)


## Dos de cada cinco apariencias tienen brazos normales, una es atlética y dos musculosas.
## La mezcla de bits evita que la complexión vaya ligada al tono de piel o al peinado.
static func build_of(identity: int) -> int:
	var mix := ((identity ^ (identity >> 11)) * 40503) & 0xffffff
	return [0, 2, 0, 1, 2][(mix >> 9) % 5]


const WEAR := {
	"casco_acero": 1, "botas_militares": 2, "chaleco_tactico": 4,
	"blindaje_pesado": 8, "armadura_reactiva": 16, "escudo_cinetico": 32,
	"placas_desechables": 64, "bolsa_herramientas": 128, "botiquin": 256
}
var _plates: Array[Sprite2D] = []


static func equipped(card: TroopCard) -> int:
	var mask := 0
	if card:
		for item in card.items:
			if item:
				mask |= int(WEAR.get(item.id, 0))
	return mask


func set_plates(count: int) -> void:
	for i in _plates.size():
		_plates[i].visible = i < count


func dress(pieces: Array, identity: int, enemy: bool, role: String, female: bool, mask := 0) -> void:
	_plates.clear()
	for layer in _layers:
		layer.get_parent().remove_child(layer)
		layer.queue_free()
	_layers.clear()
	_sway.clear()
	base = Art.cloth(enemy)
	trim = Color("f05449") if enemy else Color("ffce55")
	skin = Color(TONES[identity % TONES.size()])
	clock = float(identity % 233) * .013
	period = 2.7 + float(identity % 17) * .09
	pieces[0].texture = Art.tunic(enemy)
	build = build_of(identity)
	pieces[1].texture = Art.sleeve(enemy, true, build)
	pieces[2].texture = Art.sleeve(enemy, false, build)
	pieces[3].dress(enemy)
	pieces[4].dress(enemy)
	@warning_ignore_start("integer_division")
	var cut := (identity / 8) % 6
	var mouth := (identity / 48) % 5
	var hair := Color(HAIR[(identity / 960) % HAIR.size()])
	_hair_tone = hair
	var beard := not female and (identity / 4800) % 4 == 0
	var freckles := (identity / 240) % 4 == 1
	var eyes := (identity / 19200) % 3
	@warning_ignore_restore("integer_division")
	var steel := bool(mask & WEAR.casco_acero)
	var covered := role in ROLES or steel
	_tail = null
	if female and role != "infiltrado": # la capucha recoge también la coleta
		_tail = _ponytail(hair)
		_tail.offset = _tail.position - TIE
		_tail.position = TIE
		_add(_tail)
	_add(_face(skin))
	if beard:
		_add(_beard(hair))
	if freckles:
		_add(Art.layer("freckles",Rect2i(264,268,58,50),"""
<g fill="#4a241d" stroke="none" opacity=".65"><circle cx="276" cy="290" r="5"/><circle cx="303" cy="281" r="5"/><circle cx="295" cy="304" r="5"/></g>"""))
	_lips = _mouth(mouth)
	_add(_lips)
	_eye = Art.layer("eye",Rect2i(310,236,64,76),"""
<g stroke="none"><ellipse cx="339" cy="273" rx="22" ry="31" fill="#fff9ee"/>
<ellipse cx="347" cy="273" rx="15" ry="30" fill="#271a20"/><path d="M336 288Q346 299 359 279Q355 303 345 302Z" fill="#734334"/><circle cx="353" cy="257" r="6" fill="#fff"/><circle cx="338" cy="276" r="2.8" fill="#ffe3bd"/></g>""")
	_eye.centered = true
	_eye.position = Vector2(342,274)
	_eye.scale.y = 1.0 - 0.1 * eyes
	_eye.set_meta("open", _eye.scale.y)
	_add(_eye)
	_add(Art.layer("brow",Rect2i(293,212,90,58),"""
<path stroke="none" fill="#271a20" d="M301 232L317 220L373 246L365 260L323 240Z"/>"""))
	hair_layer = _hair(hair, 6 if covered else cut)
	_add(hair_layer)
	_add(_ear(skin))
	if role in ROLES:
		_equip(role, pieces, enemy)
	if covered:
		_add(headgear(role, steel))
	_wear(mask, pieces)
	pose(0.0, Vector2.ZERO)


## Solo el pelo de la coronilla se recoge. El anclaje de cara y nuca no cambia.
func tuck_hair(duration: float) -> void:
	var loose := hair_layer
	hair_layer = _hair(_hair_tone, 6)
	_add(hair_layer)
	move_child(hair_layer, loose.get_index())
	_layers.erase(loose)
	var anchor := Vector2(225, 228)
	var k := Vector2(.76,.71)
	var tuck := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tuck.tween_property(loose, "position", anchor + (loose.position - anchor) * k, duration)
	tuck.tween_property(loose, "scale", k, duration)
	tuck.tween_property(loose, "modulate:a", 0.0, duration * .5).set_delay(duration * .5)
	tuck.chain().tween_callback(loose.queue_free)


func pose(delta: float, shift: Vector2, tilt := 0.0, follow := 0.0) -> void:
	clock += delta
	rotation = tilt
	position = Vector2(-271.5, -362) + shift + NECK - NECK.rotated(tilt)
	tail_angle = follow
	if _tail:
		_tail.rotation = follow + .04 * sin(clock * 2.4)
	for piece in _sway:
		piece.rotation = piece.get_meta("gain") * (follow + .045 * sin(clock * 2.1))
	close_eye(1.0 - smoothstep(.024, .084, absf(fmod(clock, period) - .1)))


func smile() -> void:
	_lips.texture = _mouth_texture(3)


func relax() -> void:
	_lips.texture = _mouth_texture(1)


func close_eye(amount: float) -> void:
	if _eye:
		_eye.scale.y = lerpf(_eye.get_meta("open", 1.0), .102, amount)
		_eye.modulate = Color.WHITE.lerp(Color("281922"), amount)


func _face(tone: Color) -> Sprite2D:
	return Art.layer("face"+Art.tint(tone),Rect2i(109,93,312,276),"""
<path fill="#%s" d="M152 250Q100 135 245 118Q379 83 396 191L382 271L394 293Q387 340 350 344L301 341L299 358Q269 358 243 337L248 323Q191 317 152 250Z"/>
<path stroke="none" fill="#%s" d="M150 177Q250 157 390 176L381 237L323 203L287 215L268 262L249 267Q245 313 350 338L295 335L294 352L249 335L255 318L193 287Z"/>
<path stroke="none" fill="#fff5c7" opacity=".39" d="M374 262L386 291L376 293L372 285Z"/>
<path stroke="none" fill="#913926" opacity=".24" d="M267 285Q294 265 314 287Q311 312 278 306Z"/>
<path stroke="none" fill="#fffadc" opacity=".59" d="M274 279L295 277L284 284L268 286Z"/>
<path stroke="none" fill="#422535" opacity=".21" d="M304 333Q361 342 382 313Q365 348 304 333Z"/>
""" % [Art.tint(tone),Art.tint(tone.darkened(.19))])


func _ear(tone: Color) -> Sprite2D:
	return Art.layer("ear"+Art.tint(tone),Rect2i(159,222,101,109),"""
<path d="M244 274C239 219 174 228 173 274Q174 324 223 314L235 308" fill="#%s"/>
<path fill="#%s" stroke="none" d="M187 280Q191 241 227 266L232 286Q213 263 187 280Z"/>
<path fill="none" stroke="#fff1bc" opacity=".52" stroke-width="6" d="M186 263Q196 237 222 249"/>
<path stroke="none" fill="#612c23" opacity=".42" d="M202 271Q228 267 219 289L213 284Z"/>
""" % [Art.tint(tone),Art.tint(tone.darkened(.27))])


func _mouth(index: int) -> Sprite2D:
	var mouth := Sprite2D.new()
	mouth.texture = _mouth_texture(index)
	mouth.centered = false
	mouth.position = Vector2(302,298)
	return mouth


func _mouth_texture(index: int) -> Texture2D:
	var paths := [
		'M317 315Q332 329 354 317', 'M317 320L355 316',
		'M332 307Q353 302 350 319Q346 332 334 324Z',
		'M313 307L359 310Q347 342 313 307Z', 'M318 324Q333 313 351 323']
	return Art.texture("mouth"+str(index), Rect2i(302,298,72,48),
		'<path d="%s" fill="%s" stroke-width="6"/>' % [paths[index], "#fff7e2" if index == 3 else ("#271a20" if index == 2 else "none")])


func _beard(tone: Color) -> Sprite2D:
	return Art.layer("beard"+Art.tint(tone),Rect2i(219,232,186,133),"""
<path d="M235 248Q260 253 263 274L269 305L301 320Q342 348 386 304Q384 347 337 354L279 346L286 340L241 321Z" fill="#%s" stroke-width="7"/>
<path d="M268 326L293 334M304 341L321 345" stroke-width="5" stroke="#%s"/>""" % [Art.tint(tone.darkened(.12)), Art.tint(tone)])


func _ponytail(tone: Color) -> Sprite2D:
	return Art.layer("tail"+Art.tint(tone),Rect2i(20,163,193,172),"""
<path d="M195 212Q93 145 45 255L74 240L35 311L82 289L80 312Q125 297 152 242Z" fill="#%s"/>
<path stroke="none" fill="#%s" d="M62 275Q102 191 152 208L104 220L106 231Z"/>
<path fill="#e39337" d="M134 190L161 195L153 237L119 224Z"/>
<path fill="none" d="M143 201L135 215" stroke="#ffdc72" stroke-width="6"/>""" % [Art.tint(tone.darkened(.12)), Art.tint(tone.lightened(.18))])


# Una silueta completa por peinado. El último corte solo deja la nuca bajo el casco.
const CUTS := [
	["M163 295Q122 260 121 210L106 224L130 178L99 183Q125 141 167 133L145 110L179 112Q180 80 220 65L217 89Q252 51 324 38L309 67Q373 42 435 54L395 86Q448 84 483 118L440 135Q462 144 473 178L429 161L442 213L379 180L386 213L314 171L323 198L275 170L290 219L265 233L262 274L229 270Z",
	"M136 160L194 123L172 118L213 118L206 103L249 91L241 111L294 65L278 94L405 62L363 98L457 116L387 119L410 148L319 122L340 144L248 126L189 164L194 145Z"],
	["M164 289Q126 281 126 237C86 228 72 176 104 146Q83 98 144 85Q151 43 210 52Q249 14 291 47Q344 28 367 65Q432 63 427 116Q468 135 447 180Q428 220 389 200Q368 189 347 198Q310 211 289 190Q277 202 262 205L254 270Z",
	"M103 180Q99 146 129 138Q126 90 170 101Q175 62 218 77Q262 40 295 75Q328 54 352 87Q399 75 406 123Q377 99 347 120Q322 96 289 113Q250 88 224 112Q184 96 162 133Q124 127 103 180Z"],
	["M161 291Q112 261 117 172C132 52 230 37 318 58Q407 78 420 184L443 203L368 196L346 169L340 200Q286 203 249 182L247 263Z",
	"M134 165Q161 40 335 78Q239 68 202 118L210 92Q174 102 134 165Z"],
	["M162 292Q123 276 120 193Q113 130 188 101Q245 50 364 34Q440 28 461 91Q448 148 372 153L406 191Q337 195 299 168L310 196L252 181L244 263Z",
	"M167 132Q245 54 370 53Q410 52 425 79Q400 68 347 84L365 70L267 114L280 92Z"],
	["M162 292Q90 245 124 157C41 126 84 9 170 20Q245 8 257 79C350 64 411 123 423 201Q371 208 321 177L327 197L254 176L249 267Z",
	"M99 100Q113 19 201 46Q144 44 99 100ZM138 180Q180 66 322 107Q193 113 138 180Z"],
	["M163 295Q110 249 116 171L94 185Q124 90 199 87Q235 41 341 62Q438 80 433 185Q388 201 336 182L376 205Q323 218 266 178L256 215L246 267Z",
	"M145 159Q207 65 323 84L287 96Q363 86 413 155Q355 120 300 135L316 120L242 150L258 130Z"],
	["M164 296Q123 257 136 159L255 152L257 219L242 265Z","M148 221L166 180L193 182Z"]
]

# Luces cortas orientadas a la izquierda y sombra en la raíz y el flequillo.
const LOCKS := [
	["M130 221L166 192L169 215L232 192L255 184L242 232L197 230L160 274Z M319 149L390 161L377 146L426 161L434 200L373 166L377 197Z","M216 96L249 73M291 88L324 76M175 145L185 140"],
	["M120 226Q121 204 148 196Q148 215 174 217Q181 187 208 186Q235 208 255 185L248 241L154 254Z M292 185Q314 168 336 180Q361 166 383 180Q419 195 440 166Q430 204 393 195Q368 184 343 195Q313 204 292 185Z","M117 189Q119 155 150 157M195 130Q214 112 233 126M268 173Q284 150 307 163M351 142Q380 125 397 150"],
	["M126 202Q150 155 236 151Q306 163 335 190Q282 193 244 171L241 234L156 259Z M351 152Q386 161 411 156L422 190L375 189Z","M149 147Q168 106 209 90M229 83L247 79M367 115L388 140"],
	["M125 204L155 169Q225 134 314 131L333 119Q407 129 449 97Q429 147 355 147L389 185Q330 179 289 158L299 187L247 170L238 247L161 249Z","M215 121Q270 74 332 67M357 64L379 63M390 101L426 92"],
	["M93 122Q137 139 185 106L132 150Z M129 196Q213 129 301 152Q342 180 413 187L413 196L310 166L317 186L249 164L238 232L160 250Z","M119 62Q138 40 170 43M183 138Q218 109 268 110M294 113L312 120"],
	["M126 212L153 186L147 202Q198 164 257 155Q324 183 409 175L395 185L324 174L350 200Q315 197 261 168L239 235L161 255Z","M184 126Q223 91 257 90M278 85L303 83M353 119L386 136"],
	["M142 214L245 194L238 239L165 257Z","M155 207L176 204"]
]

func _hair(tone: Color, cut: int) -> Sprite2D:
	return Art.layer("hair%d%s" % [cut,Art.tint(tone)], Rect2i(64,7,434,301), """
<path d="%s" fill="#%s"/>
<path d="%s" stroke="none" fill="#%s"/>
<path d="%s" stroke="none" fill="#%s"/>
<path d="%s" fill="none" stroke="#%s" stroke-width="7"/>
""" % [CUTS[cut][0], Art.tint(tone), CUTS[cut][1], Art.tint(tone.lightened(.17)),
		LOCKS[cut][0], Art.tint(tone.darkened(.24)), LOCKS[cut][1], Art.tint(tone.lightened(.34))])


## Traje y equipo de cada oficio. Las mangas conservan siempre el color del bando.
func _equip(role: String, pieces: Array, enemy: bool) -> void:
	var team := str(enemy)
	var cloth := Art.tint(base)
	var accent := Art.tint(trim)
	match role:
		"soldado":
			_gear(back, "packSoldado"+team, Rect2i(34,296,180,232), """
<path fill="#a97f48" d="M70 356Q62 350 78 346H190V508Q120 520 74 504Q60 430 70 356Z"/>
<path stroke="none" fill="#5b3a22" opacity=".34" d="M74 446Q120 470 190 458V508Q120 520 76 502Z"/>
<path fill="#c79a5b" d="M66 362Q120 344 192 352V420Q130 436 68 420Q60 390 66 362Z"/>
<path stroke="none" fill="#e8c284" d="M78 366Q100 358 134 357Q104 368 84 392Q76 380 78 366Z"/>
<path fill="#b98a4e" d="M80 452H142V498Q108 506 82 496Z" stroke-width="7"/><path d="M82 466Q112 476 142 466" fill="none" stroke-width="5"/>
<path d="M108 404V440" stroke-width="17"/><path d="M108 406V430" stroke="#6b4630" stroke-width="8"/><rect x="98" y="426" width="20" height="16" rx="3" fill="#f0c667" stroke-width="5"/>
<path fill="#%s" d="M64 306Q120 298 196 306Q210 330 196 354Q120 362 64 354Z"/>
<path stroke="none" fill="#%s" d="M74 313Q130 306 190 313L188 322Q130 315 74 324Z"/>
<ellipse cx="64" cy="330" rx="19" ry="25" fill="#%s"/><path d="M64 341Q52 338 55 327Q60 315 71 323Q75 333 65 332" fill="none" stroke-width="5"/>
<path d="M112 303V357M164 303V356" stroke-width="16"/><path d="M112 308V352M164 308V352" stroke="#8a5a36" stroke-width="7"/>
""" % [Art.tint(base.lightened(.12)), Art.tint(base.lightened(.4)), Art.tint(base.lightened(.3))])
			var rounds := ""
			for i in 6:
				rounds += '<g transform="translate(%d %d) rotate(36)"><path d="M-7 -17V12H7V-17L0 -27Z" fill="#f3c254" stroke-width="5"/><path d="M-6 -15L0 -25L6 -15Z" fill="#c9703c" stroke="none"/></g>' % [217 + i * 25, 371 + i * 18]
			_gear(front, "chestSoldado", Rect2i(180,334,216,220), """
<path d="M200 357L352 466" stroke-width="39" stroke-linecap="butt"/><path d="M200 357L352 466" stroke="#7a4b30" stroke-width="22" stroke-linecap="butt"/>
%s
<path fill="#b98a4e" d="M330 462H386V516Q358 524 330 516Z"/><path d="M358 464V518" stroke-width="6"/>
<path fill="#d6a765" d="M328 460H388V484Q358 492 328 484Z" stroke-width="7"/><circle cx="344" cy="484" r="5" fill="#f3c668" stroke-width="3"/><circle cx="372" cy="484" r="5" fill="#f3c668" stroke-width="3"/>
%s%s""" % [rounds, _grenade_at(216, 510), _grenade_at(254, 515)])
		"medico":
			_gear(back, "packMedico", Rect2i(30,296,184,222), """
<path d="M88 344V322Q88 310 102 310H142Q156 310 156 322V344" fill="none" stroke-width="25"/><path d="M88 344V322Q88 310 102 310H142Q156 310 156 322V344" fill="none" stroke="#23916b" stroke-width="9"/>
<rect x="44" y="340" width="160" height="164" rx="17" fill="#fff7df"/>
<path stroke="none" fill="#8a7f8f" opacity=".36" d="M49 474Q120 492 200 470V490Q198 499 188 499H60Q49 498 49 488Z"/>
<path stroke="none" fill="#23916b" d="M49 352Q51 345 61 345H200V364H49Z"/><path d="M48 366H200" stroke-width="6"/>
<rect x="66" y="354" width="25" height="24" rx="4" fill="#f3c668" stroke-width="6"/>
<path fill="#23916b" stroke-width="7" d="M84 388H112V412H136V440H112V464H84V440H60V412H84Z"/>
<path stroke="none" fill="#6fd3a8" d="M90 394H100V416H90ZM66 418H86V425H66Z"/>""")
			_gear(front, "chestMedico"+team, Rect2i(166,330,232,240), """
<path fill="#fff7e4" d="M204 350L236 341L300 398L292 470L282 552Q222 562 170 546Q182 500 186 470L182 405Q186 368 204 350Z"/>
<path fill="#fff7e4" d="M346 344L364 356Q374 380 372 410L370 470Q374 510 388 544Q360 556 330 553L322 470L316 398Z"/>
<path stroke="none" fill="#7d7a98" opacity=".30" d="M186 470Q232 486 291 478L282 548Q222 557 176 543Q190 505 186 470ZM323 478Q350 480 370 470Q374 508 382 541Q360 551 334 549Z"/>
<path fill="#dfe6e6" stroke-width="7" d="M228 344L300 398L272 424L262 398L240 400L216 356ZM346 346L316 398L336 420L342 398L358 398L362 358Z"/>
<path d="M236 344Q234 392 272 410M348 348Q352 380 322 402" fill="none" stroke-width="14"/><path d="M236 344Q234 392 272 410M348 348Q352 380 322 402" fill="none" stroke="#4b6a86" stroke-width="6"/>
<circle cx="268" cy="414" r="14" fill="#cfdbe6" stroke-width="7"/><circle cx="268" cy="414" r="5" fill="#8294a8" stroke="none"/>
<rect x="198" y="486" width="62" height="52" rx="6" fill="#ffffff" stroke-width="7"/><path stroke-width="4" fill="#23916b" d="M223 494H236V506H248V519H236V531H223V519H210V506H223Z"/>
<path fill="#f05a62" stroke-width="6" d="M338 474H353V512Q345 522 338 512Z"/><path fill="#48c4dd" stroke-width="6" d="M360 474H375V512Q367 522 360 512Z"/>
<path stroke="none" fill="#fff" opacity=".8" d="M341 486H345V508H341ZM363 486H367V508H363Z"/><path d="M335 473H356M357 473H378" stroke-width="12"/><path d="M332 494H381" stroke-width="15"/><path d="M333 494H380" stroke="#c38a55" stroke-width="6"/>""")
			_gear(pieces[1], "bandMedico", Rect2i(-50,-20,100,62), """
<path fill="#fff7df" stroke-width="7" d="M-37 -6Q0 -14 37 -7L34 27Q0 17 -34 28Z"/><path stroke-width="4" fill="#23916b" d="M-6 -7H7V2H17V13H7V22H-6V13H-16V2H-6Z"/>""").scale.x = [1.0, 1.08, 1.24][build]
		"comunicaciones":
			_loose(_gear(back, "whip", Rect2i(-62,4,150,376), """
<path d="M70 362C12 270 -8 140 -34 34" fill="none" stroke-width="17"/><path d="M70 362C12 270 -8 140 -34 34" fill="none" stroke="#8f9db0" stroke-width="6"/>
<path d="M66 356L44 312" stroke-width="29"/><path d="M66 356L46 316" stroke="#5a6478" stroke-width="13"/>
<circle cx="-35" cy="30" r="16" fill="#fabc47"/><circle cx="-39" cy="25" r="5" fill="#fff0b0" stroke="none"/>"""), Vector2(68, 360), .8)
			_gear(back, "packRadio", Rect2i(24,278,192,246), """
<path d="M118 350Q100 338 112 326Q130 326 126 340M126 340Q108 322 124 312Q140 314 134 328M134 328Q120 306 138 299Q152 303 144 316M144 316Q136 296 160 288" fill="none" stroke-width="15"/>
<path d="M118 350Q100 338 112 326Q130 326 126 340M126 340Q108 322 124 312Q140 314 134 328M134 328Q120 306 138 299Q152 303 144 316M144 316Q136 296 160 288" fill="none" stroke="#ebaf47" stroke-width="6"/>
<rect x="46" y="348" width="156" height="162" rx="14" fill="#59667c"/>
<path stroke="none" fill="#2a2238" opacity=".32" d="M51 470Q120 486 198 474V496Q196 505 186 505H62Q51 504 51 492Z"/>
<path stroke="none" fill="#8d9cb4" d="M58 354H190V364H70Q64 378 63 400L55 398V366Z"/>
<rect x="62" y="374" width="78" height="40" rx="6" fill="#2d2a3a" stroke-width="6"/><path d="M70 404Q100 370 132 404" fill="none" stroke="#ffd36b" stroke-width="6"/><path d="M100 406L116 385" stroke="#ff6a55" stroke-width="5"/>
<circle cx="78" cy="444" r="16" fill="#ebaf47" stroke-width="7"/><path d="M78 444L86 434" stroke-width="5"/><circle cx="118" cy="444" r="16" fill="#ebaf47" stroke-width="7"/><path d="M118 444L108 438" stroke-width="5"/>
<path d="M66 480H132M66 492H132" stroke-width="6"/>
""")
			_gear(front, "chestRadio"+team, Rect2i(180,318,216,226), """
<path d="M200 354L356 470" stroke-width="35" stroke-linecap="butt"/><path d="M200 354L356 470" stroke="#474159" stroke-width="18" stroke-linecap="butt"/>
<path d="M286 414Q308 408 306 424Q296 440 312 440Q330 432 326 450Q318 464 334 464Q348 458 346 474" fill="none" stroke-width="13"/><path d="M286 414Q308 408 306 424Q296 440 312 440Q330 432 326 450Q318 464 334 464Q348 458 346 474" fill="none" stroke="#ebaf47" stroke-width="5"/>
<path d="M238 366V338" stroke-width="15"/><rect x="224" y="358" width="60" height="82" rx="10" fill="#3f4657"/>
<path stroke="none" fill="#66718a" d="M230 364H272V370H237V426H230Z"/><circle cx="267" cy="375" r="10" fill="#ffb938" stroke-width="5"/><circle cx="265" cy="372" r="3.5" fill="#fff6c8" stroke="none"/>
<path d="M238 394H272M238 406H272M238 418H272" stroke="#1f1a28" stroke-width="5"/>
<rect x="330" y="466" width="54" height="52" rx="8" fill="#59667c"/><path d="M330 484H384" stroke-width="6"/><path d="M344 502H370" stroke="#ebaf47" stroke-width="7"/>
""")
		"mecanico":
			var work := Color("56678f") if enemy else Color("b06f3a") # el mono también dice de qué bando es
			for leg in [pieces[3], pieces[4]]:
				leg.thigh.texture = Art.leg_piece(enemy, leg.near, true, work)
				leg.shin.texture = Art.leg_piece(enemy, leg.near, false, work)
			_gear(back, "wrench", Rect2i(-62,118,300,404), """
<path d="M190 482L40 236" stroke-width="58"/><path d="M190 482L40 236" stroke="#93a3b6" stroke-width="40"/><path d="M174 475L46 266" stroke="#5f6d84" stroke-width="12" opacity=".8"/><path d="M182 452L56 246" stroke="#dbe6ef" stroke-width="9"/>
<path fill="#93a3b6" d="M-30 134L-10 186L24 190L44 158L20 132Q74 138 80 192Q82 234 48 256Q12 272 -22 248Q-54 222 -44 172Q-40 148 -30 134Z"/>
<path stroke="none" fill="#dbe6ef" d="M42 144Q72 158 70 196Q62 164 44 158Z"/><path stroke="none" fill="#5f6d84" d="M-38 178Q-44 220 -14 244Q14 262 44 246Q18 248 -6 226Q-30 208 -38 178Z"/>
""")
			_gear(front, "chestMecanico"+team, Rect2i(170,328,230,232), """
<path fill="#WORK" d="M190 462Q186 420 232 412V390Q282 398 334 390V412Q376 420 376 462L382 506L312 512L283 534L248 512L190 508Z"/>
<path stroke="none" fill="#WDARK" opacity=".38" d="M193 470Q280 496 376 470L378 502L310 508L283 529L250 508L194 504Z"/>
<path stroke="none" fill="#WLIT" d="M240 397Q280 404 326 397V405Q280 411 240 405Z"/>
<path d="M210 348L240 400M356 350L328 400" stroke-width="29" stroke-linecap="butt"/><path d="M208 346L241 402M358 348L327 402" stroke="#WLIT" stroke-width="13" stroke-linecap="butt"/>
<circle cx="242" cy="402" r="12" fill="#ffd45e" stroke-width="6"/><circle cx="325" cy="402" r="12" fill="#ffd45e" stroke-width="6"/>
<path fill="#%s" stroke-width="6" d="M254 420H314V452Q284 462 254 452Z"/><path d="M260 431H308" stroke="#%s" stroke-width="5"/>
<path d="M300 440V406" stroke-width="15"/><path d="M300 440V410" stroke="#ff5f4a" stroke-width="6"/>
<path stroke="none" fill="#33222c" opacity=".72" d="M224 446Q236 434 246 446Q262 444 256 460Q260 474 244 472Q230 482 224 466Q212 456 224 446Z"/>
<path fill="#7b4a30" d="M186 464H382V492H186Z"/><path d="M196 471H370" stroke="#b1744b" stroke-width="5"/><rect x="270" y="462" width="34" height="32" rx="4" fill="#ffd45e" stroke-width="7"/>
<path fill="#99623c" d="M196 486H256V528Q226 538 196 528Z"/>
<path d="M212 504L206 462Q202 444 212 440M240 504L246 462Q250 444 240 440" fill="none" stroke-width="21"/><path d="M212 502L207 462Q204 448 212 444M240 502L245 462Q248 448 240 444" fill="none" stroke="#e8483f" stroke-width="9"/>
<path fill="#99623c" d="M196 494H256V528Q226 538 196 528Z"/><path stroke="none" fill="#c38a55" d="M202 499H250V506H202Z"/>
<path d="M352 500V548" stroke-width="17"/><path d="M352 510V546" stroke="#cfdbe6" stroke-width="7"/><path fill="#ffc63f" stroke-width="7" d="M341 456Q352 446 363 456V496Q352 504 341 496Z"/><path d="M352 462V488" stroke="#d98a20" stroke-width="5"/>
""".replace("WORK", Art.tint(work)).replace("WDARK", Art.tint(work.darkened(.5))).replace("WLIT", Art.tint(work.lightened(.25))) % [Art.tint(base.lightened(.1)), accent])
		"infiltrado":
			_loose(_gear(back, "poncho"+team, Rect2i(0,320,250,270), """
<path fill="#4d4a6d" d="M150 338Q196 326 236 344L232 496L196 548L170 506L120 562L104 506L28 528Q78 474 92 414Q104 356 150 338Z"/>
<path stroke="none" fill="#2b2940" opacity=".6" d="M226 380Q190 440 196 538L172 498L122 552L110 498Q160 460 176 380Z"/>
<path stroke="none" fill="#7b78a2" d="M146 350Q118 368 108 420Q98 468 62 508L92 500Q122 460 130 408Q136 372 156 352Z"/>
<path d="M150 398Q142 450 108 500M184 410Q178 460 172 500" fill="none" stroke-width="5" stroke="#26233a"/>
<path d="M50 510Q92 478 106 420" fill="none" stroke-width="7" stroke="#%s"/>
""" % Art.tint(base.lightened(.25))), Vector2(190, 345), .55)
			var glow := "ff5e5b" if enemy else "7cf05b"
			_gear(front, "chestInfiltrado"+team, Rect2i(176,326,220,248), """
<path d="M204 352L350 462M352 352L208 462" stroke-width="33" stroke-linecap="butt"/><path d="M200 349L354 465M356 349L204 465" stroke="#343347" stroke-width="20" stroke-linecap="butt"/>
<path d="M214 354L344 452M342 354L222 446" stroke="#6b6990" stroke-width="4"/>
<path fill="#4d4a6d" d="M278 380L304 404L278 430L252 404Z" stroke-width="7"/><circle cx="278" cy="404" r="8" fill="#%s" stroke-width="4"/>
<path fill="#343347" d="M186 460H380V494H186Z"/><path d="M194 468H370" stroke="#6b6990" stroke-width="5"/><rect x="268" y="462" width="30" height="30" rx="5" fill="#6b6990" stroke-width="6"/>
<path fill="#343347" d="M204 484H244L238 556L222 566L208 554Z"/><path stroke="none" fill="#6b6990" d="M210 492H220L218 548L213 545Z"/><path d="M206 506H242" stroke="#%s" stroke-width="6"/><path d="M224 486V458" stroke-width="25"/><path d="M224 482V461" stroke="#8d8bb0" stroke-width="10"/><path d="M208 485H241" stroke-width="13"/>
%s%s""" % [glow, glow, _smoke_at(328, glow), _smoke_at(362, glow)])
			for near in 2:
				var pad := """
<path fill="#4d4a6d" d="M-42 12Q-44 -36 0 -41Q44 -36 42 10Q30 2 18 14Q2 2 -12 16Q-26 2 -42 12Z"/><path stroke="none" fill="#7b78a2" d="M-34 -4Q-30 -30 0 -34Q-18 -22 -22 -4Z"/>""" if near == 0 else """
<path fill="#343347" d="M-43 4Q-46 -40 0 -45Q46 -40 43 4Q0 16 -43 4Z"/><path stroke="none" fill="#6b6990" d="M-33 -9Q-30 -33 2 -37Q-14 -26 -16 -7Z"/>
<path d="M-39 -8Q0 4 39 -8" fill="none" stroke-width="5"/><path d="M8 -26L20 -20" stroke="#%s" stroke-width="7"/>""" % glow
				var plate := _gear(pieces[2 - near], "pad%d%s" % [near, team], Rect2i(-54,-54,108,80), pad)
				plate.offset = plate.position
				plate.position = Vector2(0, -4)
				plate.scale = Vector2([.9, .95, 1.06][build], .8)
		"vigia":
			var leaf := [Color("47703a"), Color("7fa04c"), Color("b4a45c")] if not enemy else [Color("38507a"), Color("6d83b0"), Color("a89a86")]
			_gear(back, "scope", Rect2i(-68,132,302,364), """
<path d="M192 472L88 324" stroke-width="58" stroke-linecap="butt"/><path d="M186 463L93 331" stroke="#6a4632" stroke-width="40" stroke-linecap="butt"/>
<path d="M98 342L30 246" stroke-width="72" stroke-linecap="butt"/><path d="M93 335L35 253" stroke="#d4ab69" stroke-width="54" stroke-linecap="butt"/><path d="M80 340L24 260" stroke="#93673a" stroke-width="13" stroke-linecap="butt"/><path d="M106 324L50 246" stroke="#ffe3a4" stroke-width="10" stroke-linecap="butt"/>
<path d="M44 266L-6 196" stroke-width="92" stroke-linecap="butt"/><path d="M39 259L0 204" stroke="#6a4632" stroke-width="74" stroke-linecap="butt"/><path d="M60 246L22 192" stroke="#a5754f" stroke-width="11" stroke-linecap="butt"/>
<path d="M100 345L90 331" stroke-width="86" stroke-linecap="butt"/><path d="M98 342L92 334" stroke="#ebaf47" stroke-width="66" stroke-linecap="butt"/>
<path d="M12 221L-2 201" stroke-width="112" stroke-linecap="butt"/><path d="M9 216L1 205" stroke="#ebaf47" stroke-width="92" stroke-linecap="butt"/>
<ellipse cx="-3" cy="199" rx="51" ry="25" transform="rotate(-35 -3 199)" fill="#ebaf47"/><ellipse cx="-3" cy="199" rx="37" ry="16" transform="rotate(-35 -3 199)" fill="#40a3bd" stroke-width="6"/><path d="M-24 207L-2 191" stroke="#d6ffff" stroke-width="9"/>
""")
			_loose(_gear(back, "camo"+team, Rect2i(6,300,236,260), _leaves(leaf, [
				[62,498,38,62],[98,514,20,62],[134,522,4,60],[170,520,-8,58],
				[56,450,48,60],[88,464,26,62],[122,474,10,60],[158,474,-6,60],
				[66,402,50,58],[96,414,28,60],[130,420,12,60],[170,420,0,60],
				[94,362,48,54],[122,368,26,56],[156,370,10,56]])), Vector2(170, 350), .4)
			_gear(front, "chestVigia"+team, Rect2i(172,322,226,230), """
<path fill="#99623c" d="M334 462H386V514Q360 522 334 514Z"/><path fill="#c38a55" stroke-width="6" d="M332 460H388V482L360 492L332 482Z"/><circle cx="360" cy="484" r="5" fill="#f3c668" stroke-width="3"/>
""" + _leaves(leaf, [[214,378,24,48],[238,384,8,44],[352,382,-20,46],[330,386,-8,42],[226,352,40,40],[348,354,-36,40]]) + """
<path d="M232 340Q238 378 262 384M344 344Q338 376 316 384" fill="none" stroke-width="15"/><path d="M232 340Q238 378 262 384M344 344Q338 376 316 384" fill="none" stroke="#6a4632" stroke-width="6"/>
<g transform="translate(-9 0)"><path fill="#3f3b4e" d="M246 380Q262 366 280 378H298Q316 366 332 380L338 420Q318 434 300 420H278Q260 434 240 420Z"/><path stroke="none" fill="#6d6880" d="M252 384Q262 374 274 382L270 392H250Z"/>
<circle cx="260" cy="410" r="19" fill="#d4ab69" stroke-width="7"/><circle cx="260" cy="410" r="11" fill="#40839a" stroke-width="4"/><circle cx="318" cy="410" r="19" fill="#d4ab69" stroke-width="7"/><circle cx="318" cy="410" r="11" fill="#40839a" stroke-width="4"/>
<path d="M255 411L262 404M313 411L320 404" stroke="#c4fcfc" stroke-width="5"/></g>
""")
			for near in 2:
				_gear(pieces[2 - near], "leaves%d%s" % [near, team], Rect2i(-62,-62,124,96), _leaves(leaf, [
					[-26,12,30,40],[-6,18,8,42],[16,16,-10,42],[32,8,-32,38],
					[-24,-12,44,36],[0,-8,6,38],[24,-12,-40,36]])).scale.x = [1.0, 1.05, 1.16][build]
		"saboteador":
			_loose(_gear(back, "tee", Rect2i(-58,150,220,240), """
<path d="M112 372L14 214" stroke-width="21"/><path d="M112 372L14 214" stroke="#9aa7b8" stroke-width="8"/>
<path d="M-28 240L54 186" stroke-width="29"/><path d="M-28 240L54 186" stroke="#9aa7b8" stroke-width="12"/>
<circle cx="-29" cy="241" r="17" fill="#ff5a3d"/><circle cx="55" cy="185" r="17" fill="#ff5a3d"/><path d="M-35 236L-29 233M49 180L55 177" stroke="#ffd0a0" stroke-width="5"/>"""), Vector2(112, 372), .35)
			var turns := ""
			for r in [58, 46, 34]:
				turns += '<circle cx="106" cy="428" r="%d" fill="none" stroke="#a8481a" stroke-width="4"/>' % r
			_gear(back, "coil", Rect2i(20,338,194,226), """
<path fill="#5a4450" d="M120 356H200V498H120Z"/>
<circle cx="106" cy="428" r="70" fill="#f58a2e"/>%s<path d="M56 402Q68 374 96 368" fill="none" stroke="#ffd08a" stroke-width="8"/>
<circle cx="106" cy="428" r="23" fill="#4a3641"/><circle cx="106" cy="428" r="8" fill="#c9a26a" stroke-width="5"/>
<path d="M74 490Q60 520 82 526Q104 528 100 544" fill="none" stroke-width="19"/><path d="M74 488Q60 520 82 526Q104 528 100 542" fill="none" stroke="#f58a2e" stroke-width="8"/>
""" % turns)
			var sticks := ""
			for i in 3:
				sticks += '<g transform="translate(%d %d) rotate(36)"><path fill="#d8402f" stroke-width="7" d="M-14 -34H14V34H-14Z"/><path stroke="none" fill="#ff8a66" d="M-9 -29H-3V29H-9Z"/><path fill="#ffcf3a" stroke-width="5" d="M-15 -12H15V12H-15Z"/><path d="M-9 9L1 -9M4 9L13 -7" stroke-width="7" stroke-linecap="butt"/></g>' % [226 + i * 42, 378 + i * 30]
			_gear(front, "chestSaboteador", Rect2i(176,322,226,232), """
<path d="M198 354L356 468" stroke-width="35" stroke-linecap="butt"/><path d="M198 354L356 468" stroke="#4a3641" stroke-width="18" stroke-linecap="butt"/>%s
<path fill="#5d6270" d="M184 502V520Q190 548 230 548Q270 548 276 520V502Z"/><ellipse cx="230" cy="502" rx="46" ry="32" fill="#a3abba"/><ellipse cx="230" cy="500" rx="31" ry="20" fill="#6d7485" stroke-width="5"/><ellipse cx="230" cy="497" rx="17" ry="12" fill="#ff4a36" stroke-width="6"/><path d="M223 494H231" stroke="#ffd0b0" stroke-width="5"/>
<path d="M200 532L204 540M230 537V545M260 532L256 540" stroke="#ffcf3a" stroke-width="8"/>
""" % sticks)


func _grenade_at(x: int, y: int) -> String:
	return """<g transform="translate(%d %d)"><path fill="#7c8496" stroke-width="6" d="M-8 -16V-28H9V-16Z"/>
<path fill="#5a773c" stroke-width="7" d="M0 -18Q21 -17 20 5Q18 27 0 27Q-19 26 -20 5Q-20 -17 0 -18Z"/><path d="M-18 1H18M-17 13H17M-5 -16V25M8 -15V24" stroke-width="3.5"/>
<path fill="#c3d0dc" stroke-width="5" d="M-9 -28H10L21 -12V4L14 3V-9L6 -20H-9Z"/><path d="M-13 -4L-10 -9" stroke="#e1fa98" stroke-width="5"/></g>""" % [x, y]


func _smoke_at(x: int, glow: String) -> String:
	return """<g transform="translate(%d 508)"><path d="M0 -26V-40" stroke-width="17"/><path d="M3 -40H-10" stroke="#c3d0dc" stroke-width="7"/>
<rect x="-14" y="-28" width="28" height="66" rx="6" fill="#7e849b" stroke-width="7"/><path stroke="none" fill="#b9bfd2" d="M-9 -22H-3V32H-9Z"/><path stroke="none" fill="#%s" d="M-11 -10H11V8H-11Z"/><path d="M-12 -11H12M-12 9H12" stroke-width="4"/></g>""" % [x, glow]


## Hojas largas que cuelgan. Cada una: raíz inferior, giro en grados y largo.
func _leaves(tones: Array, spots: Array) -> String:
	var out := ""
	for i in spots.size():
		var s: Array = spots[i]
		var tone: Color = tones[(i * 2 + i / 4) % 3]
		out += """<g transform="translate(%d %d) rotate(%d) scale(%.2f)"><path fill="#%s" stroke-width="10" d="M0 34Q-30 8 -20 -30Q0 -44 20 -30Q30 8 0 34Z"/><path stroke="none" fill="#%s" d="M-3 20Q-20 2 -13 -26L-3 -32Z"/></g>""" % [
				s[0], s[1] - s[3] * .4, s[2], s[3] / 64.0, Art.tint(tone), Art.tint(tone.lightened(.2))]
	return out


func headgear(role: String, steel := false) -> Sprite2D:
	var enemy := trim.g < .7 # el pañuelo rojo es del bando contrario
	var color := base
	var badge := ""
	match role:
		"soldado":
			badge = """<g fill="none" stroke="#%s" stroke-width="5" opacity=".8"><path d="M118 146Q150 90 214 52M112 170Q190 90 268 46M176 158Q230 96 316 50M246 156Q300 110 360 64M318 158Q352 126 394 90M384 160L416 134M412 156Q380 90 316 50M356 158Q320 90 258 46M296 158Q256 98 206 54M236 156Q200 110 164 78M176 158L132 112"/></g>
<path fill="#5b4334" stroke-width="7" d="M106 144Q258 126 422 142L426 166Q258 152 103 170Z"/><path stroke="#8a6a4c" stroke-width="5" d="M118 153Q180 146 236 144"/>
<path fill="#f3c254" stroke-width="5" d="M356 132H368V166H356ZM374 133H386V167H374Z"/>
<path d="M240 104L286 78L332 104M240 139L286 113L332 139" fill="none" stroke-width="29"/><path d="M240 104L286 78L332 104M240 139L286 113L332 139" fill="none" stroke="#%s" stroke-width="15"/>""" % [Art.tint(base.darkened(.42)), Art.tint(trim)]
		"medico":
			color = Color("fff7df")
			# Casco blanco en los dos bandos: la banda y la cruz dicen de cuál es.
			badge = '<path fill="#23916b" stroke="none" d="M107 160Q258 142 423 158L425 170Q258 156 104 172Z"/><path fill="#23916b" d="M268 56H308V90H342V128H308V152H268V128H234V90H268Z" stroke-width="7"/><path fill="#6fd3a8" stroke="none" d="M274 62H284V94H274ZM240 96H268V104H240Z"/>'
			if enemy:
				badge = badge.replace("23916b", "35538f").replace("6fd3a8", "86a7dc").replace('d="M107 160Q258 142 423 158L425 170Q258 156 104 172Z"', 'd="M105 142Q258 122 424 140L425 170Q258 156 104 172Z"')
		"mecanico":
			color = Color("6f86b8") if enemy else Color("ef9627")
			badge = '<path fill="#%s" stroke-width="6" d="M104 141Q258 121 425 139L426 168Q258 153 103 170Z"/>' % Art.tint(base.lightened(.08))
			badge += '<path d="M256 166Q240 79 277 42H307Q280 88 298 168Z" fill="#ffce48" stroke-width="6"/><path d="M186 146L180 114M376 146L368 113" stroke="#ffd878" stroke-width="0"/><path fill="none" stroke="#2a1c26" opacity=".5" stroke-width="10" d="M264 298L286 280M272 312L302 288M290 316L304 305"/>'
		"vigia":
			badge = '<path fill="#473746" d="M114 121H411V153H114Z"/><circle cx="305" cy="133" r="52" fill="#d4ab69"/><circle cx="305" cy="133" r="34" fill="#40839a"/><path d="M289 133L305 116" stroke="#c4fcfc" stroke-width="14"/>'
		"comunicaciones":
			badge = '<path d="M318 58L262 116H296L282 158L348 98H310L332 58Z" fill="#%s" stroke-width="7"/>' % Art.tint(trim)
			badge += '<path d="M177 249Q183 312 295 314" fill="none" stroke-width="13"/><rect x="279" y="302" width="38" height="24" rx="9" fill="#414954"/><rect x="130" y="179" width="106" height="110" rx="47" fill="#494455"/><rect x="151" y="201" width="63" height="68" rx="24" fill="#ebaf47"/><path d="M171 225V246M193 225V246" stroke-width="7"/>'
		"saboteador":
			color = Color("4a5488") if enemy else Color("a84d30")
			# Banda de peligro, linterna frontal y respirador: los ojos quedan libres.
			badge = '<path fill="#ffcf3a" d="M107 128Q258 108 420 126L425 160Q258 146 104 164Z"/>'
			for x in range(122, 400, 46):
				var y := 143.0 - 11.0 * sin(PI * (x - 104) / 320.0)
				badge += '<path stroke="none" fill="#271a20" d="M%d %.1fL%d %.1fH%dL%d %.1fZ"/>' % [x, y + 14, x + 14, y - 17, x + 34, x + 20, y + 14]
			badge += """<path fill="#4a4352" d="M352 106Q354 98 364 98H416V178H364Q354 178 352 168Z"/><path stroke="none" fill="#7c7488" d="M360 106H408V114H368V166H360Z"/>
<path fill="#fff2a8" d="M412 94Q438 100 438 138Q438 176 412 182Q396 138 412 94Z"/><path stroke="none" fill="#ffffff" d="M418 112Q430 122 429 140Q420 130 418 112Z"/>
<path d="M160 288Q214 334 300 312" fill="none" stroke-width="24"/><path d="M160 288Q214 334 304 311" fill="none" stroke="#8a5a4a" stroke-width="10"/><path d="M196 303H232V326H196Z" fill="#c3a26a" stroke-width="6" transform="rotate(12 214 314)"/>
<path fill="#d97336" d="M284 302Q318 314 352 308L370 290Q388 290 404 284Q414 326 384 350Q344 364 304 352Q280 332 284 302Z"/>
<path stroke="none" fill="#f7a869" d="M294 311Q324 321 356 315L373 297L382 297Q372 322 340 325Q312 326 296 320Z"/><path stroke="none" fill="#7b2f24" opacity=".45" d="M292 332Q340 352 400 320Q394 342 380 346Q344 358 308 346Z"/>
<circle cx="294" cy="337" r="23" fill="#4a4352" stroke-width="8"/><circle cx="294" cy="337" r="11" fill="#a59db0" stroke-width="4"/><path d="M334 336H360M338 345H358" stroke-width="5"/>
<path fill="#4a4352" stroke-width="7" d="M372 312Q396 306 402 324Q402 344 380 346Q366 330 372 312Z"/>"""
		"infiltrado":
			var glow := "7cf05b" if trim.g > .7 else "ff5e5b"
			var lenses := ""
			for at: Vector2 in [Vector2(322,186), Vector2(384,180), Vector2(356,136)]:
				lenses += '<circle cx="%d" cy="%d" r="29" fill="#23202f" stroke-width="7"/><circle cx="%d" cy="%d" r="20" fill="#%s" stroke="none"/><circle cx="%d" cy="%d" r="5.5" fill="#fbfff0" stroke="none"/>' % [
						at.x, at.y, at.x, at.y, glow, at.x - 5, at.y - 6]
			if steel:
				return Art.layer("steelHood"+glow, Rect2i(68,16,420,349), """
<path fill="#343347" d="M210 350Q124 318 112 202L244 188Q220 308 268 336L250 356Z"/>
<path fill="#4d4a6d" d="M244 278Q316 324 394 282Q412 326 384 350Q338 366 296 354L250 336Z"/>
<path d="M308 340L352 346M372 318L392 312" stroke="#1f1d2e" stroke-width="6"/>
""" + _steel_shell() + lenses)
			return Art.layer("hood"+glow, Rect2i(68,16,410,349), """
<path fill="#343347" d="M210 350Q124 318 112 220Q104 66 256 50Q392 46 414 176L398 214Q340 190 290 202Q250 214 246 262Q246 306 268 336L250 356Z"/>
<path stroke="none" fill="#5b5a7e" d="M128 210Q128 88 254 66Q330 62 372 108Q290 80 226 116Q172 146 164 220Z"/>
<path stroke="none" fill="#1f1d2e" opacity=".55" d="M118 246Q150 306 216 300Q226 330 250 350L212 344Q132 316 118 246Z"/>
<path d="M262 54Q196 96 188 196Q184 266 226 330" fill="none" stroke-width="5" stroke="#1f1d2e"/>
<path d="M398 214Q340 190 290 202Q250 214 246 262Q246 306 268 336" fill="none" stroke="#6b6990" stroke-width="6"/>
<path fill="#4d4a6d" d="M244 278Q316 324 394 282Q412 326 384 350Q338 366 296 354L250 336Z"/>
<path stroke="none" fill="#7b78a2" d="M256 294Q316 328 387 294L389 304Q318 338 260 310Z"/><path d="M308 340L352 346M372 318L392 312" stroke="#1f1d2e" stroke-width="6"/>
<path d="M116 186Q190 152 300 168" fill="none" stroke-width="33"/><path d="M116 186Q190 152 300 168" fill="none" stroke="#%s" stroke-width="15"/>
<path fill="#4a4660" d="M288 176Q292 150 324 146Q330 108 362 108Q392 112 392 148Q416 154 416 184Q408 214 380 210H318Q286 210 288 176Z"/>
%s
""" % [Art.tint(base.lightened(.12)), lenses])
	if steel:
		return Art.layer("steelHelmet"+role+Art.tint(base), Rect2i(50,22,438,346), _steel_shell() + badge)
	return Art.layer("helmet"+role+Art.tint(base), Rect2i(50,22,438,346), """
<path d="M103 182Q105 41 257 41Q411 37 426 180Z" fill="#%s"/>
<path stroke="none" fill="#%s" d="M126 162Q148 56 270 57Q199 75 182 158Z"/>
<path stroke="none" opacity=".26" fill="#1e1a34" d="M314 54Q389 70 401 158L191 167L178 152L347 137Q354 87 314 54Z"/>
<path stroke="#fff5d5" opacity=".73" fill="none" stroke-width="9" d="M157 111Q168 95 192 82M209 76L217 73"/>
<path fill="#614433" stroke-width="7" d="M246 192L260 192L244 264L230 252Z"/>
<path fill="#%s" d="M99 171Q259 153 448 169Q480 181 457 201Q268 192 99 211Q72 195 99 171Z"/>
<path stroke="#%s" fill="none" d="M113 185Q241 172 383 180L434 184" stroke-width="6"/>
<path stroke="#fff5d5" stroke-width="5" d="M126 184L188 180" opacity=".65"/>
<circle cx="222" cy="188" r="8" fill="#cda05a" stroke-width="4"/>
%s
""" % [Art.tint(color),Art.tint(color.lightened(.32)),Art.tint(color.darkened(.24)),Art.tint(color.lightened(.17)),badge])


## El casco de acero conserva la insignia del oficio, la coleta y el color del bando.
func _steel_shell() -> String:
	return """
<path fill="#506684" d="M92 179Q93 33 256 32Q412 26 437 177L422 194L255 201L239 245L222 235L210 183Z"/>
<path fill="#97bad2" stroke="none" d="M106 148Q124 31 293 45Q382 58 412 130Q286 117 106 148Z"/>
<path fill="#d6eef4" stroke="none" d="M126 121Q156 50 245 54Q196 80 185 115Z"/>
<path fill="none" stroke="#f6fffa" stroke-width="9" d="M143 107Q166 75 193 68M211 62L222 60"/>
<path fill="#34445a" d="M95 154Q256 137 434 152L460 166Q486 185 455 196Q265 183 94 212Q69 198 95 154Z"/>
<path fill="none" stroke="#%s" stroke-width="13" d="M102 183Q260 164 451 178"/>
<path fill="#90a5bb" stroke-width="7" d="M114 121L191 114L202 174L107 184Z"/>
<path stroke="#e9fbff" stroke-width="6" d="M126 133L175 128"/>
<circle cx="133" cy="158" r="8" fill="#404759" stroke-width="4"/><circle cx="175" cy="153" r="8" fill="#404759" stroke-width="4"/>
""" % Art.tint(trim)


func _wear(mask: int, pieces: Array) -> void:
	for i in [3, 4]:
		var leg = pieces[i]
		var near: bool = leg.near
		leg.boot.texture = Art.boot(near)
		if mask & WEAR.botas_militares:
			leg.boot.texture = Art.texture("combatBoot"+str(near),Rect2i(-56,-36,146,100),"""
<path fill="#%s" d="M-44 -29L37 -27L42 -2Q83 3 82 34L80 50H-49Q-54 21 -43 7Z"/>
<path fill="#3c3540" d="M-49 27Q10 39 82 28L80 50H-49Z"/>
<path d="M-26 39V48M-3 40V48M22 40V48M54 39V48" stroke="#161827" stroke-width="7"/>
<path d="M34 28Q33 11 46 3Q69 4 76 24" fill="#586177" stroke-width="6"/>
<path d="M-2 2L22 4M-6 15L19 17M47 13L58 14" stroke="#ffebba" stroke-width="7"/>
""" % ("c26933" if near else "8b452f"))
			_gear(leg.shin,"combatCuff"+str(near),Rect2i(-53,1,106,72),"""
<path fill="#%s" d="M-42 12Q0 21 41 12L45 60Q2 71 -45 60Z"/>
<path fill="#%s" d="M-46 10Q0 18 45 10L47 33Q9 42 -46 33Z" stroke-width="7"/>
<path d="M-28 46L-3 50" stroke="#d78949" stroke-width="7"/>
<rect x="4" y="12" width="25" height="25" rx="4" fill="#685041" stroke-width="6"/>
""" % ["a7582e" if near else "783f30","ffcf53" if near else "d49133"])
	if mask & WEAR.chaleco_tactico:
		_gear(front,"wearVest",Rect2i(168,326,232,150),"""
<path d="M194 356L234 339L302 388L341 344L369 356L355 386L381 405L376 455Q278 467 188 452L185 406L209 384Z" fill="#dc622e"/>
<path d="M216 355L271 391M351 360L327 390" stroke="#ffbd58" stroke-width="12"/>
<path d="M301 391V457" stroke="#512e32"/>
<path d="M219 397H282V446H219ZM316 397H368V445H316Z" fill="#485264" stroke-width="7"/>
<path d="M228 409H272M325 409H359" stroke="#ffcd55" stroke-width="9"/>
""")
	if mask & (WEAR.blindaje_pesado | WEAR.armadura_reactiva | WEAR.escudo_cinetico):
		var accent := "d9f6ff"
		if mask & WEAR.armadura_reactiva:
			accent = "ff7337"
		elif mask & WEAR.escudo_cinetico:
			accent = "42f4ed"
		_gear(front,"wearArmor"+accent,Rect2i(167,325,237,157),"""
<path d="M192 356L235 338L295 376L346 342L383 361L370 385L390 401L377 456L295 472L192 451L179 399L202 381Z" fill="#343a53"/>
<path fill="#7694b0" d="M210 356L295 394L360 356L371 402L350 438L295 458L226 434L207 401Z" stroke-width="7"/>
<path fill="#b9d1df" stroke="none" d="M218 366L291 396V417L218 394Z"/>
<path d="M230 405L295 427L361 399M295 395V451" stroke-width="7" fill="none"/>
<path d="M229 375L295 405L360 373" stroke="#%s" stroke-width="13" fill="none"/>
<path d="M194 412L198 435M374 414L369 437" stroke="#%s" stroke-width="9"/>
""" % [accent,accent])
	if mask & WEAR.placas_desechables:
		for i in 2:
			var plate := _gear(front,"wearPlate",Rect2i(197,367,110,105),"""
<path d="M216 385L290 378L296 450L211 458L206 398Z" fill="#6287a1"/>
<path d="M218 400L277 393L282 434L222 441Z" fill="#ccedf0" stroke-width="6"/>
<path d="M231 406L222 423M251 404L235 432" stroke="#ffffff" stroke-width="6"/>
""")
			plate.position.x += i * 87
			_plates.append(plate)
	if mask & WEAR.bolsa_herramientas:
		_gear(front,"wearTools",Rect2i(118,380,150,178),"""
<path fill="#94a7b3" d="M159 467L143 420Q119 405 146 389L155 405L169 400L165 388Q189 391 173 418L191 465Z" stroke-width="7"/>
<path fill="#99512b" d="M131 442L234 435L246 518L146 532Z"/>
<path fill="#ec9738" d="M128 439L235 429L240 466L186 488L136 474Z"/>
<rect fill="#ffc957" x="170" y="451" width="31" height="41" rx="6" stroke-width="6"/>
""")
	if mask & WEAR.botiquin:
		_gear(front,"wearKit",Rect2i(293,432,123,118),"""
<path fill="none" d="M337 469V448H377V464"/>
<rect x="309" y="459" width="92" height="76" rx="15" fill="#ca3441"/>
<path d="M318 470H387" stroke="#fd8e76" stroke-width="6"/>
<path d="M355 481V517M336 499H374" stroke="#fffbe0" stroke-width="15"/>
""")
