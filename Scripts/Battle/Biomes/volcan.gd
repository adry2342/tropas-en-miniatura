extends Biome
## Calzada de basalto junto a un volcán activo. La lava corre por detrás y por el borde cercano, nunca por la
## calzada. En la primera ronda un tapón de roca cierra el cráter: tiembla, el gas lo levanta y vuelve a caer. En
## la segunda ya ha reventado, el cono entra en erupción y los trozos del tapón flotan en la lava.
##  La lava vive en `far`: el suelo deja dos huecos transparentes y sus orillas la recortan.

const CALM := {
	"sky": ["#4a3546", "#8b5653", "#d98d62", "#f2b777"], "peak": ["#a8655a", "#7d4c50", "#5e3b46"], "cone": ["#8c5f5e", "#6e4542", "#4f353f", "#a97a70"],
	"bank": ["#5d434b", "#4a3238"], "floor": ["#a19796", "#81767d"], "smoke": Color("8d7a80"), "glow": 0.20, "ash": "#b9a69f",
}
const ERUPTION := {
	"sky": ["#4b1528", "#97262f", "#e2532f", "#ffab4d"], "peak": ["#8f3236", "#64262f", "#471f2d"], "cone": ["#83474a", "#5f3239", "#3f2530", "#b06253"],
	"bank": ["#4e2c36", "#3b2530"], "floor": ["#a18e8a", "#827076"], "smoke": Color("5b434e"), "glow": 0.34, "ash": "#bf9b8a",
}
const CYCLE := 24.0
const BURST := 6.2                 ## Segundo del ciclo en que el gas levanta el tapón
const STONE := {"top": "#aca1a5", "lit": "#8b8085", "mid": "#6d6269", "dark": "#51464e"}
const CONE_BASE := 190.0
const FLOATS := [1000.0, 610.0, 330.0] ## Donde flotan los trozos del tapón
const NEWT_ROCK := Vector2(1090, 626) ## Piedra donde toma el calor la salamandra
const RIVER := Rect2(-200, 180, 1552, 26)
const MOAT := Rect2(-200, 594, 1552, 70)

const SYMBOLS := """
<g id="chip"><path fill="#453a42" opacity=".18" d="M-15 2l6 -3h14l6 3zM12 4l4 -2h6l2 2z"/><path fill="#d3c8ca" opacity=".28" d="M-11 -1l5 -3h8l4 3zM13 2l3 -2h3l2 2z"/></g>
<g id="crack"><path fill="none" stroke="#453a42" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" opacity=".16" d="M-46 3L-22 -3L-6 2L18 -5L44 -1M-6 2L4 9L20 11"/></g>
<g id="pores"><g fill="#d8cdce" opacity=".30"><ellipse cx="-19" cy="1.600" rx="5" ry="2.200"/><ellipse cx="-6" cy="-3.400" rx="3.400" ry="1.500"/><ellipse cx="3" cy="4.600" rx="6" ry="2.600"/><ellipse cx="17" cy=".600" rx="4" ry="1.800"/></g><g fill="#40343c" opacity=".20"><ellipse cx="-20" rx="5" ry="2.200"/><ellipse cx="-7" cy="-5" rx="3.400" ry="1.500"/><ellipse cx="2" cy="3" rx="6" ry="2.600"/><ellipse cx="16" cy="-1" rx="4" ry="1.800"/><ellipse cx="27" cy="3" rx="2" ry="1"/><ellipse cx="-30" cy="4" rx="2" ry="1"/></g></g>
<g id="vent"><path fill="#6e5a60" stroke="#2b1e26" stroke-width="2.200" stroke-linejoin="round" d="M-27 0L-19 -5L-15 -17L-9 -21L-3 -18L5 -20L12 -16L16 -6L26 0Z"/><path fill="#9a8084" d="M-23 -1L-16 -5L-12 -16L-8 -18L-5 -9L-9 -1Z"/><path fill="#4d3d46" d="M7 -17L11 -14L14 -5L22 -1H8L10 -8Z"/><path fill="#d9c2ab" opacity=".7" d="M-3 -16L4 -17L6 -10L3 -5L1 -11L-2 -7Z"/><ellipse cx="-1" cy="-18" rx="7.500" ry="2.200" fill="#3a2028"/><ellipse cx="-1" cy="-17.500" rx="5" ry="1.300" fill="#ff8a45"/></g>
"""

## Siluetas de roca: contorno, cara de luz y cara de sombra.
const BOULDERS := [
	["M-24 0L-21 -16L-6 -26L14 -21L25 -6L22 0Z", "M-19 -15L-6 -24L12 -19L-2 -12Z", "M13 -19L23 -6L21 0H8L4 -10Z"],
	["M-34 0L-31 -9L-15 -17L8 -15L30 -9L34 0Z", "M-29 -9L-14 -15L7 -13L-6 -7Z", "M10 -13L28 -8L32 0H12Z"],
	["M-19 0L-20 -11L-12 -25L2 -29L14 -17L20 0Z", "M-17 -11L-11 -23L0 -26L-4 -11L-9 -4Z", "M4 -26L12 -16L17 0H3L1 -12Z"],
]

var _p := CALM
var _cone_x := 0.0
var _vents: Array[float] = []
var _marks: Array[int] = []       ## Qué hay a cada lado: 0 mina, 1 puente roto, 2 órgano de basalto
var _marks_x: Array[float] = []
var _cone := Node2D.new()
var _glow: Sprite2D
var _side := 1.0                   ## Hacia dónde baja la colada grande: 1 izquierda, −1 derecha
var _plug: Sprite2D
var _chunks: Array[Sprite2D] = []
var _wheel: Sprite2D
var _newt: Sprite2D
var _newt_looks: Array[Texture2D] = []


func _init() -> void:
	name = "Volcan"


## Tiza oscura: con la clara el damero no se distinguía sobre la roca y solo quedaban las líneas.
func chalk() -> Color:
	return Color("241a24")


## Punto del suelo: `u` a lo ancho y `v` hacia el fondo, con la misma fuga que `depth()`.
static func ground(u: float, v: float) -> Vector2:
	var s := 1.0 / (1.0 + v / 2050.0)
	return Vector2(576.0 + u * s, -142.0 + 716.0 * s)


# ================================================================ cielo y lejanía

func back_svg() -> String:
	_p = ERUPTION if turn == 1 else CALM
	_cone_x = rng.randf_range(450, 702)
	var kinds := [0, 1, 2]
	kinds.remove_at(rng.randi() % 3)
	if rng.randf() < 0.5:
		kinds.reverse()
	_marks.assign(kinds)
	_marks_x = [rng.randf_range(168, 186), rng.randf_range(967, 982)]
	_vents = [maxf(_cone_x - rng.randf_range(190, 245), _marks_x[0] + 143), minf(_cone_x + rng.randf_range(190, 245), _marks_x[1] - 186)]
	_side = -1.0 if rng.randf() < 0.5 else 1.0
	var c: Array = _p.sky
	var s := """<defs><linearGradient id="sky" gradientUnits="userSpaceOnUse" x1="0" y1="-110" x2="0" y2="185"><stop stop-color="%s"/><stop offset=".5" stop-color="%s"/><stop offset=".82" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>
<radialGradient id="heat"><stop stop-color="#ffb65a" stop-opacity=".75"/><stop offset=".5" stop-color="#ff7a2f" stop-opacity=".28"/><stop offset="1" stop-color="#ff7a2f" stop-opacity="0"/></radialGradient></defs>
<path fill="url(#sky)" d="M-200 -110H1352V760H-200Z"/>""" % c
	# Mantos de ceniza alargados.
	for i in 7:
		var x := rng.randf_range(-250, 1100)
		var y := -90.0 + i * 30.0 + rng.randf_range(-8, 8)
		var w := rng.randf_range(260, 520)
		s += '<path fill="%s" opacity=".%d" d="M%.0f %.0fq%.0f -16 %.0f -5t%.0f 4q%.0f 13 %.0f 7t%.0f -6z"/>' % [
				c[0] if i < 4 else c[1], 34 - i * 2, x, y, w * 0.25, w * 0.5, w * 0.5, -w * 0.3, -w * 0.5, -w * 0.5]
	for i in 5:
		s += '<path transform="translate(%.1f %.1f) scale(%.2f)" fill="%s" opacity=".4" d="M-130 1Q-126 -9 -86 -11Q-78 -29 -50 -25Q-26 -54 8 -24Q42 -30 53 -15Q85 -17 118 0Q29 8 -130 1Z"/>' % [i * 331 - 80 + rng.randf_range(-60, 60), rng.randf_range(-42, 75), rng.randf_range(0.65, 1.15), c[1]]
	var r := 210 if turn == 1 else 150
	s += '<ellipse cx="%.0f" cy="68" rx="%d" ry="%d" fill="url(#heat)"/>' % [_cone_x, int(r * 1.5), r]
	for i in 3:
		s += _peaks(128 + i * 22, 38 - i * 5, 120 - i * 27, _p.peak[i])
		s += '<defs><linearGradient id="ash%d" x2="0" y2="1"><stop stop-color="%s" stop-opacity="0"/><stop offset="1" stop-color="%s" stop-opacity=".32"/></linearGradient></defs><path fill="url(#ash%d)" d="M-200 0H1352V52H-200Z" transform="translate(0 %d)"/>' % [i, c[3], c[3], i, 101 + i * 19]
	return s


## Sierra de conos truncados.
func _peaks(base: float, high: float, step: float, color: String) -> String:
	var body := ""
	var shade := ""
	var rims := ""
	var x := -260.0
	while x < 1420.0:
		var h := high * rng.randf_range(0.6, 1.5)
		var w := step * rng.randf_range(0.8, 1.15)
		var t := w * rng.randf_range(0.07, 0.16)
		var y := base - h
		body += "M%.0f 200L%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f 200Z" % [x - w, x - w * 0.42, base - h * 0.42, x - t, y, x + t * 0.2, y + 4, x + t, y + 1, x + w]
		shade += "M%.0f %.0fL%.0f %.0fL%.0f 200H%.0fL%.0f %.0fZ" % [x + t * 0.2, y + 4, x + t, y + 1, x + w, x - w * 0.08, x + w * 0.12, base - h * 0.4]
		if absf(x - _cone_x) < 260:
			rims += "M%.1f %.1fL%.1f %.1fL%.1f %.1fZ" % [x - t, y, x + t * 0.2, y + 4, x - t - 10, y + 14]
		x += step * rng.randf_range(0.75, 1.2)
	return '<path fill="%s" d="%s"/><path fill="#2b1630" opacity=".16" d="%s"/>' % [color, body, shade] + '<path fill="#ff9a5a" opacity=".55" d="%s"/>' % rims


# ================================================================ suelo y orillas

