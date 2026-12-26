extends RefCounted
## Catálogo de ilustraciones compartido por el Códice, las cartas y el inventario.
## Coordenadas en una mesa de 100 × 100. Guía y prueba en _dev/docs/ARTE_CODICE.md.

const INK := "211929"
const STEEL := "596787"
const PALE := "c4e7ef"
const SUN := "ffc440"
const FLAME := "ff7a37"
const RED := "ed4751"
const VIOLET := "a37de9"
const SEA := "3bd3df"
const TEAL := "208493"
const LEAF := "94c951"
const WHITE := "fff6da"
const LIGHT := "fff2a1"
static var _cache: Dictionary[String, Texture2D] = {}


static func for_entry(entry: Resource) -> Texture2D:
	if entry is WeaponData:
		return entry.get_icon()
	return icon(entry.id) if entry else null


static func icon(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var body := _art(id)
	if body.is_empty():
		push_warning("Falta ilustración para %s" % id)
		return null
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" viewBox="-4 -4 108 108"><g stroke="#%s" stroke-width="4.3" stroke-linecap="round" stroke-linejoin="round" fill="none">%s</g></svg>' % [INK, body]
	var img := Image.new()
	if img.load_svg_from_string(svg, 2.56) != OK:
		push_error("SVG no válido para %s" % id)
		return null
	img.fix_alpha_edges()
	img.generate_mipmaps()
	_cache[id] = ImageTexture.create_from_image(img)
	return _cache[id]


static func _p(color: String, path: String) -> String:
	return '<path fill="#%s" d="%s"/>' % [color, path]


static func _fill(color: String, path: String) -> String:
	return '<path fill="#%s" stroke="none" d="%s"/>' % [color, path]


static func _line(path: String, color := INK, width := 4) -> String:
	return '<path stroke="#%s" stroke-width="%d" d="%s"/>' % [color, width, path]


static func _dot(x: int, y: int, r: int, color: String, edge := 4) -> String:
	return '<circle cx="%d" cy="%d" r="%d" fill="#%s" stroke-width="%d"/>' % [x, y, r, color, edge]


static func _at(art: String, x: int, y: int, scale := 1.0, angle := 0) -> String:
	return '<g transform="translate(%d %d) rotate(%d) scale(%s) translate(-50 -50)">%s</g>' % [x, y, angle, str(scale), art]


# Piezas comunes. Los símbolos se dibujan completos alrededor de (50, 50).
static func _bolt() -> String:
	return _p(SUN, "M53 7L16 57H43L35 94L84 36H55L70 7Z") + _fill(LIGHT,"M56 11L31 48L53 42L47 50H27Z")


static func _star() -> String:
	return _p(SUN,"M50 9L63 36L92 40L71 60L76 89L50 75L24 89L29 60L8 40L37 36Z") + _fill(LIGHT,"M50 17V51L19 44L40 40Z")


static func _spark() -> String:
	return _p(SUN,"M50 7L62 38L93 50L62 62L50 93L38 62L7 50L38 38Z")


static func _blast() -> String:
	return _p(FLAME,"M11 20L40 31L50 6L60 30L87 14L76 42L95 55L71 62L80 89L55 76L36 94L32 71L5 73L23 49Z") + _fill(LIGHT,"M30 40L47 47L51 30L58 45L70 38L62 56L69 69L51 62L38 75L38 59L23 59L37 51Z")


static func _shield(color := SEA) -> String:
	var shade := "247d8c" if color == SEA else ("4f7b37" if color == LEAF else "485c7a")
	return _p(color,"M50 7Q67 18 88 18L85 53Q80 80 50 94Q20 80 15 53L12 18Q33 18 50 7Z") + _fill(shade,"M50 13Q66 22 83 22L80 52Q76 76 50 88Z") + _fill("ffffff","M20 24Q35 24 48 15L23 52Z") + _fill("344065","M50 25L75 31L72 52Q68 70 50 80Z")


static func _heart(color := RED) -> String:
	return _p(color,"M50 89Q8 60 8 35C8 13 34 3 50 24C66 3 92 13 92 35Q92 60 50 89Z") + _fill("af374f","M49 83Q79 55 88 31Q92 52 49 83") + _line("M19 36Q20 24 32 23",WHITE,6)


static func _cross(color := WHITE) -> String:
	return _p(color,"M37 9H63V37H91V63H63V91H37V63H9V37H37Z")


static func _mag() -> String:
	return _p(SUN,"M30 20V11Q30 5 38 5H64Q75 6 76 20Z") + _p(STEEL,"M25 17H74Q70 46 86 79L40 93Q24 55 25 17Z") + _line("M36 29Q37 51 46 71",PALE,5) + _line("M60 26Q58 39 68 65M39 82L80 70")


static func _bullet(tip := RED) -> String:
	return _p(tip,"M33 46Q31 20 50 7Q69 20 67 46Z") + _p(SUN,"M30 41H70V89Q50 94 30 89Z") + _fill(FLAME,"M55 44H67V87L55 89Z") + _line("M41 32L47 21M40 50V69",WHITE,5) + _line("M30 78H69")


static func _skull() -> String:
	return _p(WHITE,"M28 66Q8 63 10 39C13 -2 87 -2 90 39Q92 63 72 66L69 83Q50 90 31 83Z") + _fill("decaa0","M65 15Q93 41 65 61L63 82L67 81L70 63Q99 49 77 23Z") + _dot(33,46,10,INK,0) + _dot(67,46,10,INK,0) + _fill(INK,"M50 51L44 62H56Z") + _line("M43 75V84M57 75V84")


static func _ghost() -> String:
	return _p("afeff1","M12 85V42C12 -5 88 -5 88 42V85L72 73L57 91L41 75L25 88L22 77Z") + _fill("63c4db","M71 21Q91 62 37 66L56 86L72 68L85 79V39Z") + _dot(39,44,6,INK,0) + _dot(67,44,6,INK,0) + _line("M24 37Q24 22 42 19",WHITE,5)


static func _eye() -> String:
	return _p(WHITE,"M6 48Q50 -3 94 48Q50 99 6 48Z") + _fill("cde0ea","M14 46Q50 10 86 46Q50 24 14 46Z") + _dot(50,48,20,TEAL) + _dot(50,48,15,SEA,0) + _dot(50,48,9,INK,0) + _dot(43,40,5,WHITE,0)


static func _boot() -> String:
	return _p("ad5f3b","M24 11H61L58 42Q58 52 83 58Q94 62 91 81H10L12 57L21 45Z") + _fill("7c3f26","M54 27L58 44Q61 56 88 64L87 74H14L17 64Q44 63 54 27Z") + _p("544058","M11 73L90 71L92 84L51 88L43 83H34L29 88H9Z") + _p(SUN,"M21 11H65V27H20Z") + _line("M44 38H57M45 47H58M69 61L78 64",WHITE,5)


static func _speed() -> String:
	return _line("M11 34H41M6 51H25M18 67H36",TEAL,6)


static func _arrow(color := SEA) -> String:
	return _p(color,"M9 39H57V19L93 50L57 81V61H9Z") + _line("M19 47H65",WHITE,4)


static func _target() -> String:
	return _dot(50,50,40,RED) + _line("M22 33Q31 19 48 18",LIGHT,4) + _dot(50,50,29,WHITE) + _dot(50,50,17,RED) + _dot(50,50,5,WHITE,0)


static func _helmet(color := LEAF) -> String:
	var shade := "b6c9d6" if color == WHITE else "375849"
	var glint := "ffffff" if color == WHITE else LIGHT
	return _p(color,"M12 62Q9 15 48 15Q85 15 88 61Z") + _fill(shade,"M68 23Q79 44 43 57H85Q84 36 68 23") + _line("M23 45Q29 28 44 26",glint,6) + _p(color,"M7 59Q50 50 93 59V78Q50 69 7 78Z") + _fill(shade,"M52 57Q73 57 90 61V75Q72 71 52 71Z")


static func _clock() -> String:
	return _p(STEEL,"M41 22V7H59V22M69 30L80 16L90 26L79 38") + _dot(50,55,38,SUN) + _fill("d99624","M75 31A36 36 0 0 1 28 82A36 36 0 0 0 75 31Z") + _dot(50,55,27,WHITE) + _line("M32 45Q36 34 48 33",PALE,4) + _line("M49 35V55L64 63",INK,6)


static func _pin() -> String:
	return _p(RED,"M50 94Q16 62 16 40C16 -5 84 -5 84 40Q84 62 50 94Z") + _dot(50,40,14,WHITE) + _line("M26 35L32 24",WHITE,5)


static func _sack() -> String:
	return _p("c89c5f","M19 33Q50 25 81 33L93 27L89 48L94 69L79 65Q52 72 18 66L6 71L12 49L7 28Z") + _line("M23 39H58",LIGHT,5) + _line("M67 52L75 58M76 52L67 58",INK,3)


static func _art(id: String) -> String:
	match id:
		"correccion_tiro":
			return _at(_target(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_arrow(),73,73,0.47,8)
		"a_quemarropa":
			return _at(_bullet(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_blast(),73,73,0.47,8)
		"tirador_paciente":
			return _at(_clock(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_target(),73,73,0.47,8)
		"punto_debil":
			return _at(_skull(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_target(),73,73,0.47,8)
		"fuego_cruzado":
			return _at(_target(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_bullet(),73,73,0.47,8)
		"constitucion":
			return _at(_heart(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_shield(),73,73,0.47,8)
		"respirar_hondo":
			return _at(_heart(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_cross(),73,73,0.47,8)
		"piernas_ligeras":
			return _at(_boot(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_speed(),73,73,0.47,8)
		"rabia_contenida":
			return _at(_heart(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_bolt(),73,73,0.47,8)
		"manos_rapidas":
			return _at(_mag(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_arrow(),73,73,0.47,8)
		"recarga_marcha":
			return _at(_boot(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_mag(),73,73,0.47,8)
		"ataque_oportunidad":
			return _at(_boot(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_bolt(),73,73,0.47,8)
		"bateria_emergencia":
			return _at(_shield(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_bolt(),73,73,0.47,8)
		"reactor_inestable":
			return _at(_blast(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_clock(),73,73,0.47,8)
		"tiempo_bala":
			return _at(_clock(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_bullet(),73,73,0.47,8)
		"cargador_ligero":
			return _at(_mag(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_speed(),73,73,0.47,8)
		"filo_dentado":
			return _at(_skull(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_dot(50,50,31,RED),73,73,0.47,8)
		"polvora_comprimida":
			return _at(_blast(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_bolt(),73,73,0.47,8)
		"casco_acero":
			return _at(_helmet(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_shield(),73,73,0.47,8)
		"placas_desechables":
			return _at(_shield(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_cross(),73,73,0.47,8)
		"escudo_cinetico":
			return _at(_shield(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_boot(),73,73,0.47,8)
		"armadura_reactiva":
			return _at(_shield(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_blast(),73,73,0.47,8)
		"botas_militares":
			return _at(_boot(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_star(),73,73,0.47,8)
		"granada_humo":
			return _at(_ghost(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_dot(50,50,31,STEEL),73,73,0.47,8)
		"bolsa_herramientas":
			return _at(_mag(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_cross(),73,73,0.47,8)
		"dron_vigilancia":
			return _at(_eye(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_target(),73,73,0.47,8)
		"reloj_averiado":
			return _at(_clock(),44,45,0.84,-9) + _dot(73,73,23,WHITE) + _at(_heart(),73,73,0.47,8)
		# Equipo
		"botiquin":
			var kit := _p(STEEL,"M28 28V12H72V28H60V21H40V28Z") + _p(RED,"M17 25H83Q92 25 92 34V77Q92 86 83 86H17Q8 86 8 77V34Q8 25 17 25Z")
			return _at(kit + _fill("bb3146","M11 61Q65 78 89 47V81H11Z") + _line("M16 40V34H30",WHITE,5) + _at(_cross(),50,55,0.56),50,50,1,-9)
		"chaleco_tactico", "blindaje_pesado":
			var heavy := id == "blindaje_pesado"
			var vest := _p(STEEL if heavy else FLAME,"M16 16L37 8Q50 35 63 8L84 16Q70 39 89 45V85L50 92L11 85V45Q30 39 16 16Z")
			if heavy:
				return vest + _p(PALE,"M27 27L50 34L73 27L82 45L72 72L50 82L28 72L18 45Z") + _p("6386ac","M50 34L73 27L82 45L50 58L18 45L27 27Z") + _line("M50 35V56M24 60L50 69L76 60") + _line("M30 35L39 38",WHITE,5)
			return vest + _fill("d45824","M14 75L50 86L86 75V83L50 90L14 83Z") + _line("M50 26V89M27 29L21 47M73 29L79 47") + _p(STEEL,"M16 48H43V75H16ZM57 48H84V75H57Z") + _line("M22 55H36M63 55H78",SUN,5)
		"granada", "granada_cegadora", "granada_gas":
			var shell := _dot(23,23,11,STEEL) + _dot(23,23,5,WHITE,0) + _p("97a9bd","M29 32V12H66L89 56L79 60L58 29Z")
			if id == "granada":
				shell += _p(LEAF,"M28 29H60Q87 69 59 89H29Q1 69 28 29Z") + _fill("578a3d","M57 32Q78 64 56 87H34Q62 74 57 32Z") + _line("M24 55Q23 42 32 35",LIGHT,5) + _line("M21 44H68M17 61H72M21 76H67M37 30Q29 55 37 88M51 30Q59 55 51 88")
			elif id == "granada_cegadora":
				shell += _p(PALE,"M26 29H64V90H26Z") + _line("M27 40H62M27 79H62") + _at(_blast(),45,59,0.62)
			else:
				shell += _p(TEAL,"M24 29H65V90H24Z") + _p(LEAF,"M24 42H65V78H24Z") + _at(_skull(),45,61,0.4)
			return _at(shell,50,50,0.97,12)
		"balas_venenosas", "balas_aturdidoras", "balas_perforantes", "normal":
			var tip := {"balas_venenosas": LEAF, "balas_aturdidoras": SEA, "balas_perforantes": RED, "normal": STEEL}[id] as String
			var pair := _at(_bullet(tip),33,44,0.88,16) + _at(_bullet(tip),65,53,0.88,16)
			match id:
				"balas_venenosas": return pair + _at(_skull(),69,69,0.58,10)
				"balas_aturdidoras": return pair + _at(_bolt(),69,67,0.68,6)
				"balas_perforantes": return pair + _at(_arrow(PALE),70,65,0.67,-35)
			return pair
		"inyector_adrenalina":
			return _at(_line("M50 10V89M35 88H65",INK,6) + _p(PALE,"M34 28H66V74H34Z") + _p(RED,"M34 29H66V56H34Z") + _line("M26 74H74M35 39H45M35 48H42") + _line("M58 34V49",WHITE,4),50,50,1.14,44)
		"mira_telescopica":
			var scope := _p(STEEL,"M10 36H52L75 24V76L52 64H10ZM33 35V22H49V35M9 29H24V71H9Z") + _fill("3f4c69","M12 52H53L73 61V72L52 62H12Z")
			return _at(scope + '<ellipse cx="76" cy="50" rx="15" ry="26" fill="#208493"/><ellipse cx="74" cy="48" rx="11" ry="20" fill="#44caea" stroke="none"/>' + _line("M71 45L77 34M32 42H48",WHITE,5),50,50,0.98,-18)
		# Equipo de campaña: cosas que se plantan en el suelo
		"bote_humo":
			var cloud := _p(WHITE,"M24 52Q3 50 7 33Q10 18 27 21Q33 3 52 8Q70 3 76 20Q94 20 93 37Q92 52 74 52Z") + _fill("c4cbdd","M13 42Q40 50 86 40Q84 49 72 50H26Q16 49 13 42Z") + _line("M31 31Q35 20 46 21",WHITE,5)
			return cloud + _at(_p("97a9bd","M40 34V20H60V34Z") + _p(PALE,"M27 34H73V88Q50 97 27 88Z") + _p(SEA,"M27 50H73V71H27Z") + _fill(TEAL,"M58 52H71V69H58Z") + _line("M36 41V44M36 79V82",WHITE,5),50,61,0.8,8)
		"caja_municion":
			var rounds := ""
			for i in 3:
				rounds += _at(_bullet(FLAME),31 + i * 19,34,0.5,-6 + i * 6)
			return rounds + _p("6f8a45","M10 48H90V90H10Z") + _fill("506932","M12 74H88V88H12Z") + _p(LEAF,"M6 40H94V55H6Z") + _p(STEEL,"M22 40H34V90H22ZM66 40H78V90H66Z") + _p(SUN,"M42 49H58V69H42Z") + _line("M50 55V62")
		"bengala":
			return _at(_blast(),62,31,0.72) + _at(_p(LIGHT,"M42 26L45 14H55L58 26Z") + _p(RED,"M36 26H64V84H36Z") + _fill("a92c46","M53 28H62V82H53Z") + _p(WHITE,"M36 42H64V54H36Z") + _p(STEEL,"M39 84H61L50 98Z") + _line("M43 63V74","ffb3a6",5),44,58,0.86,24)
		"alambre_espino":
			var roll := ""
			for x in [30, 50, 70]:
				var ring := '<ellipse cx="%d" cy="53" rx="17" ry="33"' % x
				roll += ring + ' stroke-width="12"/>' + ring + ' stroke="#%s" stroke-width="5"/>' % PALE
			for at: Array in [[22,22,-20],[50,16,0],[78,22,20],[20,82,200],[50,89,180],[80,82,160],[40,50,-60],[62,56,60]]:
				roll += _at(_p(WHITE,"M50 22L66 66L50 58L34 66Z"),at[0],at[1],0.3,at[2])
			return roll + _p("a86b3c","M4 14L10 5L16 14V94H4ZM84 14L90 5L96 14V94H84Z")
		# Habilidades de daño
		"ruleta_rusa":
			var drum := _dot(50,50,42,STEEL) + _fill("3f4b69","M77 20A40 40 0 0 1 22 79A40 40 0 0 0 77 20Z") + _line("M22 33Q31 19 48 16",PALE,4) + _dot(50,50,8,PALE)
			for i in 6:
				var pos := Vector2(50,50) + Vector2.UP.rotated(i * TAU / 6) * 26
				drum += _dot(roundi(pos.x),roundi(pos.y),11,SUN if i == 0 else "332937")
			return drum + _dot(50,24,5,FLAME,0) + _dot(48,22,2,LIGHT,0)
		"bala_rebote":
			return _line("M11 23L45 79L71 33",INK,12) + _line("M11 23L45 79L71 33",FLAME,6) + _at(_blast(),44,77,0.42) + _at(_bullet(),73,33,0.65,33)
		"gatillo_destino":
			return _at(_target(),42,52,0.89) + _at(_bullet(VIOLET),68,42,0.94,36) + _at(_spark(),84,75,0.31)
		"cadena_polvora":
			return _at(_blast(),29,64,0.59) + _at(_blast(),65,38,0.74) + _line("M21 33L15 25M36 21L34 11M73 80L79 89M84 67L91 70")
		"todo_al_rojo":
			var chip := _dot(50,50,40,RED) + _dot(50,50,29,"bf283b")
			for i in 8:
				chip += _at(_line("M50 14V17",WHITE,7),50,50,1,45*i)
			return chip + _at(_arrow(SUN),50,50,0.52,-90)
		"deuda_sangre":
			return _p(RED,"M50 7Q63 30 79 46C114 107 -11 107 21 46Z") + _fill("b52639","M74 47C98 89 35 102 22 76C48 92 84 78 74 47Z") + _line("M26 56L32 46",WHITE,5) + _at(_skull(),54,61,0.61)
		"ni_muerto":
			return _at(_skull(),40,46,0.86,-14) + _at(_clock(),68,66,0.65,12)
		"venganza":
			return _at(_blast(),49,47,0.98) + _at(_skull(),51,58,0.77) + _line("M35 48L42 52M65 48L58 52",RED,5)
		"imaginate_yo":
			var pistol := _p(STEEL,"M12 38H89V56H46L39 78H18L23 56H12Z") + _p(FLAME,"M12 37H89V50H12Z") + _line("M23 43H36",LIGHT,4)
			return _at(pistol,49,26,0.89) + _at(pistol,51,74,0.89,180) + _at(_heart(),50,50,0.4)
		# Aguante, protección y vida
		"carne_canon":
			return _at(_heart(),69,37,0.65,12) + _at(_shield(LEAF),39,57,0.82,-14) + _at(_bullet(),75,74,0.48,-55)
		"ojo_por_ojo":
			return _at(_eye(),47,39,0.97,-9) + _at(_heart(),64,72,0.53,7)
		"te_llevas_parte":
			return _at(_heart(),41,53,0.81,-12) + _at(_cross(LEAF),74,63,0.49) + _at(_cross(LEAF),72,21,0.32)
		"problema_matarme":
			return _at(_shield("9ec2d5"),49,51,0.99,-9) + _line("M46 15L38 39L52 41L44 65") + _at(_arrow(RED),74,57,0.51,90)
		"ultimo_en_pie":
			return _p(FLAME,"M27 86H78L87 94H17Z") + _line("M33 13V86",INK,8) + _p(LEAF,"M34 15Q52 4 69 14L90 13L78 36L90 55Q64 51 58 47Q47 43 34 50Z") + _fill("5c913b","M36 41Q52 36 62 42L87 52Q65 50 58 46Q47 42 36 48Z") + _dot(33,12,5,SUN,3) + _at(_star(),56,28,0.35)
		"segunda_piel":
			return _shield() + _at(_heart(),50,48,0.6)
		"trinchera":
			return _at(_helmet(),52,30,0.72,6) + _at(_sack(),36,52,0.72,7) + _at(_sack(),66,72,0.67,-4) + _at(_sack(),31,79,0.59,-4)
		# Desplazamiento
		"esquiva":
			return _p(SEA,"M9 85Q16 32 58 28V12L93 36L64 66V49Q28 50 9 85Z") + _at(_bullet(),62,76,0.64,-90)
		"no_me_pillas":
			return _speed() + _at(_arrow(SEA),58,35,0.84,-7) + _at(_arrow(SUN),47,70,0.72,-7)
		"cambio_sitio":
			return _at(_arrow(SEA),50,29,0.88) + _at(_arrow(FLAME),50,70,0.88,180)
		"panico_util":
			return _speed() + _at(_boot(),47,56,0.86,-14) + _p(RED,"M69 9L90 12L80 41H70Z") + _dot(73,51,6,RED,3)
		"paso_fantasma":
			return _speed() + _at(_ghost(),57,51,0.83,10) + _at(_spark(),81,22,0.37)
		"doble_recarga":
			var die := _p(WHITE,"M12 12H88V88H12Z") + _fill("d9ccb2","M74 15H85V85H15V74H74Z") + _dot(28,27,8,INK,0) + _dot(72,73,8,INK,0)
			return _at(die,36,37,0.67,-12) + _at(die + _dot(50,50,8,RED,0),64,63,0.67,12)
		"efecto_mariposa":
			var wing := _p(VIOLET,"M50 54Q46 23 14 15Q0 41 23 55C4 88 41 96 50 61Z") + _fill("dbb2fa","M14 24L39 47Q10 45 14 24") + _dot(31,68,6,SUN,3)
			return wing + '<g transform="translate(100 0) scale(-1 1)">' + wing + '</g>' + _line("M42 25L50 35L58 25M50 35V70",INK,6)
		"cargador_veloz":
			return _speed() + _at(_mag(),50,49,0.89,20) + _at(_bolt(),69,57,0.7)
		"inercia":
			return _speed() + _dot(60,50,33,TEAL) + _fill("165e6b","M82 28A31 31 0 0 1 38 72A31 31 0 0 0 82 28Z") + _dot(60,50,21,SEA) + _dot(60,50,8,WHITE) + _line("M38 40L46 31",WHITE,5)
		"retirada_tactica":
			return _at(_arrow(),46,32,0.93,165) + _at(_boot(),57,66,0.70,-22)
		# Trampas y munición
		"trampas":
			return _p(STEEL,"M10 72L8 18L25 39L28 25L37 54L39 43L46 71ZM90 72L92 18L75 39L72 25L63 54L61 43L54 71Z") + _p(PALE,"M16 70H84V86H16Z") + _dot(50,65,11,RED) + _line("M50 35V20M42 41L34 32M58 41L66 32",FLAME,5)
		"municion_fantasma":
			return _at(_ghost(),39,47,0.8,-8) + _at(_bullet(SEA),68,60,0.78,24)
		"pildora":
			var pill := _p(RED,"M27 32C27 -1 73 -1 73 32V68C73 101 27 101 27 68Z") + _fill("ba2955","M59 12Q81 81 33 79Q65 102 71 68V30Z")
			return _at(pill + _line("M28 50H72M37 33V43",INK,4) + _line("M37 33Q37 21 47 20",WHITE,6),50,50,1,39)
		"cable_trampa":
			return _p("a86e40","M9 16H26V85L17 94L9 85ZM74 6H91V76L82 85L74 76Z") + _line("M12 42H23L77 30H90M12 50H24L77 38H90",INK,4) + _at(_bolt(),50,55,0.62)
		"senuelo":
			return _p("b8774b","M42 12H58V88H42ZM10 44H90V57H10Z") + _at(_target(),50,53,0.63) + _at(_helmet(),50,23,0.6,6)
		"hacerse_muerto":
			return _at(_skull(),41,60,0.8,-37) + _line("M60 17H87L60 42H87M38 12H49L38 24H49",TEAL,6)
		"recarga_desesperada":
			return _at(_mag(),41,47,0.94,-8) + _at(_heart(),65,66,0.63) + _line("M45 67H57L62 57L68 76L74 67H85",WHITE,4)
		"robo_cargador":
			return _at(_mag(),65,54,0.89,21) + _p(RED,"M10 41L18 11L31 16L26 32H41L46 16L59 21L51 48Q26 42 23 60Q23 79 43 76L45 90Q4 94 9 54Z") + _p(PALE,"M14 27L18 11L31 16L27 31ZM42 30L46 16L59 21L55 34Z")
		"fondo_cargador":
			return _at(_mag(),47,47,0.91,-15) + _at(_bullet(FLAME),72,64,0.62,13) + _at(_spark(),39,78,0.38)
		"duelo_sol":
			return _at(_blast(),50,46,0.94) + _dot(50,45,25,SUN) + _at(_eye(),50,54,0.8)
		"balas_trazadoras":
			return _line("M9 68L38 39M22 84L52 54M41 88L60 69",RED,6) + _at(_bullet(FLAME),64,36,0.89,45) + _at(_spark(),78,72,0.38)
		"cebo_explosivo":
			return _at(_blast(),50,38,0.75) + _p("7c9f51","M8 80L19 49H81L92 80Z") + _p(STEEL,"M6 74H94V87H6Z") + _p(RED,"M31 49V38H69V49Z") + _line("M29 56L24 65",WHITE,5) + _dot(70,62,5,RED,3)
		# Especialidades
		"soldado":
			return _at(_helmet() + _at(_star(),54,36,0.42),50,50,1,-8)
		"medico":
			return _at(_helmet(WHITE) + _at(_cross("23916b"),52,36,0.41),50,50,1,-8)
		"comunicaciones":
			var radio := _line("M26 44V8",INK,8) + _p(LEAF,"M15 32H68V89H15Z") + _p(STEEL,"M25 42H58V60H25Z") + _line("M27 70H55M27 78H55M58 25Q73 25 73 42M59 10Q90 12 89 44",INK,5)
			return _at(radio + _line("M31 54L39 49L45 54L51 48",SEA,3),50,50,0.98,-6)
		"mecanico":
			return _p("a3c4db","M46 36Q43 10 69 8L62 25L75 35L91 24Q95 53 67 56L30 90Q10 96 10 75Z") + _fill("6f92b3","M88 30Q91 51 66 54L29 88Q18 91 14 84L62 45Q82 44 88 30Z") + _line("M24 70L50 44",WHITE,6) + _dot(24,78,5,STEEL,3)
		"infiltrado":
			return _p("554473","M7 79L19 32Q50 -11 81 32L93 79L50 93Z") + _p("282738","M20 66Q49 3 80 66L50 82Z") + _fill("98efff","M30 51L47 58L43 65Q30 64 30 51M70 51L53 58L57 65Q70 64 70 51") + _line("M22 48Q26 26 45 21",VIOLET,6)
		"vigia":
			var lens := _p(STEEL,"M15 69L22 23H43L48 69Z") + _dot(31,66,21,STEEL) + _dot(31,66,14,SEA) + _line("M24 63L29 58",WHITE,5)
			return _at(_p("8495af","M32 34H68V61H32Z") + lens + _at(lens,88,50),50,50,1,-9)
		"saboteador":
			return _line("M46 45Q45 13 59 17L72 22",INK,7) + _at(_blast(),77,22,0.44) + _p(STEEL,"M31 29H56V48H31Z") + _dot(42,62,31,"514465") + _line("M20 60Q21 49 34 44",PALE,6) + _at(_skull(),50,65,0.44)
		# Habilidades retiradas que siguen guardadas en los veteranos
		"piel_dura": return _shield(LEAF) + _at(_cross(),50,47,0.46)
		"pulso_firme": return _at(_heart(),50,50,0.9) + _line("M9 49H32L42 31L54 64L62 47H92",WHITE,6)
		"ojo_certero": return _eye() + _line("M50 9V31M50 66V87M14 48H30M70 48H86",RED,5)
		"velocista": return _speed() + _at(_boot(),57,49,0.84,-19)
		"gatillo_facil": return _speed() + _at(_bullet(),57,51,0.95,72)
		"recarga_rapida": return _at(_clock(),44,46,0.9) + _at(_bolt(),69,66,0.65)
		"camuflaje": return _at(_helmet(),50,54,1,7) + _p("466c44","M33 44L7 29L27 25L22 9Q54 11 33 44Z")
		"sangre_fria": return _heart(SEA) + _line("M50 25V68M29 36L71 58M29 58L71 36",WHITE,6)
		"cargador_ampliado": return _at(_mag(),44,49,0.92,12) + _at(_cross(LEAF),70,68,0.57)
		"oficial": return _p(STEEL,"M23 27L50 8L77 27V89H23Z") + _at(_star(),50,38,0.5) + _line("M32 62L50 71L68 62M32 73L50 82L68 73",SUN,5)
		"instinto_veterano": return _at(_helmet(),49,41,0.95,-9) + _at(_eye(),52,65,0.74,-9)
		"mira_laser": return _line("M23 71L70 27",RED,8) + _at(_bullet(STEEL),34,66,0.70,47) + _dot(75,24,12,RED) + _dot(72,20,4,WHITE,0)
		"traje_ghillie": return _p("587148","M8 87L18 57L10 62L31 23L45 13L69 23L91 63L78 60L91 88L51 77Z") + _at(_eye(),51,51,0.59) + _line("M21 45L33 35L28 50M42 25L34 42M49 32L54 42M68 35L71 46",LEAF,5)
		"cirujano": return _at(_cross(RED),50,50,0.9,-9) + _p(PALE,"M11 68L77 30Q96 33 84 46L20 80Z")
		"autocuracion": return _at(_heart(),45,49,0.87) + _at(_cross(),67,62,0.58)
		"coordenadas_precisas": return _pin() + _line("M50 21V58M30 40H70",INK,4)
		"enlace_tactico": return _line("M26 77L45 23L77 63Z",INK,7) + _dot(26,77,13,SUN) + _dot(45,23,14,SEA) + _dot(77,63,14,RED)
		# Interfaz
		"recluta": return _at(_p(SUN,"M49 32L78 11V65L49 90L19 65V11Z") + _p(LEAF,"M49 32L78 11V65L49 90Z") + _line("M27 27V55",LIGHT,5),50,50,1,-7)
		"peek": return _eye()
		"affinity": return _target()
		"health": return _heart()
		"damage": return _blast()
		"training":
			return _at(_p(STEEL,"M7 36H24V64H7ZM76 36H93V64H76ZM26 42H74V58H26Z") + _p(SUN,"M20 25H36V75H20ZM64 25H80V75H64Z") + _line("M27 33V52M71 33V52",LIGHT,4),50,50,1,-30)
		"medal":
			return _p(SEA,"M24 5H45L57 44H39Z") + _p(RED,"M55 5H76L61 44H43Z") + _dot(50,64,29,SUN) + _fill("d99624","M71 46A29 29 0 0 1 31 84A32 32 0 0 0 71 46Z") + _at(_star(),50,64,0.4)
		"locked", "unlocked":
			var is_open := id == "unlocked"
			var arch := "M25 52V34C25 3 75 3 75 28" if is_open else "M25 52V34C25 3 75 3 75 34V51"
			var body_col := SUN if is_open else STEEL
			var shade_col := "d68e1e" if is_open else "3e4a66"
			var hi_col := LIGHT if is_open else PALE
			return _line(arch,INK,16) + _line(arch,PALE,7) + _p(body_col,"M16 43H84V87H16Z") + _fill(shade_col,"M68 46H81V84H19V75H68Z") + _line("M22 50H42",hi_col,4) + _dot(24,79,3,INK,0) + _dot(76,79,3,INK,0) + _dot(50,60,8,INK,0) + _line("M50 64V74",INK,8)
		"badge_damage":
			return _line("M50 18L82 77H18Z",INK,24) + _line("M50 18L82 77H18Z","ff6854",14) + _line("M25 69L49 25L63 50","ffd4cc",4)
		"badge_tank":
			return _line("M22 22H78V78H22Z",INK,24) + _line("M22 22H78V78H22Z","78e87e",14) + _line("M25 66V25H66","d6ffda",4)
		"badge_speed":
			return _line("M71 25C62 15 29 14 29 33C29 51 72 44 72 66C72 85 38 86 27 75",INK,25) + _line("M71 25C62 15 29 14 29 33C29 51 72 44 72 66C72 85 38 86 27 75","5ed5ff",15) + _line("M64 21C54 16 32 17 31 32","d4f5ff",4)
		"badge_utility":
			return '<circle cx="50" cy="50" r="30" stroke="#%s" stroke-width="24"/><circle cx="50" cy="50" r="30" stroke="#ffc845" stroke-width="14"/>' % INK + _line("M26 36A28 28 0 0 1 63 23","fff1b5",4)
	return ""
