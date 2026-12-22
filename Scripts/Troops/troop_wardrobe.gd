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


func _add(sprite: Sprite2D) -> void:
	add_child(sprite)
	_layers.append(sprite)


## Dos de cada cinco apariencias tienen brazos normales, una es atlética y dos musculosas.
## La mezcla de bits evita que la complexión vaya ligada al tono de piel o al peinado.
static func build_of(identity: int) -> int:
	var mix := ((identity ^ (identity >> 11)) * 40503) & 0xffffff
	return [0, 2, 0, 1, 2][(mix >> 9) % 5]


func dress(pieces: Array, identity: int, enemy: bool, role: String, female: bool) -> void:
	for layer in _layers:
		remove_child(layer)
		layer.queue_free()
	_layers.clear()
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
	var covered := role in ROLES
	_tail = null
	if female:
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
	if covered:
		_add(headgear(role))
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


func headgear(role: String) -> Sprite2D:
	var color := base
	var badge := ""
	match role:
		"soldado":
			badge = '<path d="M253 113L294 92L336 113M253 144L294 123L336 144" fill="none" stroke="#%s" stroke-width="16"/>' % Art.tint(trim)
		"medico":
			color = Color("fff7df")
			badge = '<path fill="#23916b" d="M270 65H302V98H336V129H302V161H270V129H238V98H270Z" stroke-width="5"/>'
		"mecanico":
			color = Color("ef9627")
			badge = '<path d="M256 166Q240 79 277 42H307Q280 88 298 168Z" fill="#ffce48" stroke-width="6"/><path d="M186 146L180 114M376 146L368 113" stroke="#ffd878" stroke-width="12"/>'
		"vigia":
			badge = '<path fill="#473746" d="M114 121H411V153H114Z"/><circle cx="305" cy="133" r="52" fill="#d4ab69"/><circle cx="305" cy="133" r="34" fill="#40839a"/><path d="M289 133L305 116" stroke="#c4fcfc" stroke-width="14"/>'
		"comunicaciones":
			badge = '<path d="M183 235L82 81" fill="none" stroke-width="16"/><circle cx="82" cy="81" r="15" fill="#fabc47"/><path d="M177 249Q183 312 295 314" fill="none" stroke-width="13"/><rect x="279" y="302" width="38" height="24" rx="9" fill="#414954"/><rect x="130" y="179" width="106" height="110" rx="47" fill="#494455"/><rect x="151" y="201" width="63" height="68" rx="24" fill="#ebaf47"/><path d="M171 225V246M193 225V246" stroke-width="7"/>'
		"saboteador":
			color = Color("a84d30")
			badge = '<path d="M110 109H412V145H110Z" fill="#4a3641"/>'
			for cx in [209,336]:
				badge += '<g transform="translate(%d 128)"><circle r="53" fill="#df9d41"/><circle r="37" fill="#45859b"/><path d="M-19 1L0 -18M-6 14L10 -2" stroke="#a3ffff" stroke-width="9"/></g>' % cx
		"infiltrado":
			return Art.layer("hood", Rect2i(68,16,410,349), """
<path fill="#343347" d="M202 342Q101 310 96 205Q98 52 254 38Q395 19 451 187Q395 173 324 178Q226 185 223 280Q232 329 280 339L244 353Z"/>
<path stroke="none" fill="#555975" d="M117 197Q119 61 282 56Q358 51 410 136Q318 73 190 190L220 134Z"/>
<path fill="#3f405e" d="M228 268Q304 318 391 284Q407 351 305 357L239 330Z"/>
<path stroke="#6b728c" fill="none" d="M269 311L332 333M300 313L353 325"/>
<path d="M146 130Q176 82 244 71M261 69L275 68" fill="none" stroke="#8286a3" stroke-width="7"/>
<path fill="#28273c" stroke="none" d="M118 259Q161 296 210 291L238 342L200 336Z"/>
""")
	return Art.layer("helmet"+role+Art.tint(base), Rect2i(50,22,438,320), """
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