func land_svg() -> String:
	var s := "<defs>%s" % SYMBOLS
	s += '<linearGradient id="floor" gradientUnits="userSpaceOnUse" x1="0" y1="200" x2="0" y2="600"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % _p.floor
	s += '<linearGradient id="warm" gradientUnits="userSpaceOnUse" x1="0" y1="200" x2="0" y2="244"><stop stop-color="#ff8a4a" stop-opacity="%.2f"/><stop offset="1" stop-color="#ff8a4a" stop-opacity="0"/></linearGradient>' % (_p.glow * 1.1)
	s += '<linearGradient id="warm2" gradientUnits="userSpaceOnUse" x1="0" y1="540" x2="0" y2="592"><stop stop-color="#ff8a4a" stop-opacity="0"/><stop offset="1" stop-color="#ff8a4a" stop-opacity="%.2f"/></linearGradient>' % (_p.glow * 0.8)
	s += '<linearGradient id="ember" gradientUnits="userSpaceOnUse" x1="0" y1="594" x2="0" y2="614"><stop stop-color="#ff8a45" stop-opacity="0"/><stop offset="1" stop-color="#ff8a45" stop-opacity=".62"/></linearGradient>'
	s += '<linearGradient id="tide" gradientUnits="userSpaceOnUse" x1="0" y1="605" x2="0" y2="621"><stop stop-color="#ff702b"/><stop offset="1" stop-color="#ff702b" stop-opacity="0"/></linearGradient></defs>'
	s += _far_bank()
	var crest := _crest()
	s += '<path fill="url(#floor)" d="%sV599H-210Z"/>' % crest
	s += _hexes() + _groups() + _old_flows() + _veins()
	s += strew(["crack"], 9, 232, 566)
	s += '<path fill="url(#warm)" d="%sV246H-210Z"/><path fill="none" stroke="#ffb27a" stroke-opacity=".55" stroke-width="2" transform="translate(0 2.4)" d="%s"/><path fill="none" stroke="#2b1e26" stroke-width="2.6" stroke-linejoin="round" d="%s"/>' % [crest, crest, crest]
	return s + _kerb() + '<path fill="url(#warm2)" d="M-200 540H1352V593H-200Z"/>' + _front_edge() + _near_bank()


## Perfil roto de la calzada contra el río: escalones de losas hexagonales, sin puntas.
func _crest() -> String:
	var d := "M-210 203"
	var x := -210.0
	var up := false
	while x < 1362.0:
		var run := rng.randf_range(16, 46)
		up = not up
		var y := rng.randf_range(198.5, 201.0) if up else rng.randf_range(202.5, 204.5)
		d += "L%.1f %.1fL%.1f %.1f" % [x + 5, y, x + run, y]
		x += run
	return d + "L1362 203"


## Lenguas de lava fría. Se esfuman hacia su origen y pisan la colada anterior solo en el frente.
func _old_flows() -> String:
	var s := """<defs>
<linearGradient id="crust" x2="0" y2="1"><stop stop-color="#655761" stop-opacity="0"/><stop offset=".68" stop-color="#766970" stop-opacity=".34"/><stop offset="1" stop-color="#a08e8b" stop-opacity=".66"/></linearGradient>
<linearGradient id="under" x2="0" y2="1"><stop stop-color="#372936" stop-opacity="0"/><stop offset=".65" stop-color="#372936" stop-opacity=".055"/><stop offset="1" stop-color="#372936" stop-opacity=".145"/></linearGradient>
</defs>"""
	# El mismo desplazamiento en las dos rondas mantiene los pliegues sobre su lóbulo.
	s += '<g transform="translate(%.1f 0)">' % rng.randf_range(-32, 32)
	s += _flow("M-280 356C-156 341 -103 436 -20 443C42 451 90 445 129 478C155 501 254 501 233 529C220 546 163 551 104 541Q74 538 69 532Q32 536 17 526L-280 465", 10)
	s += _flow("M389 394C427 443 488 429 515 466C536 494 637 482 671 510Q700 533 635 539Q630 552 554 545C523 542 505 521 455 518C374 514 348 481 327 436", 9)
	s += _flow("M1400 353C1284 369 1247 407 1185 435C1124 461 1153 479 1068 492C982 505 925 548 1026 561Q1113 568 1127 541Q1188 546 1233 523L1400 498", 11)
	s += _flow("M842 326C890 361 1030 397 987 430C967 445 927 442 900 463C849 501 742 481 750 452C755 432 799 432 790 408C780 379 693 365 659 328", 8)
	s += _flow("M-289 234C-144 235 -83 303 38 318C85 324 85 364 166 364C272 364 351 406 277 427Q229 440 179 419Q144 402 86 413C-8 425 -83 381 -139 377L-289 368", 7)
	s += _flow("M215 263C230 290 304 294 349 322C415 364 462 339 523 379C571 418 493 430 442 413Q410 408 403 400Q377 405 345 391L315 373C223 377 141 300 119 268", 6)
	s += _flow("M1424 216C1237 241 1233 313 1051 319C1011 321 966 362 1056 366C1162 370 1178 347 1233 355L1400 343", 6)
	s += _flow("M596 212C597 259 726 271 688 310C669 329 609 323 570 337C521 354 462 333 485 317C513 297 540 299 501 273L422 215", 5)
	s += _flow("M941 210C880 225 897 249 816 259C751 266 744 293 818 295C873 297 871 278 935 280C1018 283 1024 223 1097 216", 4)
	s += _flow("M-267 213C13 226 38 265 96 266C154 267 198 308 92 299C4 291 -24 266 -265 268", 4)
	s += _flow("M365 347C401 388 307 388 360 412C403 431 453 423 457 439Q448 456 401 451Q360 444 352 448C290 450 289 389 253 356", 6)
	s += _flow("M-278 296C-98 277 28 320 79 357C139 401 121 427 71 418C39 412 25 387 -34 383L-260 369", 6)
	s += _flow("M1150 297C1144 329 1054 344 1090 380C1100 390 1149 389 1158 374Q1196 367 1226 311", 5)
	s += _flow("M616 215C674 250 685 282 624 306Q580 319 569 306Q556 296 585 283Q614 266 547 213", 4)
	# Costras enfriadas que se cuartean en el giro del frente.
	s += """<path fill="#493340" opacity=".14" d="M92 402L110 398L107 404L99 408ZM112 397L129 393L141 396L119 401ZM243 410L266 411L278 405L270 414L246 416ZM397 435L423 438L413 442L390 441L373 436ZM514 320L535 316L542 320L522 325ZM613 534L634 525L660 523L647 531ZM899 442L923 429L946 428L911 442ZM952 424L966 415L962 423ZM1022 550L1046 542L1062 544L1040 552ZM1068 542L1091 534L1109 536L1090 541Z"/>
<path fill="#46303c" opacity=".18" d="M179 419L165 403L175 398L151 385L180 398L170 404ZM166 404L141 406L129 402L143 404ZM404 400L412 390L399 375L415 389L439 387L414 392ZM554 545L566 531L550 521L573 531ZM565 531L596 527L607 517L599 529ZM645 314L628 302L641 293L633 302ZM1127 541L1113 525L1137 514L1118 525L1144 529L1121 529ZM1056 366L1067 353L1063 343L1071 353Z"/>
<path fill="#f3d9bb" opacity=".14" d="M171 405L185 417L219 424L196 422L178 416ZM412 404L442 409L476 412L444 413ZM569 542L594 539L629 537L617 541ZM999 550L1026 557L1070 557L1041 559L1022 558ZM951 430L974 418L966 426ZM541 336L569 333L597 325L573 335Z"/>"""
	# La piel se arruga y se estira en las curvas cerradas. Cada pliegue se afina por los extremos.
	var folds := """M24 509C113 535 228 546 221 515C239 550 93 536 24 509Z
M89 515C147 529 192 528 205 518C200 533 133 533 89 515ZM151 516Q185 519 187 511Q190 523 151 516Z
M769 444C745 478 834 486 889 460C843 492 737 479 769 444ZM785 442C756 468 839 473 879 455C835 479 746 469 785 442Z
M799 440Q772 459 836 460Q769 464 799 440Z"""
	return s + '<path fill="#352837" opacity=".18" d="%s"/><path fill="#e1cbc0" opacity=".23" transform="translate(0 -3)" d="%s"/></g>' % [folds, folds]


static func _flow(d: String, thickness: float) -> String:
	return '<path fill="url(#under)" transform="translate(3 %.1f)" d="%sZ"/><path fill="url(#under)" transform="translate(0 %.1f)" d="%sZ"/><path fill="url(#crust)" d="%sZ"/>' % [thickness * 1.42, d, thickness, d, d]


## Vetas de óxido que cruzan la roca, partidas en ramas finas. Color de brasa apagada, nunca luz.
func _veins() -> String:
	var wide := ""
	var thin := ""
	for i in 7:
		var p := Vector2(-170.0 + i * 232.0 + rng.randf_range(-70, 70), rng.randf_range(228, 520))
		var way := 1.0 if rng.randf() < 0.5 else -1.0
		wide += "M%.1f %.1f" % [p.x, p.y]
		for j in 6:
			var k := depth(p.y)
			p += Vector2(way * rng.randf_range(16, 42), rng.randf_range(-3, 13)) * k
			wide += "L%.1f %.1f" % [p.x, p.y]
			if j % 2 == 1:
				thin += "M%.1f %.1fl%.1f %.1fl%.1f %.1f" % [p.x, p.y, way * 15 * k, -7 * k, way * rng.randf_range(8, 20) * k, 2 * k]
	return '<g fill="none" stroke="#8e4a3a" stroke-linecap="round" stroke-linejoin="round"><path stroke-width="3" opacity=".22" d="%s"/><path stroke-width="1.8" opacity=".20" d="%s"/><path stroke="#e3b9a4" stroke-width="1.4" opacity=".26" transform="translate(0 2.2)" d="%s"/></g>' % [wide, thin, wide]


## Ceniza que el viento ha dejado en bandas, y corros de poros y lascas con calvas entre medias.
func _groups() -> String:
	var s := ""
	for i in 9:
		var y: float = [216.0, 224.0, 250.0, 296.0, 352.0, 416.0, 486.0, 552.0, 574.0][i] + rng.randf_range(-5, 5)
		var x := fposmod(i * 547.0 + rng.randf_range(-120, 120), 1500.0) - 180.0
		var k := depth(y)
		var w := rng.randf_range(120, 210) * k * (1.5 if i < 2 or i > 6 else 1.0)
		var h := 9.0 * k
		s += '<g fill="#d9cbc8" transform="translate(%.1f %.1f)"><path opacity=".13" d="M%.1f 0Q%.1f %.1f %.1f %.1fT%.1f %.1fT%.1f 0Q%.1f %.1f %.1f %.1fT%.1f 0Z"/><path opacity=".11" d="M%.1f 1Q%.1f %.1f 0 %.1fT%.1f 0Q%.1f %.1f %.1f 1Z"/></g>' % [
				x, y, -w, -w * 0.7, -h * 1.3, -w * 0.25, -h * 0.7, w * 0.35, -h * 0.9, w, w * 0.6, h * 1.1, w * 0.1, h * 0.6, -w, -w * 0.6, -w * 0.3, -h, -h * 0.4, w * 0.6, w * 0.1, h * 0.8, -w * 0.6]
		for j in 5:
			s += stand(["pores", "chip"][j % 2], x + rng.randf_range(-w, w) * 0.9 + 60 * k, y + rng.randf_range(-14, 30) * k, rng.randf_range(0.65, 1.1), rng.randf() < 0.5)
	return s


## Roca medio enterrada: un labio de `soil` le tapa siempre la base.
func _rock(x: float, y: float, k: float, soil: String) -> String:
	var w := depth(y) * k
	return contact(x, y, 50 * w) + _boulder(x, y, w, rng.randi() % 3) + _lap(x, y, 34 * w, 4.0 * w, soil)


## El contorno no crece con la piedra: 2 en la otra orilla y 3,4 en la cercana.
static func _boulder(x: float, y: float, w: float, kind: int) -> String:
	var shape: Array = BOULDERS[kind]
	return '<g transform="translate(%.1f %.1f) scale(%.3f)" stroke-linejoin="round"><path fill="%s" stroke="#2b1e26" stroke-width="%.2f" d="%s"/><path fill="%s" stroke="none" d="%s"/><path fill="%s" stroke="none" d="%s"/></g>' % [
			x, y, w, STONE.mid, (3.4 if y > 590 else 1.8) / w, shape[0], "#978b8f", shape[1], STONE.dark, shape[2]]


## Labio de tierra que tapa la base de lo que nace en (x, y): `half` es medio ancho y `high`, cuánto sube.
static func _lap(x: float, y: float, half: float, high: float, soil: String) -> String:
	return '<path fill="%s" stroke="none" d="M%.1f %.1fq%.1f %.1f %.1f %.1ft%.1f %.1ft%.1f %.1ft%.1f %.1fq%.1f %.1f %.1f 0z"/>' % [
			soil, x - half, y + 1, half * 0.2, -high * 1.5, half * 0.5, -high, half * 0.5, high * 0.35, half * 0.5, -high * 0.3, half * 0.5, high * 0.95, -half, high * 1.1, -half * 2.0]


## Centro de la colada grande a la altura `y` del campo. Repite la cuenta de `flow` en el shader de la ladera.
func _flow_x(y: float) -> float:
	var p := (y - CONE_BASE + 121.0) / 124.0
	return _cone_x - 16.0 * _side - 58.0 * _side * pow(p, 1.3) + 6.0 * sin(p * 8.0 - 16.0 * _side)


## Tramo de la orilla lejana entre `a` y `b`.
func _bank(a: float, b: float) -> String:
	var tops := ""
	var mids := ""
	var lows := ""
	var n := ceili((b - a) / 30.0)
	for i in n + 1:
		var x := lerpf(a, b, float(i) / n)
		tops += "L%.1f %.1f" % [x, 173.0 + 2.6 * sin(x * 0.012) + 1.4 * sin(x * 0.047)]
		mids += "L%.1f %.1f" % [x, 181.0 + 1.6 * sin(x * 0.019) + 1.0 * sin(x * 0.06)]
		x = lerpf(b, a, float(i) / n)
		lows += "L%.1f %.1f" % [x, 188.0 + 1.3 * sin(x * 0.021) + 0.8 * sin(x * 0.083)]
	return '<path fill="%s" d="M%s%sZ"/><path fill="%s" d="M%s%sZ"/><path fill="none" stroke="#ff9a5a" stroke-opacity=".6" stroke-width="1.6" d="M%s"/>' % [
			_p.bank[0], tops.substr(1), lows, _p.bank[1], mids.substr(1), lows, lows.substr(1)]


func _far_bank() -> String:
	var mouth := _flow_x(177.0) if turn == 1 else -9999.0 # Por aquí llega la colada al río.
	var s := ""
	if turn == 1:
		s += _bank(-206, mouth - 19) + _bank(mouth + 19, 1358)
		# Al entrar en el río la colada se abre en abanico y muerde las dos orillas.
		s += '<g transform="translate(%.1f 0)"><path fill="#ff8a35" d="M-20 174L-21 181Q-24 187 -44 191Q0 203 44 191Q24 187 21 181L20 174Z"/><path fill="#ffcc66" d="M-15 174L-16 181Q-18 187 -30 190Q0 198 30 190Q18 187 16 181L15 174Z"/><path fill="none" stroke="#ff8a35" stroke-width="2" stroke-linecap="round" d="M-9 187Q0 191 11 186"/></g>' % mouth
	else:
		s += _bank(-206, 1358)
	for i in 26:
		var x := rng.randf_range(-190, 1342)
		var rock := _rock(x, rng.randf_range(179, 185), rng.randf_range(0.3, 0.7), _p.bank[1])
		if absf(x - mouth) > 40.0:
			s += rock
	for i in 2:
		var organ := _organ([-150.0, 1290.0][i] + rng.randf_range(-20, 20), 186, .62)
		if _marks[i] == 2: # La mina y el viaducto llegan hasta el borde de la pantalla.
			s += organ
	for i in 2:
		var x := _marks_x[i]
		var out := -1.0 if i == 0 else 1.0
		match _marks[i]:
			0: s += _mine(x, out)
			1: s += _bridge(x, out)
			2: s += _organ(x, 186, 1.0)
	for x in _vents:
		s += contact(x, 184, 48) + '<use xlink:href="#vent" transform="translate(%.0f 184)"/>' % x + _lap(x, 184, 34, 3.2, _p.bank[1])
	return s


## Prismas de basalto fracturados. Las dos aristas delanteras nacen en la rotura de la cima.
func _organ(x: float, y: float, k: float) -> String:
	var s := contact(x, y, 192 * k)
	s += '<g transform="translate(%.1f %.1f) scale(%.2f)" stroke-linejoin="round">' % [x, y, k]
	# De atrás hacia delante. Centro, ancho, altura, inclinación del fuste y desnivel del corte.
	for p: Array in [[-70, 27, 38, -7, -9], [-48, 29, 56, -4, 7], [-22, 36, 76, -6, -13],
			[9, 30, 66, -4, 12], [35, 18, 39, 3, -6], [60, 30, 49, 5, 11],
			[-51, 32, 24, -2, -8], [-15, 23, 45, 3, 10], [14, 33, 28, 4, -4], [53, 27, 18, 7, 7]]:
		s += _prism(p[0], p[1], p[2] * rng.randf_range(.9, 1.08), p[3], p[4], 2.0 / k)
	s += '</g>' + _lap(x, y + 1, 94 * k, 6 * k, _p.bank[1])
	for p: Array in [[-80, .89], [-60, .46], [-28, 1.2], [-41, .56], [-11, .38], [21, .53], [59, 1.12], [80, .74], [68, .47]]:
		s += _rock(x + p[0] * k, y + 1, p[1] * k, _p.bank[1])
	return s


func _prism(x: float, w: float, h: float, lean: float, tilt: float, edge: float) -> String:
	var a := w * rng.randf_range(.19, .43)
	var b := w * rng.randf_range(.62, .83)
	var t := -h - tilt * .5
	var u := t + tilt
	var m := t + tilt * (a / w) + 5.0
	var n := u - tilt * (1.0 - b / w) + rng.randf_range(3, 7)
	var cut := "M0 %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1f" % [t, a, m, b, n, w, u]
	var outline := "M0 %.1fL%.1f %.1fL%.1f %.1fL%.1f %.1fL%.1f 0H%.1fZ" % [t, a, t - 3, b, u - 4, w, u, w - lean, -lean]
	var s := '<g transform="translate(%.1f 0)"><path fill="#66505a" d="%s"/>' % [x + lean - w * .5, outline]
	s += '<path fill="#90747a" d="M0 %.1fL%.1f %.1fL%.1f 0H%.1fZ"/><path fill="#453542" d="M%.1f %.1fL%.1f %.1fL%.1f 0H%.1fZ"/>' % [t, a, m, a - lean, -lean, b, n, w, u, w - lean, b - lean]
	s += '<path fill="#ae8984" d="%sL%.1f %.1fL%.1f %.1fZ"/><path fill="#d5aa94" d="M0 %.1fL%.1f %.1fL%.1f %.1fZ"/>' % [cut, b, u - 4, a, t - 3, t, a, t - 3, a, m]
	if h > 60 and tilt < 0:
		s += '<path fill="#392f3d" d="M%.1f %.1fl-6 10l4 4l-2 9l5 -10l-4 -4l6 -9Z"/>' % [b - 4, n]
	elif tilt > 0 and h > 42:
		s += '<path fill="#493644" d="M%.1f %.1fl6 -5l-3 -8l5 8l-3 4l10 4l-11 -2l-4 6Z"/>' % [a - lean * .5, -h * .48]
	return s + '<path fill="none" stroke="#311f29" stroke-width="%.1f" d="%s"/><path fill="none" stroke="#4b333e" stroke-width="1.3" d="%s"/></g>' % [edge, outline, cut]


## Mina en marcha: la vía sale de la caseta, pasa bajo la tolva del castillete y se va por el borde de la pantalla.
## `out` es el lado de fuera (−1 izquierda, 1 derecha). La rueda gira aparte.
func _mine(x: float, out: float) -> String:
	var head := x + out * 10.0
	var hut := x - out * 44.0
	var s := contact(hut, 187, 64) + contact(head, 187, 56)
	var ties := ""
	for i in 32:
		ties += "M%.1f 189.5h6" % (x + out * (18.0 + i * 13.0) - 3.0)
	s += '<g stroke="#2b1e26" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round" fill="none"><path stroke-width="3" stroke="#4b3136" d="%s"/><path stroke-width="4.400" d="M%.1f 187H%.1f"/><path stroke="#b9a7a6" stroke-width="1.700" d="M%.1f 186.300H%.1f"/>' % [ties, hut, x + out * 440, hut, x + out * 440]
	s += '<g transform="translate(%.1f 187)">' % hut + """<path fill="#a2574a" d="M-24 0V-30L0 -44L24 -30V0Z"/><path fill="#824339" stroke="none" d="M3 -34L22 -22V-2H18V-21H3Z"/><path stroke="#7c3f3a" stroke-width="1.5" d="M-16 -27V-2M-8 -30V-24M0 -32V-3M10 -26V-22"/>
<path fill="#cf7a55" d="M-31 -27L0 -48L31 -27L25 -23L0 -40L-25 -23Z"/><path stroke="#f6af66" stroke-width="1.800" d="M-24 -30L0 -46"/><path fill="#ffc35a" stroke-width="2" d="M-15 -22H-4V-11H-15Z"/><path stroke-width="1.5" d="M-9.500 -22V-11M-15 -16.500H-4"/><path fill="#4b2a32" stroke-width="2" d="M5 0V-19H17V0Z"/></g>"""
	s += '<g transform="translate(%.1f 187)">' % head + """<ellipse cy="0" rx="10" ry="2.600" fill="#2b1e26" stroke="none"/><path stroke-width="1.300" d="M0 -74V-1"/>
<path stroke-width="7.500" d="M-20 0L-3 -72M20 0L3 -72M-14 -26H14M-8 -50H8"/><path stroke="#c98a52" stroke-width="3.400" d="M-20 0L-3 -72M20 0L3 -72M-14 -26H14M-8 -50H8"/><path stroke="#f0b573" stroke-width="1.200" d="M-20 -2L-4 -70"/><path stroke-width="1.400" d="M-15 -23L10 -47M14 -23L-10 -47"/></g>"""
	s += '<path stroke-width="1.6" d="M%.1f 108L%.1f 146"/>' % [head - out * 5, hut + out * 9] # Cable del torno.
	# Tolva que carga la vagoneta.
	s += '<path fill="#8f6a62" d="M%.1f 139L%.1f 156L%.1f 163L%.1f 151Z"/><path stroke="#d9a58c" stroke-width="1.5" d="M%.1f 142L%.1f 157"/><path stroke-width="3" d="M%.1f 162V186"/>' % [
			head + out * 7, head + out * 46, head + out * 43, head + out * 9, head + out * 10, head + out * 42, head + out * 33]
	for i in 2:
		var tub: String = ["#4f7f74", "#b9693f"][i]
		var c := tones(tub)
		s += contact(x + out * (66 + i * 47), 189, 38) + '<g transform="translate(%.1f 187)"><path fill="%s" d="M-17 -18l5 -8l8 3l7 -6l8 5l6 6z"/><path fill="#a3949a" stroke="none" d="M-11 -20l3 -4l5 2zM3 -21l3 -5l4 3z"/><path fill="%s" d="M-21 -19H21L15 -5H-15Z"/><path fill="%s" stroke="none" d="M8 -17H18L13 -7H5Z"/><path stroke="%s" stroke-width="1.800" d="M-17 -16H3"/><circle cx="-9" cy="-3" r="4" fill="#c9b3a6" stroke-width="2"/><circle cx="9" cy="-3" r="4" fill="#c9b3a6" stroke-width="2"/></g>' % [
				x + out * (66 + i * 47), ["#6d6269", "#51464e"][i], c[0], c[1], c[2]]
	s += '<path stroke-width="3" d="M%.1f 184H%.1f"/>' % [x + out * 87, x + out * 92] # Enganche entre vagonetas.
	return s + "</g>"


## Viaducto en ruinas: llega entero desde el borde de la pantalla, se parte y deja un pilar suelto. `out` es el
## lado de fuera (−1 izquierda, 1 derecha); los puntos se dan en `u`, que crece hacia fuera desde la rotura.
func _bridge(x: float, out: float) -> String:
	var at := func(u: float, y: float) -> String: return "%.1f %.1f" % [x + out * u, y]
	var line := func(points: Array) -> String:
		return "M" + "L".join(points.map(func(p: Array) -> String: return at.call(p[0], p[1])))
	var wall := "%sQ%s %s" % [line.call([[430, 136], [9, 136], [16, 143], [11, 148], [21, 154]]), at.call(36, 158), at.call(36, 173)]
	var piers: Array[float] = [-82.0]
	for k in 8:
		var u := 43.0 + 50.0 * k
		piers.append(u)
		wall += "L%s L%s L%sQ%s %sQ%s %s" % [at.call(u - 7, 198), at.call(u + 7, 198), at.call(u + 7, 173), at.call(u + 7, 156), at.call(u + 25, 156), at.call(u + 43, 156), at.call(u + 43, 173)]
	wall += "L%sZ" % at.call(443, 198)
	var stump := "%sQ%s %sL%s L%s L%sQ%s %sL%s L%s L%sZ" % [line.call([[-56, 136], [-61, 143], [-57, 149], [-67, 155]]), at.call(-74, 160), at.call(-74, 173), at.call(-74, 198),
			at.call(-90, 198), at.call(-90, 173), at.call(-90, 160), at.call(-97, 156), at.call(-107, 150), at.call(-102, 143), at.call(-108, 136)]
	var s := '<g stroke="#2b1e26" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round" fill="none"><path fill="#a48a84" d="%s"/><path fill="#a48a84" d="%s"/>' % [wall, stump]
	# Sombra bajo el tablero, sillares y luz de la lava en los pies.
	s += '<g stroke="none"><path fill="#5f454f" opacity=".5" d="%sZ%sZ"/>' % [line.call([[430, 137], [11, 137], [15, 142], [430, 142]]), line.call([[-57, 137], [-107, 137], [-103, 142], [-60, 142]])]
	for u in piers:
		var cx := x + out * u
		s += '<path fill="#7b6266" d="M%.1f 172H%.1fV197H%.1fZ"/><path fill="#c9b0a4" d="M%.1f 172h2.400V197h-2.400z"/><path fill="#ff8a3c" opacity=".42" d="M%.1f 186L%.1f 189V197H%.1fZ"/>' % [cx + 1.5, cx + 6, cx + 1.5, cx - 6, cx - 6, cx + 6, cx - 6]
	s += "</g>"
	var joints: String = line.call([[430, 148.5], [25, 148.5]]) + line.call([[-66, 148.5], [-98, 148.5]])
	for i in 30:
		joints += line.call([[30 + i * 14, 143], [30 + i * 14, 148]])
	for u: float in [-70, -82, -95]:
		joints += line.call([[u, 143], [u, 148]])
	s += '<path stroke="#67434a" stroke-width="1.300" opacity=".75" d="%s"/>' % joints
	for k in 7:
		s += '<g transform="translate(%.1f 198) scale(.93 1.05)"><path stroke="#d7afa0" stroke-width="4" d="M-19 -24Q-18 -40 0 -40Q18 -40 19 -24"/><path stroke-width="1.500" d="M-24 -27L-16 -25M-19 -37L-12 -31M19 -37L12 -31M24 -27L16 -25"/><path fill="#e2b892" stroke-width="2" d="M-5 -44H5L3.500 -34H-3.500Z"/></g>' % (x + out * (68 + 50 * k))
	# Tablero, pretil y vía rota.
	s += '<path fill="#c6aca2" d="%sZ"/><path fill="#c6aca2" d="%sZ"/>' % [line.call([[430, 128], [3, 128], [8, 132], [5, 137], [430, 137]]), line.call([[-51, 137], [-54, 132], [-50, 128], [-112, 128], [-108, 133], [-113, 137]])]
	s += '<path stroke="#ffd9b4" stroke-width="1.800" d="%s%s"/>' % [line.call([[428, 130], [10, 130]]), line.call([[-56, 130], [-106, 130]])]
	var ties := ""
	for i in 32:
		ties += line.call([[16 + i * 13, 127], [16 + i * 13, 125]])
	for u: float in [-60, -73, -86, -99]:
		ties += line.call([[u, 127], [u, 125]])
	ties += line.call([[-3, 133], [5, 125]]) + line.call([[-16, 146], [-6, 139]])
	var track := "%sQ%s %sT%s%s" % [line.call([[430, 124], [12, 124]]), at.call(-1, 125), at.call(-9, 137), at.call(-14, 156), line.call([[-46, 121], [-56, 124], [-104, 124], [-118, 129]])]
	s += '<path stroke-width="4.500" d="%s"/><path stroke-width="4" d="%s"/><path stroke="#b98d78" stroke-width="1.600" d="%s"/>' % [ties, track, track]
	# El tramo caído, medio hundido, y rocas al pie de cada pilar.
	s += '<path fill="#8d7472" d="%sZ"/><path fill="#c6aca2" d="%sZ"/><path stroke="#67434a" stroke-width="1.300" d="%s"/>' % [
			line.call([[-46, 199], [-41, 184], [-14, 176], [-3, 187], [4, 199]]), line.call([[-41, 184], [-14, 176], [-12, 181], [-39, 189]]), line.call([[-28, 187], [-25, 198]]) + line.call([[-40, 193], [-6, 189]])]
	for i in piers.size():
		var cx := x + out * piers[i]
		s += '<path fill="%s" stroke-width="2" d="M%.1f 201l3 -8l8 -3l4 5l6 -3l5 9z"/><path fill="%s" stroke="none" d="M%.1f 194l6 -2.500l2 3l-7 2z"/>' % [STONE.mid, cx - 14 + i % 3 * 2, STONE.lit, cx - 10 + i % 3 * 2]
	return s + "</g>"


## Calzada: juntas hexagonales en perspectiva, incompletas para que no parezcan casillas.
func _hexes() -> String:
	var lines := ["", ""]
	var faces := ["", ""]
	var bevel := ""
	var r := 80.0
	var row := 0
	var shift := rng.randf() * TAU
	var v := -60.0
	while v < 2230.0:
		var u := -2000.0 + (r * 0.866 if row % 2 else 0.0)
		while u < 2000.0:
			var mid := ground(u, v)
			if mid.x > -290.0 and mid.x < 1440.0:
				var pts: Array[Vector2] = []
				for k in 6:
					var a := TAU * (k + 0.5) / 6.0
					pts.append(ground(u + cos(a) * r, v + sin(a) * r))
				for k in 3:
					var chance := rng.randf()
					if chance < 0.46:
						lines[int(mid.y > 350.0)] += "M%.1f %.1fL%.1f %.1f" % [pts[k].x, pts[k].y, pts[k + 1].x, pts[k + 1].y]
						if chance < 0.12:
							bevel += "M%.1f %.1fL%.1f %.1f" % [pts[k].x, pts[k].y + 2, pts[k + 1].x, pts[k + 1].y + 2]
				# Tono por zonas grandes: las losas vecinas se parecen y no salen lunares.
				var tone := sin(mid.x * 0.0075 + shift) + sin(mid.y * 0.022 - mid.x * 0.0035 + shift * 2.0) + rng.randf_range(-0.6, 0.6)
				if absf(tone) > 0.7:
					var d := "M%.1f %.1f" % [pts[0].x, pts[0].y]
					for k in range(1, 6):
						d += "L%.1f %.1f" % [pts[k].x, pts[k].y]
					faces[int(tone < 0.0)] += d + "Z"
			u += r * 1.732
		v += r * 1.5
		row += 1
	return '<path fill="#fff" opacity=".07" d="%s"/><path fill="#33222c" opacity=".055" d="%s"/><g fill="none" stroke="#3f343c" stroke-linecap="round"><path stroke-width="1.6" opacity=".09" d="%s"/><path stroke-width="2.3" opacity=".11" d="%s"/><path stroke="#c9bdbe" stroke-width="2" opacity=".12" d="%s"/></g>' % [faces[0], faces[1], lines[0], lines[1], bevel]


## Derrubios de la orilla lejana. Separar las acumulaciones y dejar tramos de río despejados.
func _kerb() -> String:
	var s := ""
	var x := -184.0 + rng.randf_range(0, 110)
	while x < 1350:
		var k := rng.randf_range(.58, 1.1)
		for i in rng.randi_range(1, 4):
			s += _rock(x, rng.randf_range(205, 208), k, _p.ash)
			x += k * rng.randf_range(13, 23)
			k = maxf(.28, k * rng.randf_range(.48, .82))
		x += rng.randf_range(102, 248)
	return s


## Un solo corte de basalto. La orilla retrocede en los derrumbes y la lava entra por las diaclasas abiertas.
func _front_edge() -> String:
	const RIM := "M-210 585L-153 582L-128 588L-98 586L-61 596L-34 587L22 585L43 580L89 583L103 591L155 596L177 589L214 587L245 582L289 585L318 593L368 590L389 580L425 582L450 589L503 586L517 592L537 592L541 589L570 587L584 594L597 593L612 585L649 586L680 581L735 584L756 589L776 586L790 590L805 588L853 593L887 580L923 582L932 587L977 588L995 593L1006 589L1030 591L1042 594L1055 589L1101 584L1124 586L1169 580L1207 584L1245 596L1283 590L1311 592L1362 583"
	const WATER := "M-210 612L-168 615L-109 609L-80 611L-59 601L-28 608L35 615L99 612L115 605L142 603L162 607L201 608L217 614L274 615L286 610L327 607L372 606L401 616L434 613L452 609L494 612L520 609L530 603L541 602L547 596L570 595L578 601L592 601L613 607L647 604L681 614L730 612L768 607L807 616L833 615L859 609L891 612L934 607L953 610L987 605L999 597L1020 596L1028 604L1075 612L1114 611L1129 615L1187 612L1245 602L1296 610L1362 612"
	var foot := WATER.substr(1).split("L")
	foot.reverse()
	var wall := RIM + "L" + "L".join(foot) + "Z"
	var s := '<defs><clipPath id="bank"><path d="%s"/></clipPath></defs><g clip-path="url(#bank)"><path fill="#493440" d="%s"/>' % [wall, wall]
	# Caras a la luz, planos partidos y entrantes en sombra.
	s += """<path fill="#735764" d="M-153 582L-128 588L-98 586L-112 613H-168ZM-34 587L22 585L6 614L-28 610L-43 604ZM43 580L89 583L79 599L42 610L28 602ZM177 589L214 587L206 608H170ZM245 582L289 585L278 610L233 618L236 600ZM318 593L368 590L352 609L322 606ZM389 580L425 582L419 590L425 609L401 616L382 611L377 599ZM450 589L503 586L494 596L483 608L450 611L456 600ZM612 585L649 586L644 605L598 608ZM680 581L735 584L724 597L731 613L681 614L663 596ZM776 586L790 590L805 588L800 609L775 610ZM853 593L887 580L876 602L862 610ZM923 582L932 587L977 588L965 603L934 609ZM1055 589L1101 584L1092 606L1071 613L1040 607ZM1124 586L1169 580L1150 614L1114 611ZM1207 584L1245 596L1224 608L1198 609ZM1283 590L1311 592L1319 613L1286 607Z"/>
<path fill="#352633" d="M-98 586L-61 596L-63 605L-100 611ZM22 585L43 580L28 602L35 615L13 614ZM89 583L103 591L114 605L90 616L79 599ZM214 587L245 582L236 600L233 618L210 613L221 601ZM289 585L318 593L327 607L302 610L280 602ZM368 590L389 580L377 599L382 611L368 606ZM425 582L450 589L456 600L434 613L425 609L419 590ZM503 586L517 592L538 594L525 608L498 614L493 599ZM649 586L680 581L663 596L681 614L656 608L644 605ZM735 584L756 589L750 608L731 613L724 597ZM805 588L853 593L840 610L815 617L800 609ZM887 580L923 582L931 605L893 615L876 602ZM977 588L1006 597L992 605L958 611ZM1101 584L1124 586L1114 611L1092 606ZM1169 580L1207 584L1198 609L1150 614ZM1311 592L1362 583V612H1319Z"/>
<path fill="#a88381" d="M-32 588L21 586L12 592ZM177 590L212 588L202 595L171 598ZM245 584L286 586L273 591L241 594ZM389 582L422 583L414 588L383 593ZM452 590L500 588L476 594L458 594ZM612 586L647 587L633 592L604 595ZM681 583L731 585L720 591L678 590L668 594ZM779 588L790 591L803 589L791 597ZM855 594L885 582L876 592L849 601ZM1055 590L1099 585L1085 592L1047 597ZM1125 587L1167 582L1141 591L1121 592ZM1285 592L1310 593L1293 598Z"/>"""
	s += '<path fill="url(#ember)" d="%s"/>' % wall
	s += '</g><g fill="none" stroke="#291d28" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"><path d="%s"/>' % RIM
	s += """<g clip-path="url(#bank)"><path stroke-width="2.6" d="M-128 589L-136 598L-130 611M-34 587L-43 604M89 584L79 599L90 614M214 588L221 601L211 614M289 585L280 602L286 611M368 590L361 598L371 609M425 583L419 590L425 609L434 614M503 587L493 599L499 612M541 589L547 596M570 587L567 595M649 586L644 605M735 584L724 597L731 613M805 588L800 609L808 617M887 580L876 602L893 614M932 587L939 601L935 608M1055 589L1039 607M1124 586L1114 611M1207 585L1198 609M1311 592L1319 613"/>
<path stroke-width="1.8" d="M245 583L249 592L261 597L268 605M261 597L278 596M389 581L397 590L410 592M493 599L468 603L461 599M680 582L689 591L699 591L705 601M753 589L763 596L760 602M853 594L827 600L820 597M939 601L956 596M1093 586L1082 598L1062 601M1148 584L1144 594L1129 601"/>
<path stroke="#dc4a27" stroke-width="5" d="M-130 615L-136 599L-125 597M90 615L79 600L67 604M286 613L280 602L285 596M435 616L425 609L421 596M425 609L410 605M681 616L670 605L677 600M807 617L800 609L802 600M935 609L939 601L951 598M1114 613L1119 599L1130 600M1318 613L1314 602"/>
<path stroke="#ffbb50" stroke-width="2" d="M-130 615L-136 599M90 615L79 600L70 603M286 613L280 602L283 598M435 616L425 609L422 600M425 609L412 606M681 616L670 605M807 617L800 609L801 603M935 609L939 601L947 599M1114 613L1119 599M1318 613L1315 604"/></g></g>"""
	s += '<path fill="url(#tide)" d="%sV624H-210Z"/><path fill="none" stroke="#ffd070" stroke-width="2.2" stroke-linejoin="round" d="%s"/>' % [WATER, WATER]
	# Lajas caídas en la entrada de dos socavones. La lava cubre su pie.
	s += """<g stroke="#2b1d28" stroke-width="2.8" stroke-linejoin="round"><path fill="#59404b" d="M491 614L497 602L515 599L528 608L533 614ZM525 614L533 606L542 607L550 614ZM958 609L968 599L977 602L985 600L994 609ZM111 611L119 604L133 603L142 611Z"/>
<path stroke="none" fill="#997679" d="M494 610L498 603L514 601L508 606ZM529 612L534 607L540 608ZM963 606L969 601L975 603ZM116 609L120 605L132 605Z"/>
<path stroke="#ff9b43" fill="#ff762b" stroke-width="1.8" d="M487 614Q513 610 526 613T554 613Q537 618 487 614M954 609Q969 606 999 609Q969 613 954 609M108 611Q128 608 146 611Q124 614 108 611"/></g>"""
	return s


## Perfiles de las dos orillas más cercanas.
static func _shore(x: float) -> float:
	return 670.0 + 4.0 * sin(x * 0.013 + 1.0) + 1.8 * sin(x * 0.043)


static func _ledge(x: float) -> float:
	return 715.0 + 4.5 * sin(x * 0.011) + 2.0 * sin(x * 0.037 + 2.0)


static func _ground_line(height: Callable) -> String:
	var d := "M-210 770"
	for i in 80:
		var x := -210.0 + i * 20.0
		d += "L%.0f %.1f" % [x, height.call(x)]
	return d + "V770Z"


func _near_bank() -> String:
	var s := '<path fill="%s" stroke="#2b1e26" stroke-width="4" stroke-linejoin="round" d="M-210 640' % _p.bank[0]
	var x := -210.0
	while x < 1360.0:
		var w := rng.randf_range(38, 118)
		var dy := rng.randf_range(-6, 6)
		s += "L%.0f %.0fL%.0f %.0f" % [x + w * rng.randf_range(.25, .75), 640 + dy, x + w, 640 + rng.randf_range(-4, 4)]
		x += w
	s += 'V770H-210Z"/>'
	# Grupos bajos a ambos lados de los trozos del tapón.
	for anchor: float in [-136, 71, 218, 443, 779, 1246]:
		var cx := anchor + rng.randf_range(-22, 22)
		var k := rng.randf_range(.85, 1.34)
		s += _rock(cx, 656, k, _p.bank[0])
		for j in rng.randi_range(1, 3):
			cx += rng.randf_range(15, 24) * k
			k *= rng.randf_range(.62, .85)
			s += _rock(cx, rng.randf_range(657, 665), k, _p.bank[0])
	s += contact(NEWT_ROCK.x, 652, 104) + """<g transform="translate(%.0f %.0f)" stroke="#2b1e26" stroke-width="3.6" stroke-linejoin="round"><path fill="%s" d="M-50 34L-45 12L-31 1L4 -2L33 2L46 15L51 34Z"/><path stroke="none" fill="%s" d="M-41 12L-30 3L4 0L31 4L12 9L-20 9Z"/><path stroke="none" fill="%s" d="M31 6L43 16L48 32H22L18 15Z"/><path fill="none" stroke-width="1.8" opacity=".6" d="M-24 14L-20 23L-26 31M2 13L6 21"/></g>""" % [NEWT_ROCK.x, NEWT_ROCK.y, STONE.mid, STONE.top, STONE.dark] + _lap(NEWT_ROCK.x, NEWT_ROCK.y + 34, 70, 9, _p.bank[0])
	# Orillas más cercanas, para las ventanas altas. Todo se apoya en la altura que tiene el terreno en su sitio.
	s += '<path fill="%s" d="%s"/>' % [_p.bank[1], _ground_line(_shore)]
	# El interior de las grietas solo asoma en pantallas altas.
	for fissure: Array in [[-122, 1.25], [180, .67], [538, 1.6], [681, .42], [979, .84], [1280, 1.5]]:
		var cx := float(fissure[0]) + rng.randf_range(-42, 42)
		var cy := _shore(cx) + rng.randf_range(13, 23)
		s += '<g transform="translate(%.1f %.1f) scale(%.2f %.2f)">' % [cx, cy, fissure[1], rng.randf_range(.64, 1.14)]
		s += """<ellipse rx="79" ry="12" fill="#ff7a2f" opacity=".12"/>
<path fill="#ff7628" stroke="#2b1e26" stroke-width="2.6" stroke-linejoin="round" d="M-91 1L-56 -4L-21 -1L-4 -8L41 -4L53 1L82 4L46 6L34 2L5 6L-27 4L-52 0Z"/>
<path fill="#ffd071" d="M-27 2L-3 -5L22 -3L8 -2L31 0L6 3ZM35 -2L49 1L42 3Z"/></g>"""
	s += '<path fill="%s" stroke="#2b1e26" stroke-width="3.4" d="%s"/>' % [STONE.dark, _ground_line(_ledge)]
	x = -182
	while x < 1360:
		var size := rng.randf_range(.7, 1.5)
		for j in rng.randi_range(1, 4):
			s += _rock(x, _ledge(x) + rng.randf_range(10, 23), size, STONE.dark)
			x += rng.randf_range(21, 37) * size
			size *= .73
		x += rng.randf_range(106, 260)
	return s


# ================================================================ lo que se mueve

## Punto de la ladera, en las coordenadas del dibujo del cono: `a` de −1 a 1 a lo ancho y `t` de 0 (cráter) a 1 (base).
static func _slope(a: float, t: float) -> Vector2:
	return Vector2(320.0 + a * (52.0 + 264.0 * pow(t, 1.7)), 21.0 + 118.0 * t + 11.0 * (1.0 - a * a) * (1.0 - t))


## Cono de roca: aristas y barrancos que bajan del cráter, con la cara izquierda al sol y la derecha en sombra.
func _mould() -> String:
	var c: Array = _p.cone
	var r := RandomNumberGenerator.new() # Siempre la misma roca: la textura se reaprovecha.
	r.seed = 5
	var left := ""
	var right := ""
	for i in 13:
		var t := i / 12.0
		var bump := r.randf_range(-3.0, 3.0) if i > 0 and i < 12 else 0.0
		var p := _slope(-1, t)
		var q := _slope(1, t)
		left += "L%.1f %.1f" % [p.x + bump, p.y + bump * 0.5]
		right = "L%.1f %.1f" % [q.x + bump, q.y - bump * 0.6] + right
	var s := '<path fill="%s" d="M%s%sZ"/><g stroke="none">' % [c[1], left.substr(1), right]
	# Tres zonas de luz con el borde quebrado, y encima barrancos en cuña que nacen a distinta altura.
	for zone: Array in [[-0.93, -0.34, Color(c[1]).lerp(Color(c[0]), 0.9)], [0.3, 0.965, Color(c[1]).lerp(Color(c[2]), 0.75)]]:
		var there := ""
		var back := ""
		for i in 9:
			var t := i / 8.0
			var p := _slope(float(zone[0]) + r.randf_range(-0.06, 0.06) * float(zone[0] > 0.0), t)
			var q := _slope(float(zone[1]) + r.randf_range(-0.08, 0.08) * float(zone[1] < 0.0), t)
			there += "L%.1f %.1f" % [p.x, p.y]
			back = "L%.1f %.1f" % [q.x, q.y] + back
		s += '<path fill="#%s" d="M%s%sZ"/>' % [(zone[2] as Color).to_html(false), there.substr(1), back]
	for g: Array in [[-0.84, 0.3, 0.07], [-0.68, 0.06, 0.10], [-0.5, 0.42, 0.06], [-0.4, 0.12, 0.09], [-0.2, 0.5, 0.07], [-0.06, 0.08, 0.10], [0.12, 0.34, 0.08], [0.31, 0.05, 0.12], [0.46, 0.46, 0.06], [0.62, 0.16, 0.10], [0.8, 0.38, 0.07]]:
		var ridge := ""
		var gully := ""
		var lit := ""
		var a := float(g[0])
		for i in 7:
			var t := lerpf(float(g[1]), 1.0, i / 6.0)
			a += r.randf_range(-0.022, 0.022)
			var w := float(g[2]) * (0.0 if i == 0 else r.randf_range(0.55, 1.1))
			var p := _slope(a, t)
			var q := _slope(a + w, t)
			ridge += "L%.1f %.1f" % [p.x, p.y]
			gully = "L%.1f %.1f" % [q.x, q.y] + gully
			var o := _slope(a - w * 0.45, t)
			lit = "L%.1f %.1f" % [o.x, o.y] + lit
		var fade := clampf((a + 1.0) * 0.5, 0.0, 1.0)
		s += '<path fill="%s" opacity="%.2f" d="M%s%sZ"/><path fill="%s" opacity="%.2f" d="M%s%sZ"/>' % [c[2], 0.5 + 0.3 * fade, ridge.substr(1), gully, c[3], 0.55 - 0.42 * fade, ridge.substr(1), lit]
	# Repisas de roca, derrubios al pie y calor cerca del cráter.
	for ledge: Array in [[-0.62, 0.62, 46], [-0.3, 0.3, 26], [-0.14, 0.74, 58], [0.2, 0.52, 40], [0.4, 0.8, 52], [0.7, 0.6, 34], [-0.78, 0.86, 40]]:
		var p := _slope(ledge[0], ledge[1])
		var w := float(ledge[2])
		s += '<path fill="%s" opacity=".85" d="M%.1f %.1fl%.1f 5l%.1f -3l%.1f 6l%.1f -4l%.1f -4z"/><path fill="none" stroke="%s" stroke-width="1.8" opacity="%.2f" d="M%.1f %.1fl%.1f -3l%.1f 2l%.1f -4l%.1f 3"/>' % [
				c[2], p.x - w * 0.5, p.y, w * 0.2, w * 0.25, w * 0.2, w * 0.35, -w * 0.1, c[3], 0.95 - 0.5 * (float(ledge[0]) + 1.0) * 0.5, p.x - w * 0.5, p.y, w * 0.2, w * 0.3, w * 0.2, w * 0.2]
	for i in 26:
		var p := _slope(r.randf_range(-0.8, 0.86), r.randf_range(0.8, 0.95))
		var k := r.randf_range(2, 5)
		s += '<path fill="%s" d="M%.1f %.1fl%.1f %.1fl%.1f 1l%.1f %.1fz"/>' % [c[i % 2 * 2 + (1 if p.x > 320 else 0)] if i % 2 == 0 else c[2], p.x - k, p.y, k * 0.6, -k * 0.8, k, k * 0.5, k * 0.7]
	s += '<defs><radialGradient id="hot" gradientUnits="userSpaceOnUse" cx="320" cy="20" r="86"><stop stop-color="#ff8a3c" stop-opacity=".55"/><stop offset="1" stop-color="#ff8a3c" stop-opacity="0"/></radialGradient></defs><path fill="url(#hot)" d="M268 21L232 66L214 90H426L408 66L372 21Z"/></g>'
	# Labio del fondo, pared interior y lava.
	return s + """<path fill="%s" d="M266 24L271 13L281 14L288 6L301 8L311 3L323 7L334 4L345 9L355 7L361 14L370 14L375 24Q320 40 266 24Z"/>
<path stroke="none" fill="%s" d="M272 15L281 15L288 8L300 10L311 5L322 9L300 13L283 18Z"/><path fill="#3f2028" stroke-width="1.6" d="M274 23Q284 11 320 11T367 23Q344 33 320 33T274 23Z"/>
<ellipse stroke="none" cx="320" cy="25" rx="43" ry="7.500" fill="#ff6126"/><ellipse stroke="none" cx="317" cy="26" rx="35" ry="4.600" fill="#ffce59"/>""" % [c[0], c[3]]


## Borde cercano del cráter, que tapa el pie del tapón.
func _lip() -> String:
	var c: Array = _p.cone
	return """<path fill="%s" stroke="none" d="M9 23L20 21L27 27L42 27L52 32L66 30L80 32L88 27L101 26L108 21L120 23L125 32L112 38L98 36L84 44L64 40L47 45L32 37L17 40L3 33Z"/>
<path fill="%s" stroke="none" d="M9 24L20 22L27 28L42 28L51 33L46 43L32 36L17 39L5 33Z"/><path fill="%s" stroke="none" d="M101 27L108 22L119 24L124 32L112 37L98 35L90 31Z"/>
<path stroke-width="2.500" d="M4 33L9 23L20 21L27 27L42 27L52 32L66 30L80 32L88 27L101 26L108 21L120 23L125 32"/><path stroke="#ffab62" stroke-width="1.600" d="M21 24L28 30L41 30L52 35L66 33L80 35L89 30L100 29L107 24"/>""" % [c[1], c[0], c[2]]


## Tapón de roca y costra, con grietas al rojo.
func _plug_svg() -> String:
	return """<path fill="#6b5a62" d="M7 50L10 33L22 26L27 14L43 11L52 4L70 8L78 16L92 20L97 33L104 40L103 52Q84 66 55 66T7 50Z"/>
<g stroke="none"><path fill="#a08d92" d="M12 34L24 27L29 16L43 13L52 6L62 9L48 20L42 32L27 34L20 45L11 46Z"/><path fill="#83717a" d="M48 20L62 9L70 10L77 18L66 27L42 32Z"/><path fill="#4a3a45" d="M77 18L91 22L95 34L102 41L101 51Q88 60 70 63L74 45L66 27Z"/>
<path fill="#ff8a3c" opacity=".55" d="M9 50Q26 63 55 64T102 50L101 57Q82 68 55 68T9 56Z"/></g>
<path stroke="#d9481f" stroke-width="5" d="M57 12L52 22L61 31L54 42L60 52L55 63M61 31L76 35L84 47M54 42L38 45L27 56M76 35L90 32"/><path stroke="#ffd070" stroke-width="2.200" d="M57 14L52 22L61 31L54 42L60 52L56 61M61 31L76 35L83 46M54 42L38 45L29 54M76 35L87 33"/>"""


func build() -> void:
	_smoke()
	_cone.position = Vector2(_cone_x, CONE_BASE)
	far.add_child(_cone)
	sprite(piece("cono", Vector2(640, 142), _mould(), 2.7), Vector2(0, -69), 640, _cone)
	_glow = sprite(FxArt.tex("brillo"), Vector2(0, -118), 175, _cone)
	_glow.modulate = Color("ff9c36")
	if turn == 0:
		_plug = sprite(piece("tapón", Vector2(110, 72), _plug_svg(), 3.2), Vector2.ZERO, 82, _cone)
	sprite(piece("labio", Vector2(128, 48), _lip(), 2.7), Vector2(0, -116), 128, _cone)
	_flank_lava()
	_bombs()
	var lava := "\n".join(["shader_type canvas_item;", "uniform float seconds;", "const vec2 AREA = vec2(%.1f, %.1f);", "const float SCALE = %.2f;", """
void fragment() {
	vec2 p = UV * AREA / SCALE;
	p.x -= seconds * 9.0;
	float w = sin(p.x * 0.021 + sin(p.y * 0.13 + seconds * 0.25) * 1.3) + sin(p.x * 0.052 + p.y * 0.21 - seconds * 0.3) * 0.8;
	vec3 c = mix(vec3(0.80, 0.23, 0.15), vec3(1.0, 0.44, 0.17), smoothstep(-1.02, -0.94, w));
	c = mix(c, vec3(1.0, 0.63, 0.25), smoothstep(0.60, 0.68, w));
	COLOR = vec4(mix(c, vec3(1.0, 0.84, 0.46), smoothstep(1.20, 1.28, w)), 1.0);
}"""])
	surface(RIVER, lava % [RIVER.size.x, RIVER.size.y, 0.5], far)
	surface(MOAT, lava % [MOAT.size.x, MOAT.size.y, 1.0], far)
	motes(piece("costra", Vector2(128, 128), _upside(128, '<path fill="#5b3a40" d="M8 66L26 52L58 56L84 48L118 60L112 72L78 80L52 76L24 80Z"/><path stroke="none" fill="#86605e" d="M20 64L30 56L56 60L44 66ZM66 60L84 53L104 61L82 66Z"/>'), 6.0), 7, """
	float close = step(3.0, i);
	at = vec2(mod(r1 * 1700.0 + seconds * mix(5.0, 10.0, close) * (0.8 + 0.4 * r2), 1700.0) - 270.0, mix(194.0, 628.0 + 5.0 * r2, close) + sin(seconds * 0.8 + i) * 1.2);
	size = mix(26.0, 46.0 + 22.0 * r2, close);
	turn = sin(seconds * 0.25 + i * 2.0) * 0.05;
""", far)
	motes(piece("burbuja", Vector2(64, 64), _upside(64, '<path fill="#ffa54a" d="M6 46A26 26 0 0 1 58 46Q32 56 6 46Z"/><path stroke="none" fill="#ffe08a" d="M15 38Q18 26 30 24Q22 32 22 40Z"/>'), 5.0), 4, """
	float n = seconds * (0.16 + 0.07 * r2) + r1;
	float k = fract(n);
	at = vec2(rnd(i + floor(n)) * 1500.0 - 180.0, 627.0);
	size = 24.0 * smoothstep(0.0, 0.75, k) * (1.0 - smoothstep(0.92, 1.0, k));
""", far)
	_steam()
	if turn == 1:
		for i in 3: # Los trozos del tapón, a la deriva.
			_chunks.append(sprite(piece("trozo%d" % (i % 2), Vector2(120, 62), [
				"""<path fill="#6b5a62" d="M8 44L15 27L34 21L45 9L68 7L84 17L104 25L113 43Q92 54 60 54T8 44Z"/><path stroke="none" fill="#a08d92" d="M16 29L35 23L46 11L67 9L52 21L44 29L20 35Z"/><path stroke="none" fill="#4a3a45" d="M84 19L103 27L111 43Q98 50 78 51L82 36L72 27Z"/><path stroke="#d9481f" stroke-width="5" d="M52 21L58 33L52 48M58 33L82 36"/><path stroke="#ffd070" stroke-width="2.200" d="M52 21L58 33L52 48M58 33L80 36"/>""",
				"""<path fill="#5d4d56" d="M10 45L22 30L40 27L56 16L79 20L98 33L112 45Q90 54 60 54T10 45Z"/><path stroke="none" fill="#93808a" d="M23 32L41 29L56 18L77 21L60 29L38 36L22 38Z"/><path stroke="none" fill="#41323d" d="M79 22L97 34L109 45Q96 50 80 51L76 36Z"/><path stroke="#d9481f" stroke-width="5" d="M60 29L68 40L62 50"/><path stroke="#ffd070" stroke-width="2.200" d="M60 29L68 40L62 50"/>""",
			][i % 2] + '<path stroke="none" fill="#fa6e29" d="M2 46Q12 41 22 47T46 50T74 49T98 45T118 47Q110 58 60 60T2 46Z"/><path stroke="#ffdd70" stroke-width="2.500" d="M18 51Q34 55 50 54M70 55L92 51"/>', 3.4), Vector2.ZERO, [84.0, 66.0, 54.0][i], near))
	_salamander()
	for i in 2:
		if _marks[i] == 0:
			_wheel = sprite(piece("polea", Vector2(80, 80), '<circle cx="40" cy="40" r="32" stroke-width="16"/><circle cx="40" cy="40" r="32" stroke="#d9a066" stroke-width="7"/><path stroke-width="7" d="M40 10V70M14 25L66 55M14 55L66 25"/><circle cx="40" cy="40" r="7" fill="#d9a066"/>'), Vector2(_marks_x[i] + (-10.0 if i == 0 else 10.0), 111), 27, near)
	# Ceniza que cae y ascuas que suben desde la orilla cercana.
	motes(FxArt.tex("disco"), 23 if turn == 1 else 19, """
	if (i >= 9.0) {
		float fall = mod(r2 * 720.0 + seconds * (13.0 + 9.0 * r1), 760.0);
		at = vec2(mod(r1 * 1560.0 + seconds * 9.0 + sin(seconds * 0.6 + i) * 22.0, 1560.0) - 200.0, fall - 105.0);
		size = 2.2 + 2.6 * r2;
		alpha = 0.55;
		COLOR.rgb = vec3(0.86, 0.81, 0.8);
	} else {
		float k = fract(seconds * (0.07 + 0.05 * r2) + r1);
		at = vec2(r2 * 1560.0 - 200.0 + sin(seconds * 0.7 + i * 1.9) * 18.0, 622.0 - k * (60.0 + 130.0 * r1));
		size = (4.4 + 2.2 * r1) * (1.0 - k * 0.7);
		alpha = smoothstep(0.0, 0.1, k) * (1.0 - k);
		COLOR.rgb = vec3(1.0, 0.69, 0.29);
	}
""", near)


## `motes` pinta sus cuadros con el eje vertical invertido: las piezas con arriba y abajo se dibujan del revés.
static func _upside(high: int, body: String) -> String:
	return '<g transform="matrix(1 0 0 -1 0 %d)">%s</g>' % [high, body]


## Voluta de humo con varios lóbulos y la sombra abajo a la derecha, para teñirla. Contorno fino: crece mucho.
static func _puff() -> Texture2D:
	const LOBES := [[64, 60, 40], [32, 68, 25], [96, 72, 25], [48, 36, 25], [80, 38, 24], [62, 88, 27]]
	var layers := ["", "", ""]
	for l: Array in LOBES:
		layers[0] += '<circle cx="%d" cy="%d" r="%d"/>' % l
		layers[1] += '<circle cx="%d" cy="%d" r="%d"/>' % [l[0] - 3, l[1] - 4, l[2] - 4]
		layers[2] += '<circle cx="%d" cy="%d" r="%.1f"/>' % [l[0] - 8, l[1] - 9, l[2] * 0.58]
	return piece("voluta_lobulada", Vector2(128, 128), _upside(128, '<g fill="#432e3d" stroke="#432e3d" stroke-width="5">%s</g><g stroke="none"><g fill="#b9b0c0">%s</g><g fill="#dcd6e0">%s</g><g fill="#fff">%s</g></g>' % [layers[0], layers[0], layers[1], layers[2]]))


## Una sola pasada de volutas con el perfil ya pintado.
func _smoke() -> void:
	var wind := 300.0 if _cone_x < 576.0 else -300.0
	motes(_puff(), 15, """
	float u = fract(i / 15.0 + seconds * %.3f);
	size = (40.0 + 96.0 * pow(u, 0.8)) * %.2f * (1.0 + 0.05 * sin(seconds * 0.9 - u * 9.0)) * smoothstep(-0.03, 0.05, u);
	at = vec2(%.1f + pow(u, 1.15) * %.1f + sin(i * 2.4) * size * 0.30, 78.0 - pow(u, 1.2) * 300.0);
	COLOR.rgb = mix(COLOR.rgb * vec3(1.35, 0.80, 0.55), COLOR.rgb, smoothstep(0.05, 0.42, u));
""" % [0.028 if turn == 0 else 0.042, 1.4 if turn == 1 else 1.0, _cone_x, wind], far, _p.smoke)


## Coladas de la ladera, en coordenadas del cono (0 en la base).
func _flank_lava() -> void:
	var side := _side
	var list := "s = flow(p, %.1f, %.1f, 5.0, 0.46);" % [-16.0 * side, -30.0 * side]
	if turn == 1:
		list = "s = flow(p, %.1f, %.1f, 10.0, 1.08); s = max(s, flow(p, %.1f, %.1f, 5.5, 0.74)); s = max(s, flow(p, %.1f, %.1f, 4.5, 0.42));" % [-16.0 * side, -58.0 * side, 26.0 * side, 74.0 * side, 6.0 * side, 26.0 * side]
	surface(Rect2(-160, -121, 320, 124), """shader_type canvas_item;
uniform float seconds;
float flow(vec2 p, float x0, float lean, float w, float reach) {
	float mid = x0 + lean * pow(p.y, 1.3) + 6.0 * sin(p.y * 8.0 + x0);
	float wide = w * (0.65 + 1.5 * p.y) * sqrt(clamp((reach - p.y) / 0.10, 0.0, 1.0));
	return p.y > reach ? -99.0 : wide - abs(p.x - mid) - 2.6 * (1.0 - smoothstep(0.0, 1.5, wide));
}
void fragment() {
	vec2 p = vec2(UV.x * 320.0 - 160.0, UV.y);
	float s = 0.0;
	%s
	float beat = sin(p.y * 26.0 - seconds * 1.5 + sin(p.x * 0.16) * 1.2);
	vec3 c = mix(vec3(0.17, 0.10, 0.14), vec3(0.86, 0.27, 0.15), smoothstep(-0.6, 0.4, s));
	c = mix(c, vec3(1.0, 0.48, 0.18), smoothstep(1.2, 2.2, s));
	c = mix(c, vec3(1.0, 0.80, 0.40), smoothstep(3.0, 4.0, s + beat * 1.6));
	COLOR = vec4(c, smoothstep(-2.8, -1.8, s) * step(-90.0, s) * smoothstep(%.2f, %.2f, UV.y));
}""" % ([list] + ([0.03, 0.06] if turn == 1 else [0.08, 0.10])), _cone)


## Rocas incandescentes con arco balístico; cada lanzamiento sale distinto. La estela repite la misma cuenta con retraso.
func _bombs() -> void:
	var throw := rng.randi_range(0, 90)
	# Con el tapón puesto solo saltan cuando el gas lo levanta; en erupción, sin parar.
	var clock := "seconds / period + rnd(id * 2.3 + 0.9)" if turn == 1 else "(seconds - %.2f - 0.11 * id) / period" % (BURST + 0.12)
	var arc := """
	float id = floor(i / %s);
	float period = %s;
	float n = CLOCK;
	float k = floor(n) + %d.0;
	float t = fract(n) * period - %s;
	vec2 v = vec2((rnd(id * 3.1 + k) - 0.5) * 170.0, -78.0 - 42.0 * rnd(id * 7.7 + k * 1.9));
	at = vec2(%.1f + sign(v.x) * SIDE, 70.0) + v * t + vec2(0.0, 27.0 * t * t);
	float slope = 71.0 + 118.0 * pow(clamp((abs(at.x - %.1f) - 52.0) / 264.0, 0.0, 1.0), 0.588);
	float air = step(0.0, t) * (1.0 - smoothstep(166.0, 181.0, at.y)) * (1.0 - smoothstep(slope - 5.0, slope + 3.0, at.y));
""".replace("CLOCK", clock)
	arc = arc.replace("SIDE", "39.0" if turn == 0 else "0.0")
	var period := "4.6 + 2.5 * rnd(id + 0.3)" if turn == 1 else "%.1f" % CYCLE
	var spray := """
	float t = fract(seconds * 0.42 + i / 9.0) * 2.4;
	float release = smoothstep(0.0, 0.45, mod(seconds, %.1f) - %.1f) * (1.0 - smoothstep(0.85, 1.6, mod(seconds, %.1f) - %.1f));
	at = vec2(%.1f + (r1 - 0.5) * 62.0 * t + (r2 - 0.5) * 30.0, 72.0 - (48.0 + 28.0 * r2 + 19.0 * release) * t + 34.0 * t * t);
	size = (10.0 - 2.6 * t) * step(at.y, 76.0);
	COLOR.rgb = mix(vec3(1.0, 0.86, 0.5), vec3(1.0, 0.42, 0.18), t / 2.4);
""" % [CYCLE, BURST, CYCLE, BURST, _cone_x]
	var trails := arc % ["3.0", period, throw, "0.11 * (mod(i, 3.0) + 1.0)", _cone_x, _cone_x] + "	size = air * (8.5 - 1.5 * mod(i, 3.0));\n	alpha = 0.85 - 0.18 * mod(i, 3.0);\n"
	motes(FxArt.tex("disco"), 21 if turn == 1 else 12, "if (i < 12.0) {" + trails + "} else {" + spray + "}", far, Color("ff9a45"))
	motes(piece("bomba", Vector2(64, 64), _upside(64, '<path fill="#e8502c" d="M12 22L30 7L53 17L58 41L38 57L13 48Z"/><path stroke="none" fill="#ffb24d" d="M18 25L31 13L48 21L36 32Z"/><path stroke="none" fill="#8d2f2c" d="M36 38L52 28L53 40L38 52Z"/>'), 6.0), 4, arc % ["1.0", period, throw, "0.0", _cone_x, _cone_x] + "	size = air * 14.0;\n	turn = t * 2.2;\n", far)


## Fumarolas de los flancos: soplan por turnos y, justo antes de que salte el tapón, las dos a la vez. Con el tapón
## puesto, seis volutas más salen por debajo cuando se levanta.
func _steam() -> void:
	motes(_puff(), 18 if turn == 0 else 12, """
	float since = mod(seconds, %.1f) - %.1f;
	if (i < 12.0) {
		float who = mod(i, 2.0);
		float k = fract(floor(i / 2.0) / 6.0 + seconds * 0.16);
		float blow = 0.35 + 0.56 * smoothstep(-0.3, 0.6, sin(seconds * 0.38 + who * 3.14 - k * 1.5)) + 0.7 * smoothstep(-2.2, -0.4, since) * (1.0 - smoothstep(0.6, 2.6, since));
		at = vec2(mix(%.1f, %.1f, who) + sin(i * 2.1 + k * 3.0) * 7.0 * k, 165.0 - k * 58.0 * blow);
		size = (8.0 + 24.0 * k) * min(blow, 1.25) * (1.0 - smoothstep(0.72, 1.0, k));
	} else {
		float step3 = mod(i, 3.0);
		float k = clamp((since - 0.05 - 0.22 * step3) / 1.7, 0.0, 1.0);
		float side = i < 15.0 ? -1.0 : 1.0;
		at = vec2(%.1f + side * (34.0 + 50.0 * sqrt(k)), 71.0 - k * (16.0 + 9.0 * step3));
		size = (12.0 + 30.0 * k) * smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.55, 1.0, k));
	}
""" % [CYCLE, BURST, _vents[0], _vents[1], _cone_x], near, Color("e6d5cf"))


## Salamandra al calor de la lava. En la primera ronda descansa en su piedra; en la segunda navega en un trozo de tapón.
func _salamander() -> void:
	const EYES := [
		'<circle cx="25" cy="25" r="8.500" fill="#fff3cf" stroke-width="3"/><circle cx="23" cy="26" r="4" fill="#241b30" stroke="none"/><circle cx="21.500" cy="24" r="1.500" fill="#fff" stroke="none"/><path stroke-width="2.500" d="M7 40Q14 45 24 42"/>',
		'<path stroke-width="3" d="M18 26Q25 31 32 26M7 40Q14 45 24 42"/>',
		'<circle cx="25" cy="24" r="11" fill="#fff3cf" stroke-width="3"/><circle cx="25" cy="24" r="3" fill="#241b30" stroke="none"/><ellipse cx="13" cy="42" rx="4" ry="3" fill="#7a2f35" stroke-width="2.500"/>',
	]
	for eyes: String in EYES:
		_newt_looks.append(piece("salamandra", Vector2(130, 72), """<path stroke-width="15" d="M84 50Q108 56 117 44Q124 30 112 27Q103 27 106 35"/><path stroke="#4a4152" stroke-width="8" d="M84 50Q108 56 117 44Q124 30 112 27Q103 27 106 35"/>
<path fill="#393140" stroke-width="4" d="M50 52L45 63H57L62 53ZM85 52L84 63H96L95 51Z"/>
<path fill="#4a4152" stroke-width="4" d="M4 38Q3 24 16 18Q22 12 31 15Q42 18 45 28Q64 24 82 32Q97 40 93 52Q86 60 60 58Q46 58 40 49Q28 53 14 49Q4 46 4 38Z"/>
<path stroke="none" fill="#6f647a" d="M48 32Q64 28 79 35Q70 35 50 38Z"/><path stroke="none" fill="#e8b27a" d="M10 45Q24 48 39 44Q46 54 62 54Q50 57 40 48Q24 53 10 45Z"/>
<g stroke="none" fill="#ffb63d"><ellipse cx="56" cy="38" rx="6" ry="4.500"/><ellipse cx="73" cy="42" rx="7" ry="5"/><ellipse cx="66" cy="52" rx="4" ry="2.500"/><ellipse cx="87" cy="48" rx="3.500" ry="4"/><ellipse cx="38" cy="32" rx="3.500" ry="3"/></g>
<path stroke-width="4" fill="#4a4152" d="M42 48Q38 56 31 60L27 64H46L53 53ZM80 50Q82 58 76 64H95L93 50Z"/>""" + eyes, 4.0))
	_newt = sprite(_newt_looks[0], NEWT_ROCK, 47, near)
	_newt.offset.y = -31 # Se estira y se encoge desde las patas.


func move(_delta: float) -> void:
	var breath := sin(time * 0.9)
	var since := fposmod(time, CYCLE) - BURST
	var pressure := beat(CYCLE, BURST - 2.4, 2.2, 1.0, 1.6)
	var lift := beat(CYCLE, BURST, 0.3, 1.1, 0.32)
	_cone.scale = Vector2(1.0 - breath * 0.003, 1.0 + breath * 0.008 + pressure * 0.018)
	_glow.modulate.a = 0.42 + 0.14 * breath + pressure * 0.4
	if _plug: # Tiembla cada vez más, se sostiene sobre el gas y cae con un rebote.
		var drop := since - 1.72
		var bounce := absf(sin(drop * 10.5)) * maxf(1.0 - drop / 0.6, 0.0) * 3.5 if drop > 0.0 else 0.0
		var shake := pressure * (1.0 - lift)
		_plug.position = Vector2(shake * 1.3 * sin(time * 15.0), -128.0 - shake * 1.5 - lift * (15.0 + 1.5 * sin(time * 7.0)) - bounce)
		_plug.rotation = shake * 0.03 * sin(time * 12.0) + lift * (0.1 + 0.05 * sin(time * 5.0))
		_plug.modulate = Color.WHITE * (1.0 + 0.18 * pressure)
		_plug.modulate.a = 1.0
	for i in _chunks.size():
		var chunk := _chunks[i]
		chunk.position = Vector2(FLOATS[i] + 22.0 * sin(time * (0.17 + 0.03 * i) + i * 2.0), 615.0 + 1.6 * sin(time * 1.2 + i * 1.7))
		chunk.rotation = 0.05 * sin(time * 0.8 + i * 2.3)
	# La salamandra parpadea; con el estallido se agacha con los ojos como platos y luego se va estirando.
	var fright := beat(CYCLE, BURST + 0.15, 0.2, 1.9, 1.3)
	_newt.texture = _newt_looks[2 if fright > 0.5 else int(fposmod(time + 1.0, 4.3) < 0.16)]
	_newt.scale = Vector2(1.0 + 0.05 * fright, 1.0 + 0.02 * sin(time * 1.7) - 0.17 * fright) * 47.0 / 130.0
	_newt.position = _chunks[0].position + Vector2(-3, -10) if _chunks else NEWT_ROCK + Vector2(2, 2)
	_newt.rotation = _chunks[0].rotation if _chunks else 0.0
	if _wheel:
		_wheel.rotation = time * 0.35
