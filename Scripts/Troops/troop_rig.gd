class_name TroopRig
extends Node2D
## Muñeco animado de la tropa: piezas recortadas del sprite del recluta (piernas, cuerpo, mangas),
## dos brazos articulados (hombro → codo → mano) dibujados por código con el mismo trazo, y el arma.
##
## Reglas (simples a propósito, para que nada quede flotando ni atravesado):
##  1. El ARMA manda: cada fotograma se calcula su pose (puntería, retroceso, recarga, bajarla…) y las
##     manos van a sus puntos de agarre (empuñadura y apoyo). Nunca al revés.
##  2. Brazos con IK de dos huesos de longitud fija: no se estiran. Si la empuñadura quedara fuera de
##     alcance, se acerca el arma a la mano (la mano de disparo nunca se despega).
##  3. El codo siempre queda hacia abajo/atrás. Las manos agarradas giran con el arma; sueltas, con
##     el antebrazo.
##  4. Al cambiar de agarre (cambio de arma, granada) la mano se desliza a su nuevo sitio en ~0,1 s
##     en vez de saltar. El arma nunca se vuelve transparente: se baja a la cadera y se cambia ahí.
##  - Pistola y cuchillo: a una mano (brazo delantero). Resto: a dos manos; la trasera en la
##    empuñadura y la delantera en el apoyo, con el arma a la altura del pecho.
##
## Todas las medidas están en píxeles del sprite ORIGINAL (1086x1448); el nodo se escala entero.

const SRC_H := 1448.0
const DOWN := 0.5                       # las texturas de las piezas están a la mitad
const FEET_Y := 672.0                   # de centro del sprite a la suela
const HIP_BACK := Vector2(-73, 316)
const HIP_FRONT := Vector2(137, 316)
const SH_FRONT := Vector2(162, 64)      # hombro del brazo delantero (el más cercano)
const SH_BACK := Vector2(-186, 68)
const FIST_FRONT := Vector2(236, 272)   # manos en reposo (brazo colgando, algo doblado)
const FIST_BACK := Vector2(-212, 276)
const UPPER_LEN := 118.0                # húmero
const FORE_LEN := 118.0                 # antebrazo
const REACH := UPPER_LEN + FORE_LEN - 4.0
const ARM_W := 62.0                     # grosor del brazo (relleno)
const ARM_OUTLINE := 14.0
const WEAPON_SCALE := 0.95
const TEX_K := WEAPON_SCALE / DOWN      # px de textura del arma → px originales
const AIM_LIMIT := 0.3
const SWAP_TIME := 0.4
const THROW_TIME := 0.8
const THROW_RELEASE := 0.56             # fracción de THROW_TIME en que suelta la granada
const HAND_BLEND := 16.0                # rapidez con que una mano se recoloca al cambiar de agarre
const LOW_ONE_HAND := Vector2(210, 246) # arma bajada (cambio/granada): a una mano, junto a la cadera
const LOW_TWO_HAND := Vector2(-56, 214) #                               a dos manos, cruzada abajo

const OUTLINE_COL := Color8(34, 20, 14)
const SKIN_FRONT := Color8(226, 147, 100)
const SKIN_BACK := Color8(206, 128, 86)

const BODY_TEX = preload("res://Assets/Troop/body.png")
const LEG_BACK_TEX = preload("res://Assets/Troop/leg_back.png")
const LEG_FRONT_TEX = preload("res://Assets/Troop/leg_front.png")
const SLEEVE_FRONT_TEX = preload("res://Assets/Troop/sleeve_front.png")
const SLEEVE_BACK_TEX = preload("res://Assets/Troop/sleeve_back.png")
const HAND_FRONT_TEX = preload("res://Assets/Troop/hand_front.png")
const HAND_BACK_TEX = preload("res://Assets/Troop/hand_back.png")
const GRENADE_TEX = preload("res://Assets/Troop/grenade.png")

## id → {grip, muzzle, support} en px de la TEXTURA del arma (support ausente = a una mano).
## hold: dónde queda la empuñadura respecto al tronco (px originales). Comprobado con
## _dev/motion_preview.tscn: ninguna mano se despega en reposo, andando, apuntando ni disparando.
const WEAPON_RIG := {
	"pistola": {grip = Vector2(64, 92), muzzle = Vector2(215, 48), hold = Vector2(326, 170)},
	"cuchillo": {grip = Vector2(64, 60), muzzle = Vector2(235, 55), hold = Vector2(288, 196)},
	"subfusil": {grip = Vector2(130, 110), muzzle = Vector2(335, 56), support = Vector2(284, 72), hold = Vector2(-36, 160)},
	"fusil_asalto": {grip = Vector2(190, 132), muzzle = Vector2(480, 79), support = Vector2(368, 82), hold = Vector2(-44, 158)},
	"escopeta": {grip = Vector2(182, 100), muzzle = Vector2(500, 44), support = Vector2(352, 64), hold = Vector2(-44, 154)},
	"rifle_francotirador": {grip = Vector2(206, 142), muzzle = Vector2(570, 97), support = Vector2(340, 96), hold = Vector2(-48, 162)},
	"ametralladora": {grip = Vector2(178, 140), muzzle = Vector2(555, 91), support = Vector2(356, 104), hold = Vector2(-40, 168)},
	"lanzagranadas": {grip = Vector2(186, 132), muzzle = Vector2(455, 78), support = Vector2(372, 104), hold = Vector2(-44, 160)},
	"bazuca": {grip = Vector2(230, 160), muzzle = Vector2(570, 100), support = Vector2(328, 158), hold = Vector2(-34, 172)},
}


## Brazo dibujado: dos segmentos con contorno y codo/muñeca redondos (el hombro queda dentro de la manga).
class Limb extends Node2D:
	var shoulder := Vector2.ZERO
	var elbow := Vector2.ZERO
	var hand := Vector2.ZERO
	var skin := Color.WHITE

	func set_pose(s: Vector2, e: Vector2, h: Vector2) -> void:
		shoulder = s; elbow = e; hand = h
		queue_redraw()

	func _draw() -> void:
		var w := TroopRig.ARM_W
		var o := TroopRig.ARM_W + TroopRig.ARM_OUTLINE * 2.0
		var oc := TroopRig.OUTLINE_COL
		draw_line(shoulder, elbow, oc, o, true)
		draw_line(elbow, hand, oc, o, true)
		draw_circle(elbow, o * 0.5, oc, true, -1.0, true)
		draw_circle(hand, o * 0.5, oc, true, -1.0, true)
		draw_line(shoulder, elbow, skin, w, true)
		draw_line(elbow, hand, skin, w, true)
		draw_circle(elbow, w * 0.5, skin, true, -1.0, true)


## Una mano: dónde está, a qué agarre pertenece y el desfase que le queda por recorrer al cambiarlo.
class Hand:
	var pos := Vector2.ZERO
	var key := ""
	var off := Vector2.ZERO
	var attached := false

	## Lleva la mano a `target`. Si cambia de agarre (`k`), parte de donde estaba y se desliza.
	func follow(target: Vector2, k: String, att: bool, delta: float) -> void:
		if k != key:
			off = pos - target if key != "" else Vector2.ZERO
			key = k
		off *= exp(-TroopRig.HAND_BLEND * delta)
		attached = att
		pos = target + off


var is_boss: bool = false
var weapon_id: String = ""
var dead: bool = false

var _root: Node2D        # en los pies: gira al caer
var _hips: Node2D
var _upper: Node2D       # tronco + brazos + arma: se balancea al andar
var _leg_back: Sprite2D
var _leg_front: Sprite2D
const Wardrobe = preload("res://Scripts/Troops/troop_wardrobe.gd")
var _outfit := Wardrobe.new()
var _look := -1
var _role := ""
var _female := false
var _head_shift := Vector2.ZERO
var _body: Sprite2D
var _limb_f: Limb
var _limb_b: Limb
var _hand_f: Sprite2D
var _hand_b: Sprite2D
var _sleeve_f: Sprite2D
var _sleeve_b: Sprite2D
var _wpivot: Node2D      # en la empuñadura
var _weapon: Sprite2D
class ShotFlash extends Node2D:
	var age := 0.0

	func _draw() -> void:
		var light := 1.0 - age
		var size := 0.45 + 0.55 * light
		draw_circle(Vector2(50, 0), 265.0 * size, Color(1, 0.56, 0.1, 0.16 * light))
		draw_circle(Vector2(65, 0), 155.0 * size, Color(1, 0.8, 0.28, 0.35 * light))
		var flame := PackedVector2Array([Vector2(-12, 0), Vector2(26, -48),
			Vector2(92, -126), Vector2(82, -48), Vector2(188, -72),
			Vector2(145, -30), Vector2(352, 0), Vector2(138, 30),
			Vector2(208, 84), Vector2(82, 50), Vector2(63, 107), Vector2(28, 39)])
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size)
		draw_colored_polygon(flame, Color(1, 0.45, 0.045, light))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size * 0.75)
		draw_colored_polygon(flame, Color(1, 0.89, 0.31, light))
		draw_circle(Vector2(52, 0), 46.0, Color(1, 1, 0.94, light))
		draw_colored_polygon(PackedVector2Array([Vector2(45, -33), Vector2(235, 0), Vector2(45, 33)]), Color(1, 1, 0.96, light))


var _flash: ShotFlash
var _kick_strength := 1.0
var _grenade: Sprite2D   # granada en la mano (al lanzar)

var _hold: Vector2 = Vector2(326, 170)
var _support: Vector2 = Vector2.ZERO   # apoyo de la mano delantera (local del arma); ZERO = una mano
var _t: float = 0.0
var _walk_phase: float = 0.0
var _walk_amt: float = 0.0
var _reload_amt: float = 0.0
var _recoil: float = 0.0
var _stab: float = 0.0
var _aim: float = 0.0
var _aim_target: float = 0.0
var _flash_t: float = 0.0
var _last_step: int = 0
var _bob: float = 0.0
var _swap_t: float = -1.0
var _swap_to: WeaponData = null
var _throw_t: float = -1.0
var _throw_cb: Callable
var _throw_released: bool = false
var _hf := Hand.new()
var _hb := Hand.new()
## Máxima separación mano-agarre del último fotograma (px originales). Lo usa la vista previa.
var debug_slip: float = 0.0


# Bandas de la ilustración original. La bota gira rígida desde el tobillo.
class RunningLeg extends Polygon2D:
	const ROWS := [250.0, 316.0, 380.0, 433.0, 472.0, 510.0, 550.0, 700.0]
	var front: bool
	var source: Sprite2D

	func setup(sprite: Sprite2D, near_side: bool) -> void:
		source = sprite
		front = near_side
		texture = sprite.texture
		visible = false
		var coords := PackedVector2Array()
		var faces := []
		for i in ROWS.size():
			var j := i * 2
			for x in ([-10, 340] if front else [-280, 50]):
				coords.append(texture.get_size() * 0.5 + Vector2(x, ROWS[i]) * DOWN)
			if i > 0:
				faces.append(PackedInt32Array([j-2, j-1, j+1, j]))
		uv = coords
		polygons = faces

	func active(on: bool) -> void:
		visible = on
		source.visible = not on
		if on:
			material = source.material

	func pose(phase: float, weight: float, rise: float) -> void:
		active(weight > 0.001)
		if not visible:
			return
		var cycle := fposmod(phase / TAU - 0.04, 1.0)
		# Apoyo a velocidad constante, despegue, recuperación y contacto.
		var u := clampf((cycle - 0.42) / 0.58, 0.0, 1.0)
		var arc := sin(PI * u)
		# La vista es de tres cuartos. Cada pie conserva su lado de la pelvis.
		var side := 1.0 if front else -1.0
		var travel := 0.21 - cycle + smoothstep(0.0, 1.0, u)
		var travel_offset := 86.0 * tanh(travel * 6.5)
		var pitch := arc * (0.09 + 0.23 * cos(PI * u)) * weight
		var lift := arc * arc * (88.0 + 28.0 * cos(PI * u))
		var ankle_x := 160.0 if front else -141.0
		var sole := Vector2(lerpf(ankle_x, 12.0 + side * 146.0 + travel_offset, weight),
				FEET_Y - lift * weight - absf(sin(pitch)) * 112.0)
		var ankle := sole + Vector2(0, -122).rotated(pitch)
		# El lado de apoyo carga el peso y el contrario se relaja.
		var support := sin(phase - 0.18)
		var shift := side * support * 24.0
		var joint := Vector2(26 + side * 68 + shift, 316 - rise - 9.0 * support)
		var axis := ankle - joint
		var bend := sqrt(maxf(0.0, 130.0 * 130.0 - axis.length_squared() * 0.25))
		var knee := joint + axis * 0.5 + axis.normalized().orthogonal() * (bend * 0.46 + 18 * arc)
		# Limitar suavemente la rodilla interior durante el recobro.
		var mid := 26.0 + side * 98.0 + shift * 0.55
		knee.x = mid + 55.0 * tanh((knee.x - mid) / 55.0)
		knee.y = clampf(knee.y, joint.y + 46.0, ankle.y - 58.0)
		var rest := [100, 100, 129, 144, 153, 150, 160, 160] if front else [-50, -50, -74, -91, -115, -114, -141, -141]
		var points := PackedVector2Array()
		for i in ROWS.size():
			var y: float = ROWS[i]
			var center := joint.lerp(knee, (y - 316) / 117.0) if y < 433 else knee.lerp(ankle, (y - 433) / 117.0)
			var dx := (center.x - float(rest[i])) * weight
			var dy := center.y - y
			if y <= 316:
				dx = (shift - side * 6.0) * weight
				dy = joint.y - 316.0
			for x in ([-10, 340] if front else [-280, 50]):
				var pt := Vector2(x, y)
				if y >= 550:
					pt = sole + (pt - Vector2(ankle_x, FEET_Y)).rotated(pitch)
				else:
					pt += Vector2(dx, dy * weight)
				points.append(pt)
		polygon = points

var _runner_f := RunningLeg.new()
var _runner_b := RunningLeg.new()

func _running_pose(phase: float, amount: float, rise: float) -> void:
	_runner_f.pose(phase, amount, rise)
	_runner_b.pose(phase + PI, amount, rise)

func _regular_legs() -> void:
	_runner_f.active(false)
	_runner_b.active(false)

func _init() -> void:
	_root = Node2D.new(); _root.name = "Root"; _root.position = Vector2(0, FEET_Y); add_child(_root)
	_hips = Node2D.new(); _hips.position = Vector2(0, -FEET_Y); _root.add_child(_hips)
	_leg_back = _part(LEG_BACK_TEX, HIP_BACK, _hips)
	_leg_front = _part(LEG_FRONT_TEX, HIP_FRONT, _hips)
	_hips.add_child(_runner_b)
	_runner_b.setup(_leg_back, false)
	_hips.add_child(_runner_f)
	_runner_f.setup(_leg_front, true)
	_upper = Node2D.new(); _upper.name = "Upper"; _hips.add_child(_upper)
	_upper.add_child(_props)
	_props.visible = false
	_limb_b = Limb.new(); _limb_b.skin = SKIN_BACK; _upper.add_child(_limb_b)
	_hand_b = _hand(HAND_BACK_TEX)
	_body = _part(BODY_TEX, Vector2.ZERO, _upper)
	_body.add_child(_outfit)
	_wpivot = Node2D.new(); _wpivot.name = "WeaponPivot"; _upper.add_child(_wpivot)
	_weapon = Sprite2D.new(); _weapon.centered = false; _weapon.scale = Vector2.ONE * TEX_K; _wpivot.add_child(_weapon)
	_flash = ShotFlash.new()
	_flash.visible = false
	_wpivot.add_child(_flash)
	_sleeve_b = _part(SLEEVE_BACK_TEX, Vector2.ZERO, _upper)
	_limb_f = Limb.new(); _limb_f.skin = SKIN_FRONT; _upper.add_child(_limb_f)
	_sleeve_f = _part(SLEEVE_FRONT_TEX, Vector2.ZERO, _upper)
	_hand_f = _hand(HAND_FRONT_TEX)
	_grenade = Sprite2D.new()
	_grenade.texture = GRENADE_TEX
	_grenade.scale = Vector2.ONE * (0.85 / DOWN) / _hand_f.scale.x
	_grenade.position = Vector2(14, -26)
	_grenade.visible = false
	_hand_f.add_child(_grenade)
	_apply_layering(false)
	_hf.pos = FIST_FRONT
	_hb.pos = FIST_BACK
	_solve_arms()


## Pieza con pivote en `pivot` (px originales relativos al centro del sprite).
func _part(tex: Texture2D, pivot: Vector2, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2.ONE / DOWN
	s.position = pivot
	s.offset = -pivot * DOWN
	parent.add_child(s)
	return s


func _hand(tex: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2.ONE / DOWN * 0.84
	_upper.add_child(s)
	return s


## Orden de dibujo (de atrás adelante).
##  - Dos manos: el brazo trasero cruza por delante del tronco y pasa bajo el arma; su mano se
##    cierra encima de la empuñadura. El delantero va por encima de todo hasta el apoyo.
##  - Una mano: el brazo trasero queda detrás del cuerpo; el delantero bajo el arma y su mano encima.
func _apply_layering(two_handed: bool) -> void:
	var order: Array = []
	if two_handed:
		order = [_body, _limb_b, _sleeve_b, _wpivot, _hand_b, _limb_f, _sleeve_f, _hand_f]
	else:
		order = [_limb_b, _hand_b, _body, _sleeve_b, _limb_f, _sleeve_f, _wpivot, _hand_f]
	for i in order.size():
		_upper.move_child(order[i], i)


## Altura en pantalla y orientación (enemigos miran a la izquierda).
func configure(height_px: float, facing_left: bool, boss: bool, identity: int = 0, role: String = "", female: bool = false) -> void:
	is_boss = boss
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var key := identity * 4 + int(facing_left) + int(boss) * 2
	if _look != key or _role != role or _female != female:
		_role = role
		_female = female
		_look = key
		_outfit.dress([_body, _sleeve_f, _sleeve_b, _leg_front, _leg_back], identity, facing_left, role, female)
		_limb_f.skin = _outfit.skin
		_limb_b.skin = _outfit.skin.darkened(0.1)
		var tone := _outfit.skin / SKIN_FRONT
		_hand_f.self_modulate = tone
		_hand_b.self_modulate = tone
		_t = float(identity % 89) * 0.035
		_walk_phase = float(identity % 71) * 0.089
	var k := height_px / SRC_H
	scale = Vector2(-k if facing_left else k, k)


func cache_details(atlas: SubViewport, region: Rect2, ink: Material) -> void:
	_outfit.cache_details(atlas, region, ink)


func set_weapon(w: WeaponData) -> void:
	var wid: String = w.id if w else ""
	if wid == weapon_id:
		return
	weapon_id = wid
	var rig: Dictionary = WEAPON_RIG.get(wid, {})
	if rig.is_empty():
		_weapon.texture = null
		_flash.position = Vector2(120, 0)
		_support = Vector2.ZERO
		_hold = Vector2(326, 170)
		_apply_layering(false)
		return
	var grip: Vector2 = rig.grip
	_weapon.texture = preload("res://Scripts/Troops/equipment_art.gd").texture(wid)
	if not _weapon.texture:
		_weapon.texture = load("res://Assets/Weapons/%s.png" % wid)
	_weapon.offset = -grip
	_flash.position = (rig.muzzle - grip) * TEX_K
	_flash.scale = Vector2.ONE * (1.5 if wid in ["bazuca", "lanzagranadas", "ametralladora"] else 1.0)
	_support = (rig.support - grip) * TEX_K if rig.has("support") else Vector2.ZERO
	_hold = rig.hold
	_apply_layering(_support != Vector2.ZERO)


## Cambio de arma animado: baja y guarda la actual, saca la nueva.
func swap_weapon(w: WeaponData) -> void:
	if w == null or (w.id == weapon_id and _swap_t < 0.0):
		return
	_swap_to = w
	_swap_t = 0.0


func is_two_handed() -> bool:
	return _support != Vector2.ZERO


## Bocacha en coordenadas globales (de ahí salen las balas).
func muzzle_global() -> Vector2:
	return _wpivot.to_global(_flash.position)


func is_melee_weapon() -> bool:
	return weapon_id == "cuchillo" or weapon_id == "punos" # puños: resucitados por Deuda de sangre


func is_throwing() -> bool:
	return _throw_t >= 0.0


## Apunta el arma hacia un punto global (limitado para que no se retuerza).
func aim_at(p: Vector2) -> void:
	var local: Vector2 = _upper.to_local(p) - _hold
	_aim_target = clampf(local.angle(), -AIM_LIMIT, AIM_LIMIT) if local.length() > 1.0 else 0.0


func clear_aim() -> void:
	_aim_target = 0.0


func fire() -> void:
	if is_melee_weapon():
		_stab = 1.0
		return
	_recoil = 1.0
	_kick_strength = 1.0
	if weapon_id in ["pistola", "subfusil"]:
		_kick_strength = 0.76
	elif weapon_id in ["escopeta", "rifle_francotirador", "bazuca"]:
		_kick_strength = 1.38
	_flash.scale.x = _kick_strength * absf(_flash.scale.y)
	_flash_t = 0.105
	_flash.age = 0.0
	_flash.queue_redraw()
	_flash.visible = true
	_flash.rotation = randf_range(-0.25, 0.25)
	_flash.scale.y = absf(_flash.scale.y) * (1.0 if randf() < 0.5 else -1.0)


## Lanza una granada: guarda el arma, saca la granada, toma impulso y la suelta.
## `on_release(pos_global)` se llama en el momento de soltarla (ahí se crea el proyectil).
func throw_grenade(on_release: Callable) -> void:
	_throw_t = 0.0
	_throw_cb = on_release
	_throw_released = false


## moving: se desplaza; speed: px/s; reloading: está recargando.
# Accesorios de recarga en el espacio del torso, independientes del cañón.
class ReloadProps extends Node2D:
	var id := ""
	var u := 0.0
	var grip := Vector2.ZERO
	const EDGE := Color("241b30")

	func cartridge(at: Vector2, angle: float, color: Color, size: Vector2) -> void:
		draw_set_transform(at,angle)
		draw_rect(Rect2(-size*0.5,size),EDGE)
		draw_rect(Rect2(-size*0.5+Vector2(10,10),size-Vector2(20,20)),color)
		draw_rect(Rect2(-size.x*0.5+8,size.y*0.18,size.x-16,size.y*0.18),Color("ffdc61"))
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		var v := clampf((u-0.18)/0.62,0.0,1.0)
		var arc := 4.0*v*(1.0-v)
		if id == "bazuca":
			if u > 0.22 and u < 0.72:
				# El borde de la recámara va ocultando el cohete al entrar.
				var feed := smoothstep(0.47,0.72,u)
				var length := 350.0*(1.0-feed)
				var angle := -0.85*(1.0-smoothstep(0.22,0.46,u))
				draw_set_transform(grip,angle,Vector2.ONE*smoothstep(0.22,0.31,u))
				if length > 4.0:
					draw_rect(Rect2(-length,-57,length,114),EDGE)
					draw_rect(Rect2(-length+6,-43,maxf(0,length-6),86),Color("eae4cd"))
					draw_rect(Rect2(-length,-50,minf(44,length),100),Color("e45b31"))
					if length > 110:
						var x := -length+70
						draw_line(Vector2(x,-23),Vector2(-16,-23),Color.WHITE,13,true)
						draw_colored_polygon(PackedVector2Array([Vector2(x,-50),Vector2(x-55,-95),Vector2(x-55,-40)]),EDGE)
						draw_colored_polygon(PackedVector2Array([Vector2(x,50),Vector2(x-55,95),Vector2(x-55,40)]),EDGE)
					if feed < 0.27:
						var tip := 98.0*(1.0-feed/0.27)
						draw_colored_polygon(PackedVector2Array([Vector2(-tip,-51),Vector2.ZERO,Vector2(-tip,51)]),Color("ff552e"))
				draw_set_transform(Vector2.ZERO)
			return
		if id == "escopeta":
			if u >= 0.16 and u < 0.64:
				var f := fposmod(u-0.16,0.24)/0.24
				var k := smoothstep(0.0,0.17,f)*(1.0-smoothstep(0.73,0.96,f))
				if k > 0.15:
					cartridge(grip,PI*0.5,Color("ff4327"),Vector2(86,164)*k)
			return
		if u <= 0.18 or u >= 0.80:
			return
		match id:
			"pistola":
				cartridge(grip+Vector2(120*arc,205*arc),TAU*v,Color("676080"),Vector2(70,150))
			"subfusil":
				for i in [-1,1]:
					cartridge(grip+Vector2(i*175*sin(TAU*v),180*arc),i*arc,Color("42e5ae"),Vector2(75,150))
			"fusil_asalto":
				cartridge(grip+Vector2(122,250*arc),0.4*sin(TAU*v),Color("a36135"),Vector2(100,185))
			"rifle_francotirador":
				var e := clampf((u-0.31)/0.31,0.0,1.0)
				if e > 0.0 and e < 1.0:
					cartridge(grip+Vector2(-45-500*e,-100-560*e+780*e*e),-PI*e*2.5,Color("ffb342"),Vector2(47,102)*(1.0-e*e))
				var glint := sin(PI*clampf((u-0.66)/0.14,0.0,1.0))
				if glint > 0.01:
					var lens := grip+Vector2(225,-146)
					for angle in [0.0,PI*0.5]:
						var ray := Vector2.RIGHT.rotated(angle)*85*glint
						draw_line(lens-ray,lens+ray,Color("b9faff"),18,true)
			"ametralladora":
				for i in 7:
					var f := float(i)/6.0
					cartridge(grip+Vector2(95+f*350*arc,70+170*arc*sin(PI*f)+40*sin(4*TAU*v+f*PI)),0.22,Color("ffad47"),Vector2(55,105))
			"lanzagranadas":
				for i in 3:
					var pt := grip+Vector2.RIGHT.rotated(v*TAU+i*TAU/3)*210*arc
					draw_circle(pt,63,EDGE)
					draw_circle(pt,46,Color("b076ff"))
					draw_circle(pt,21,Color("ffe16d"))

var _props := ReloadProps.new()

func reload_lift() -> float:
	return maxf(0.0, -FEET_Y - _hips.position.y) * absf(scale.y)

func _reload_pose(u: float) -> bool:
	var env := smoothstep(0.0,0.18,u)*(1.0-smoothstep(0.80,1.0,u))
	var v := clampf((u-0.18)/0.62,0.0,1.0)
	var arc := 4.0*v*(1.0-v)
	var loose := false
	_props.visible = true
	_props.u = u
	_props.id = weapon_id
	match weapon_id:
		"bazuca":
			var kneel := smoothstep(0.0,0.22,u)*(1.0-smoothstep(0.76,1.0,u))
			var seat := sin(PI*clampf((u-0.68)/0.09,0,1))
			_upper.position += Vector2(-72*(smoothstep(0.2,0.35,u)*(1.0-smoothstep(0.55,0.71,u)))+36*seat,230*kneel)
			_upper.rotation += 0.09*kneel
			for leg in [_leg_front,_leg_back]:
				leg.position.y += 198*kneel
				leg.scale.y *= 1.0-0.55*kneel
			var ground := Vector2(193+24*seat,585)
			_wpivot.position = _wpivot.position.lerp(_upper.transform.affine_inverse()*ground,kneel)
			_wpivot.rotation = lerpf(_wpivot.rotation,-_upper.rotation,kneel)
			loose = true
		"escopeta":
			var pump := smoothstep(0.65,0.75,u)*(1.0-smoothstep(0.76,0.84,u))
			_wpivot.rotation = lerpf(_wpivot.rotation,-0.12,env)+0.13*pump
			_wpivot.position += Vector2(-52*pump,-20*env+24*pump)
			loose = true
		"pistola":
			_wpivot.rotation -= TAU*smoothstep(0.0,1.0,v)
			_wpivot.position.y -= 90*arc
		"subfusil":
			_wpivot.rotation += 0.48*sin(4*PI*v)*arc
			_wpivot.position.x += 66*sin(4*PI*v)
		"fusil_asalto":
			_wpivot.rotation -= 0.63*env
			_wpivot.position.y += 85*sin(3*PI*v)*arc
		"rifle_francotirador":
			# Mantiene la culata al hombro mientras tira del cerrojo y lo encaja.
			var snap := sin(PI*clampf((u-0.57)/0.15,0.0,1.0))
			_wpivot.rotation = lerpf(_wpivot.rotation,0.13-0.19*snap,env)
			_wpivot.position += Vector2(-32*arc+48*snap,32*env-26*snap)
		"ametralladora":
			_wpivot.rotation += 0.14*sin(12*PI*v)*env
			_wpivot.position.y += 70*env+33*sin(12*PI*v)
		"lanzagranadas":
			_wpivot.position.y -= 215*arc
			_wpivot.rotation += 0.48*sin(TAU*v)
	_props.grip = _wpivot.position
	_props.queue_redraw()
	return loose

func animate(delta: float, moving: bool, speed: float, reloading: bool, reload_phase := 0.0) -> void:
	if dead:
		return
	if _props.visible and _props.id == "bazuca":
		for leg in [_leg_front,_leg_back]:
			leg.position.y = HIP_FRONT.y
			leg.scale.y = 1.0/DOWN
	_hips.position.y = -FEET_Y
	_wpivot.scale.y = 1.0
	_props.visible = false
	_t += delta
	var drive := lerpf(0.35, 1.0, smoothstep(5.0, 68.0, speed)) if moving else 0.0
	_walk_amt = move_toward(_walk_amt, drive, delta * (7.5 if moving else 9.0))
	_reload_amt = move_toward(_reload_amt, 1.0 if reloading else 0.0, delta * 5.0)
	_recoil = move_toward(_recoil, 0.0, delta * (6.0 if is_boss else 8.0))
	_stab = move_toward(_stab, 0.0, delta * 5.0)
	_aim = lerp_angle(_aim, _aim_target * (1.0 - _reload_amt), minf(1.0, delta * 10.0))
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		_flash.age = 1.0 - _flash_t / 0.105
		_flash.queue_redraw()
		_flash.visible = _flash_t > 0.0
	if moving or _walk_amt > 0.0:
		var cadence := clampf(speed * 0.111, 4.5, 13.0) if is_boss else clampf(speed * TAU / (790.0 * maxf(absf(scale.y), 0.001)), 4.0, 21.0)
		_walk_phase = fmod(_walk_phase + delta * (cadence if moving else 6.0 * _walk_amt), TAU)
	var s := sin(_walk_phase)
	if is_boss:
		_animate_boss(s, _walk_amt)
	else:
		_animate_trooper(s, _walk_amt)

	# La cabeza absorbe el paso con un ligero retraso y acompaña la mirada.
	var sway := sin(_walk_phase * 2.0 - 0.9) * _walk_amt
	var desired := Vector2(-6.0 * _recoil + 2.0 * sin(_t * 1.8), 4.0 * sway + 21.0 * _aim + 6.0 * _reload_amt)
	_head_shift = _head_shift.lerp(desired, 1.0 - exp(-18.0 * delta))
	_outfit.pose(delta, _head_shift)

	# --- bajar el arma (cambio de arma y granada). lower: 0 = en posición, 1 = junto a la cadera
	var lower := 0.0
	var front_free := false   # la mano delantera suelta el arma
	var stowed := false       # arma guardada (granada con arma a una mano)
	if _swap_t >= 0.0:
		_swap_t += delta / SWAP_TIME
		if _swap_t >= 0.5 and _swap_to != null:
			set_weapon(_swap_to)
			_swap_to = null
		lower = smoothstep(0.0, 1.0, 1.0 - absf(_swap_t * 2.0 - 1.0))
		front_free = is_two_handed() and lower > 0.35
		if _swap_t >= 1.0:
			_swap_t = -1.0
	var throw_u := -1.0
	if _throw_t >= 0.0:
		_throw_t += delta / THROW_TIME
		throw_u = _throw_t
		var env := smoothstep(0.0, 1.0, clampf(minf(throw_u / 0.16, (1.0 - throw_u) / 0.16), 0.0, 1.0))
		if is_two_handed():
			lower = maxf(lower, env * 0.6)   # la trasera sujeta el arma baja; la delantera lanza
			front_free = true
		else:
			lower = maxf(lower, env)          # la pistola/cuchillo se guarda en la cadera
			stowed = env > 0.98
			front_free = stowed
		if throw_u >= 1.0:
			_throw_t = -1.0
			throw_u = -1.0
	_weapon.visible = not stowed
	_flash.visible = _flash.visible and not stowed

	# --- pose del arma
	var kick := _recoil * _recoil * _kick_strength - 0.075 * sin(_recoil * PI)
	var thrust := sin(_stab * PI)
	var rot := _aim * (1.0 - lower) - kick * (0.22 if is_boss else 0.13) + _reload_amt * 0.22 - thrust * 0.12 + lower * 1.05
	if weapon_id == "bazuca":
		rot -= 0.05
	var low := LOW_TWO_HAND if is_two_handed() else LOW_ONE_HAND
	var pos := _hold.lerp(low, lower)
	pos += Vector2(-kick * (55.0 if is_boss else 34.0) + thrust * 55.0, 0).rotated(rot)
	pos += Vector2(0, _reload_amt * 14.0 + _bob * (1.0 - lower))
	# Regla 2: la empuñadura siempre al alcance de su mano
	var grip_sh := SH_BACK if is_two_handed() else SH_FRONT
	var gv := pos - grip_sh
	if gv.length() > REACH:
		pos = grip_sh + gv.normalized() * REACH
	_wpivot.rotation = rot
	_wpivot.position = pos
	_body.position.x = -kick * (14.0 if is_boss else 7.0)

	var loose := false
	if reloading and _swap_t < 0.0 and throw_u < 0.0:
		loose = _reload_pose(reload_phase)
		pos = _wpivot.position
		rot = _wpivot.rotation
	# --- manos
	var support_pos := pos + _support.rotated(rot)
	var free_f := _throw_hand(throw_u) if throw_u >= 0.0 else _swing(SH_FRONT, FIST_FRONT, -s)
	var free_b := _swing(SH_BACK, FIST_BACK, s)
	var wkey := weapon_id
	if loose and weapon_id == "bazuca":
		var u := reload_phase
		var feed := smoothstep(0.47,0.72,u)
		var lower_round := smoothstep(0.23,0.46,u)
		var load_weight := smoothstep(0.15,0.28,u)*(1.0-smoothstep(0.72,0.88,u))
		var port := pos + Vector2(-409,-114).rotated(rot)
		_props.grip = port + Vector2(-40,-176)*(1.0-lower_round)
		var palm := _props.grip + Vector2(-152*(1.0-feed),43).rotated(-0.85*(1.0-lower_round))
		_hb.follow(pos.lerp(palm,load_weight),"load_rocket",false,delta)
		_hf.follow(support_pos.lerp(pos+Vector2(0,-95),load_weight),"brace_tube",true,delta)
	elif loose:
		var u := reload_phase
		var f := fposmod(u-0.16,0.24)/0.24
		var push := smoothstep(0.20,0.78,f)
		var pump := smoothstep(0.65,0.75,u)*(1.0-smoothstep(0.76,0.84,u))
		var reach := smoothstep(0.07,0.16,u)*(1.0-smoothstep(0.64,0.70,u))
		var pocket := Vector2(175,290)
		var gate := pos+Vector2(102,-24).rotated(rot)
		_props.grip = pocket.lerp(gate,push)
		var palm := pocket.lerp(gate,push*(1.0-smoothstep(0.81,1.0,f)))+Vector2(-60,30)
		_hb.follow(pos,"grip:"+wkey,true,delta)
		_hf.follow((support_pos-Vector2(126*pump,0)).lerp(palm,reach),"shell",false,delta)
	elif _props.visible and weapon_id == "rifle_francotirador":
		var pull := smoothstep(0.20,0.36,reload_phase)*(1.0-smoothstep(0.49,0.62,reload_phase))
		var unlock := smoothstep(0.07,0.19,reload_phase)*(1.0-smoothstep(0.62,0.75,reload_phase))
		_hb.follow(pos+Vector2(-124*pull,-82*unlock).rotated(rot),"bolt",true,delta)
		_hf.follow(support_pos,"sup:"+wkey,true,delta)
	elif is_two_handed():
		_hb.follow(pos, "grip:" + wkey, true, delta)
		if front_free:
			_hf.follow(free_f, "free", false, delta)
		else:
			_hf.follow(support_pos, "sup:" + wkey, true, delta)
	else:
		_hb.follow(free_b, "free", false, delta)
		if front_free:
			_hf.follow(free_f, "free", false, delta)
		else:
			_hf.follow(pos, "grip:" + wkey, true, delta)
	_solve_arms()
	if throw_u >= 0.0:
		_check_release(throw_u)
	else:
		_grenade.visible = false


## Mano suelta: cuelga junto a la cadera y se balancea con el paso.
func _swing(shoulder: Vector2, fist: Vector2, s: float) -> Vector2:
	# El brazo libre avanza cuando la pierna del mismo lado retrocede.
	var swing := s * 0.22 if is_boss else -s * 0.46
	var a := swing * _walk_amt + sin(_t * 2.4) * 0.03
	return shoulder + (fist - shoulder).rotated(a)


## IK de dos huesos (longitudes fijas). El codo queda hacia abajo/atrás.
func _ik(shoulder: Vector2, target: Vector2) -> PackedVector2Array:
	var a := UPPER_LEN
	var b := FORE_LEN
	var v := target - shoulder
	var d := clampf(v.length(), absf(a - b) + 1.0, a + b - 0.5)
	var dir := v.normalized() if v.length() > 0.01 else Vector2.DOWN
	var cos_s := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var elbow := shoulder + dir.rotated(acos(cos_s)) * a
	return PackedVector2Array([elbow, shoulder + dir * d])


func _solve_arms() -> void:
	debug_slip = 0.0
	for side in 2:
		var sh: Vector2 = SH_FRONT if side == 0 else SH_BACK
		var h: Hand = _hf if side == 0 else _hb
		var limb: Limb = _limb_f if side == 0 else _limb_b
		var spr: Sprite2D = _hand_f if side == 0 else _hand_b
		var r := _ik(sh, h.pos)
		limb.set_pose(sh, r[0], r[1])
		spr.position = r[1]
		if h.attached:
			debug_slip = maxf(debug_slip, r[1].distance_to(h.pos))
		# agarrada gira con el arma; suelta, con el antebrazo
		var fore := (r[1] - r[0]).angle()
		var want := _wpivot.rotation if h.attached and h.off.length() < 20.0 else fore
		spr.rotation = want


## Brazo delantero al lanzar: saca la granada, la echa atrás por encima del hombro y la suelta.
func _throw_hand(u: float) -> Vector2:
	var ang := 0.0
	if u < 0.2:
		ang = 0.0
	elif u < 0.48:
		ang = lerpf(0.0, 2.4, smoothstep(0.2, 0.48, u))          # impulso hacia atrás
	elif u < 0.62:
		ang = lerpf(2.4, -1.7, smoothstep(0.48, 0.62, u))        # latigazo hacia delante
	else:
		ang = lerpf(-1.7, 0.0, smoothstep(0.62, 1.0, u))
	_grenade.visible = u >= 0.14 and u < 0.95 and not _throw_released
	var rest := FIST_FRONT - SH_FRONT
	return SH_FRONT + rest.normalized().rotated(ang) * minf(rest.length(), REACH - 10.0)


func _check_release(u: float) -> void:
	if not _throw_released and u >= THROW_RELEASE:
		_throw_released = true
		_grenade.visible = false
		if _throw_cb.is_valid():
			_throw_cb.call(_grenade.global_position)


# Flexión aditiva sobre la pose calculada en este fotograma.
func brace_for_blast(u: float, side: float) -> void:
	var direction := side * signf(scale.x)
	var air := clampf(u / 0.54,0.0,1.0)
	var kick := sin(PI*air)
	var trail := sin(PI*smoothstep(0.06,0.54,u))
	var curl := sin(PI*smoothstep(0.76,1.0,u))
	var prone := smoothstep(0.40,0.55,u)*(1.0-smoothstep(0.76,1.0,u))
	var catch := sin(PI*smoothstep(0.41,0.62,u))
	var blend := smoothstep(0.0,0.12,u)*(1.0-smoothstep(0.87,1.0,u))
	_regular_legs()
	_props.visible = false
	_hips.position.y = -FEET_Y
	_leg_front.position = HIP_FRONT
	_leg_back.position = HIP_BACK
	for leg in [_leg_front,_leg_back]:
		leg.skew = 0.0
		leg.scale = Vector2.ONE / DOWN
	_leg_front.rotation = direction*(0.94*kick + 0.14*prone + 0.52*curl)
	_leg_back.rotation = -direction*(0.53*trail + 0.18*catch + 0.24*curl)
	var bend := direction*(-0.36*kick + 0.32*catch - 0.08*prone - 0.52*curl)
	_upper.rotation = lerpf(_upper.rotation,bend,blend)
	_upper.position = _upper.position.lerp(WAIST-WAIST.rotated(bend),blend)
	_wpivot.rotation = lerp_angle(_wpivot.rotation,direction*(0.85*trail-0.18*prone),blend)
	_wpivot.position = _wpivot.position.lerp(_hold+Vector2(-75*direction*trail,-130*kick),blend)
	var grip := _wpivot.position
	var free := SH_FRONT+Vector2(184,-128*trail+78*prone)
	if is_two_handed():
		_hb.pos = _hb.pos.lerp(grip,blend)
		_hf.pos = _hf.pos.lerp((grip+_support.rotated(_wpivot.rotation)).lerp(free,kick),blend)
	else:
		_hf.pos = _hf.pos.lerp(grip,blend)
		_hb.pos = _hb.pos.lerp(SH_BACK+Vector2(-180,-135*trail+100*prone),blend)
	_solve_arms()


func finish_blast_fall() -> void:
	dead = true
	_flash.hide()
	_grenade.hide()
	_props.hide()


func _animate_trooper(s: float, w: float) -> void:
	var stride := smoothstep(0.0, 1.0, w)
	var swing := cos(_walk_phase)
	var bounce := cos(2.0 * _walk_phase - 0.28)
	var breath := sin(_t * 2.4) * 10.0 * (1.0 - stride)
	var rise := (-10.0 + 16.0 * bounce) * stride
	_step_leg(_leg_front, HIP_FRONT, s, swing, stride, rise)
	_step_leg(_leg_back, HIP_BACK, -s, -swing, stride, rise)
	_running_pose(_walk_phase, stride, rise)

	# Girar alrededor de la cintura mantiene el torso unido a la pelvis.
	var kick := _recoil * _recoil
	var transfer := 24.0 * sin(_walk_phase - 0.18) * stride
	var counter := -0.035 * sin(_walk_phase - 0.40)
	var lean := (0.075 + counter + 0.014 * sin(2.0 * _walk_phase)) * stride
	_upper.rotation = lean - 0.044 * kick + 0.035 * _reload_amt
	var settle := 5.0 * sin(2.0 * _walk_phase - 0.55) * stride
	_upper.position = WAIST - WAIST.rotated(_upper.rotation) + Vector2(
			transfer - 8.0 * kick, breath - rise + settle + 10.0 * _reload_amt)
	_bob = sin(_walk_phase * 2.0 - 0.7) * 8.0 * stride - breath * 0.35
	_root.position.y = FEET_Y


## La bota de apoyo recorre el suelo. La otra se recoge al pasar bajo el cuerpo.
func _step_leg(leg: Sprite2D, hip: Vector2, reach: float, swing: float, weight: float, rise: float) -> void:
	var lift := maxf(swing, 0.0)
	# El dibujo en reposo ya tiene las botas separadas. Centrar el paso
	# y compensar la esquina de la suela que toca el suelo al girar.
	var side := 1.0 if hip == HIP_FRONT else -1.0
	var angle := (side * 0.35 - 0.47 * reach + 0.14 * lift * lift) * weight
	var length := FEET_Y - hip.y
	var clearance := lift * lift * (116.0 - 30.0 * reach) * weight
	var foot_angle := angle * 0.32 + lift * lift * 0.22 * weight
	var sole := side * 64.0 * sin(foot_angle) + 77.0 * absf(sin(foot_angle))
	leg.rotation = foot_angle
	leg.skew = angle - foot_angle
	leg.position = hip - Vector2(side * 28.0 * weight, rise * 0.55)
	leg.scale.y = (length + rise * 0.55 - clearance - sole) / (length * cos(angle) * DOWN)


## Jefe: paso corto y pesado (golpe al apoyar), hombros que suben y bajan despacio.
func _animate_boss(s: float, w: float) -> void:
	var breath := sin(_t * 1.5) * 12.0 * (1.0 - w)
	var stomp := pow(absf(s), 4.0)
	_leg_back.rotation = s * 0.26 * w
	_leg_front.rotation = -s * 0.26 * w
	var rise := (8.0 - 34.0 * stomp) * w
	_running_pose(_walk_phase, w, rise)
	_upper.rotation = (0.082 - 0.032*s) * w + sin(_t * 1.5) * 0.02 * (1.0 - w)
	_upper.position = WAIST - WAIST.rotated(_upper.rotation) + Vector2(24.0*s*w, breath-rise)
	_bob = stomp * 10.0 * w
	_root.position.y = FEET_Y
	var step := int(floor((_walk_phase + 0.5 * PI) / PI))
	if w > 0.5 and step != _last_step:
		_last_step = step
		_stomp_dust()


func _stomp_dust() -> void:
	var p := get_parent()
	if p == null or not p.is_inside_tree() or p.get_parent() == null:
		return
	var fx: Node = p.get_parent()
	var foot := to_global(Vector2((HIP_FRONT.x if _last_step % 2 == 0 else HIP_BACK.x), FEET_Y))
	for i in 3:
		var d := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 8:
			pts.append(Vector2(cos(TAU * k / 8.0), sin(TAU * k / 8.0) * 0.5) * 4.0)
		d.polygon = pts
		d.color = Color(0.75, 0.68, 0.55, 0.6)
		fx.add_child(d)
		d.global_position = foot + Vector2(randf_range(-8, 8), 0)
		var tw := d.create_tween().set_parallel()
		tw.tween_property(d, "position", d.position + Vector2(randf_range(-14, 14), randf_range(-6, -2)), 0.45)
		tw.tween_property(d, "scale", Vector2.ONE * 2.2, 0.45)
		tw.tween_property(d, "modulate:a", 0.0, 0.45)
		tw.chain().tween_callback(d.queue_free)


## La pelvis guía el descenso. El torso pivota en la cintura y los pies
## terminan de asentarse después del primer contacto con el suelo.
const WAIST := Vector2(32, 316)
var fall_center := Vector2.ZERO
var _fall_style := 0
var _fall_sign := 1.0
var _fall_slide := 0.0
var _fall_bend := 0.0
var _fall_start := {}
var _fall_time := 0.0
var _fall_contact := false
var _contact_shadow: Polygon2D


# Cada trayectoria usa cuatro claves: desplazamiento, descenso, giro de pelvis
# y giro absoluto del pecho (grados). El último tramo se amortigua al tocar tierra.
# Duración, sentido, claves, ángulos finales de piernas y brazos.
const FALLS := [
	# Paso atrás y caída de espaldas
	[0.61,-1,[Vector4(78,8,7,17),Vector4(161,49,21,30),Vector4(245,126,45,54),Vector4(305,263,83,90)],Vector4(-9,12,22,-16)],
	# Tropiezo con brazos extendidos
	[0.51,1,[Vector4(73,5,4,19),Vector4(159,29,17,40),Vector4(266,135,44,69),Vector4(382,252,89,87)],Vector4(21,-7,-124,-105)],
	# Rodillas, pausa y desplome
	[1.02,1,[Vector4(23,115,23,9),Vector4(45,235,49,17),Vector4(75,247,60,37),Vector4(156,264,103,91)],Vector4(44,23,39,-86)],
	# Cadera primero, espalda después
	[0.88,-1,[Vector4(20,65,21,-8),Vector4(100,233,58,12),Vector4(124,253,66,33),Vector4(163,263,82,86)],Vector4(-39,-5,50,118)],
	# Resbalón, pies por delante
	[0.54,-1,[Vector4(-67,22,12,3),Vector4(-96,85,40,18),Vector4(-54,210,72,48),Vector4(39,256,98,96)],Vector4(-18,10,-66,66)],
	# Apoyo en un brazo, cede el hombro
	[0.83,1,[Vector4(55,30,11,30),Vector4(134,111,33,65),Vector4(175,154,44,69),Vector4(243,267,83,94)],Vector4(-18,26,-67,47)],
	# Se encoge antes de perder el equilibrio
	[0.91,-1,[Vector4(12,101,15,-26),Vector4(24,183,34,-8),Vector4(68,230,54,24),Vector4(116,262,68,84)],Vector4(-57,-29,72,-63)],
	# Caída de costado con torsión
	[0.69,1,[Vector4(-23,46,-7,15),Vector4(18,119,15,42),Vector4(65,213,48,57),Vector4(97,251,68,88)],Vector4(6,47,63,94)],
	# Dos pasos tambaleantes
	[1.04,-1,[Vector4(113,28,12,23),Vector4(198,4,5,10),Vector4(275,67,25,40),Vector4(368,257,91,93)],Vector4(16,-26,132,22)],
	# Se dobla por la cintura
	[0.73,1,[Vector4(-28,15,-6,26),Vector4(-55,67,12,59),Vector4(-17,139,39,75),Vector4(64,265,80,89)],Vector4(38,-13,52,-34)],
	# Las piernas ceden bajo el torso
	[0.67,-1,[Vector4(7,84,17,5),Vector4(22,202,45,13),Vector4(42,252,59,48),Vector4(70,264,77,91)],Vector4(-15,-54,5,-99)],
	# Zancada larga e inercia hacia delante
	[0.58,1,[Vector4(111,4,12,11),Vector4(232,36,32,28),Vector4(345,124,62,54),Vector4(463,249,102,94)],Vector4(8,19,-146,-31)]
]
static var _remaining: Array[int] = []
static var _last_fall := -1

func _choose_fall(rng: RandomNumberGenerator, forward: float, force: float) -> int:
	if _remaining.is_empty():
		for i in FALLS.size():
			_remaining.append(i)
	var best := -INF
	var choice := 0
	for i in _remaining:
		var score := rng.randf()
		if i == _last_fall:
			score -= 4.0
		if forward > 30.0 and i in [1,5,11]:
			score += 0.6
		if (forward < -20.0 or force > 0.3) and i in [0,4,8]:
			score += 0.45
		if is_boss and i in [2,3,6,9]:
			score += 0.55
		if score > best:
			best = score
			choice = i
	_remaining.erase(choice)
	_last_fall = choice
	return choice


func _sample_fall(t: float) -> Vector4:
	var keys: Array = FALLS[_fall_style][2]
	var index := mini(3, int(t * 4.0))
	var a: Vector4 = Vector4.ZERO if index == 0 else keys[index - 1]
	var b: Vector4 = keys[index]
	var before: Vector4 = Vector4.ZERO if index < 2 else keys[index - 2]
	var after: Vector4 = keys[mini(index + 1, 3)]
	return a.cubic_interpolate(b, before, after, t * 4.0 - index)


# Las zonas se expresan en el espacio del torso, incluso con el muñeco invertido.
var _shot_zone := ""

const HIT_POINTS := {
	"head": Vector2(56,-326), "heart": Vector2(45,105), "lung": Vector2(-80,142),
	"neck": Vector2(12,4), "belly": Vector2(6,234), "side": Vector2(143,174)
}

class HitStain extends Node2D:
	func _draw() -> void:
		var red := Color("cb2434")
		var rim := Color("771128")
		var shape := PackedVector2Array([
			Vector2(-42,-9),Vector2(-24,-21),Vector2(-26,-40),Vector2(-6,-32),
			Vector2(14,-38),Vector2(23,-22),Vector2(47,-26),Vector2(34,-5),
			Vector2(40,13),Vector2(20,18),Vector2(12,38),Vector2(-9,27),
			Vector2(-31,32),Vector2(-29,12)])
		draw_colored_polygon(shape,rim)
		draw_set_transform(Vector2(1,-2),0,Vector2(0.82,0.82))
		draw_colored_polygon(shape,red)
		draw_set_transform(Vector2.ZERO)
		draw_line(Vector2(-11,14),Vector2(-14,50),rim,14,true)
		draw_line(Vector2(-10,14),Vector2(-13,47),red,8,true)
		draw_circle(Vector2(-14,49),8,red,true,-1,true)
		draw_circle(Vector2(0,-2),15,Color("510f20"),true,-1,true)
		draw_circle(Vector2(51,19),8,red,true,-1,true)
		draw_circle(Vector2(-46,-32),6,red,true,-1,true)
		draw_line(Vector2(9,-23),Vector2(17,-17),Color("ff6260"),7,true)

var _hit_stain: HitStain

func shot_point(zone: String) -> Vector2:
	if zone == "head":
		return _body.to_global(HIT_POINTS.head + _head_shift)
	return _upper.to_global(HIT_POINTS.get(zone,Vector2.ZERO))

func mark_hit(zone: String) -> void:
	if not HIT_POINTS.has(zone) or _hit_stain != null:
		return
	_hit_stain = HitStain.new()
	_upper.add_child(_hit_stain)
	if zone == "head":
		_hit_stain.z_index = 2
	else:
		# Al soltar el arma, ambas manos pueden cruzar el pecho.
		_apply_layering(true)
		_upper.move_child(_hit_stain, _body.get_index() + 1)
	_hit_stain.global_position = shot_point(zone)
	_hit_stain.scale = Vector2.ONE*0.36
	_hit_stain.rotation = float(hash(zone)%7-3)*0.10
	_hit_stain.create_tween().tween_property(_hit_stain,"scale",Vector2.ONE,0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_death(motion := Vector2.ZERO, force := 0.0, zone := "") -> float:
	if dead:
		return 0.0
	_regular_legs()
	dead = true
	_props.visible = false
	_wpivot.scale.y = 1.0
	_flash.visible = false
	_grenade.visible = false
	# Variación visual local, sin consumir el azar de la partida.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([get_instance_id(), _look, _walk_phase])
	var speed := clampf(motion.length() / 100.0, 0.0, 1.0)
	var forward := motion.x * signf(scale.x)
	_shot_zone = zone
	match zone:
		"head": _fall_style = 0
		"heart": _fall_style = 2
		"lung": _fall_style = 9
		"neck": _fall_style = 8
		"belly": _fall_style = 6
		"side": _fall_style = 7
		_: _fall_style = _choose_fall(rng, forward, force)
	_fall_sign = float(FALLS[_fall_style][1])
	_fall_time = float(FALLS[_fall_style][0]) * rng.randf_range(0.92, 1.08) * (1.25 if is_boss else 1.0)
	if zone in ["neck","belly","side"]:
		_fall_time = 1.26 if zone != "side" else 0.94
	elif zone == "heart":
		_fall_time = 1.48
	elif zone == "lung":
		_fall_time = 1.66
	_fall_slide = rng.randf_range(0.0, 42.0) + speed * 102.0 + minf(force, 1.0) * 74.0
	_fall_bend = rng.randf_range(0.18, 0.46)
	_fall_start = {
		"torso": _upper.rotation, "offset": _upper.position,
		"front": _hf.pos, "back": _hb.pos,
		"legs": [_leg_front.transform, _leg_back.transform],
		"drift": clampf(motion.y * 1.3, -95.0, 95.0),
		"tilt": rng.randf_range(-0.07, 0.07)
	}
	# Separar el objeto del torso sin cambiar la pose del primer fotograma.
	var local_pose := _wpivot.transform
	_wpivot.reparent(_root, false)
	_wpivot.transform = _hips.transform * _upper.transform * local_pose
	_contact_shadow = Polygon2D.new()
	var oval := PackedVector2Array()
	for i in 32:
		oval.append(Vector2.from_angle(TAU * i / 32.0) * Vector2(665, 100))
	_contact_shadow.polygon = oval
	_contact_shadow.color = Color(0.13, 0.08, 0.10, 0.24)
	_contact_shadow.show_behind_parent = true
	_contact_shadow.visible = false
	add_child(_contact_shadow)
	move_child(_contact_shadow, 0)
	var drop := create_tween().set_parallel()
	drop.tween_property(_wpivot, "position:x", _wpivot.position.x + rng.randf_range(45.0, 262.0) + forward, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drop.tween_property(_wpivot, "position:y", -45.0, 0.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_property(_wpivot, "rotation", rng.randf_range(-0.45, 0.45), 0.29)
	drop.tween_property(_wpivot, "modulate:a", 0.0, 0.22).set_delay(0.30)
	var duration := _fall_time + 0.36
	create_tween().tween_method(_fall_pose, 0.0, duration, duration)
	return duration


func _fall_pose(elapsed: float) -> void:
	var t := minf(elapsed / _fall_time, 1.0)
	var contact := maxf(0.0, elapsed - _fall_time)
	var settle := smoothstep(0.0, 0.30, contact)
	var release := smoothstep(0.0, minf(0.17, _fall_time * 0.23), elapsed)
	# Dos sacudidas en el pecho o dos intentos cortos de coger aire.
	var clutch := smoothstep(0.0,0.16,elapsed)*(1.0-smoothstep(0.56,0.90,t))
	var pulse := pow(maxf(0.0,sin(elapsed*15.0)),3.0)*clutch
	var breath := sin(elapsed*11.0)*clutch
	var snap := sin(PI*clampf(elapsed/0.22,0.0,1.0))
	var progress := t
	if _shot_zone == "heart":
		progress = 0.16*t+0.84*smoothstep(0.40,1.0,t)
	elif _shot_zone == "lung":
		progress = 0.31*smoothstep(0.0,0.24,t)+0.69*smoothstep(0.60,1.0,t)
	elif _shot_zone == "belly":
		progress = 0.25*smoothstep(0.0,0.30,t)+0.75*smoothstep(0.44,1.0,t)
	var pose := _sample_fall(progress)
	match _shot_zone:
		"head":
			pose.w += 23.0*snap
			pose.y -= 46.0*snap
		"heart":
			pose.w += 10.0*clutch+7.0*pulse
			pose.y += 39.0*clutch-28.0*pulse
		"lung":
			pose.w += 9.0*breath
			pose.y += 48.0*clutch+32.0*breath
		"neck":
			pose.w += 13.0*snap-10.0*clutch
		"belly":
			pose.w -= 22.0*clutch
			pose.y += 54.0*clutch
		"side":
			pose.x += 88.0*clutch
			pose.w += 21.0*clutch
	var rest: Vector4 = FALLS[_fall_style][3]
	var jolt := sin(minf(1.0, contact / 0.17) * PI) * exp(-contact * 9.0)
	var angle := deg_to_rad(pose.z) * _fall_sign
	var slide := _fall_slide * (smoothstep(0.1, 1.0, progress) + 0.32 * settle)
	var pelvis := WAIST + Vector2(_fall_sign * (pose.x + slide), pose.y + float(_fall_start.drift) * t - jolt * 22.0)
	_hips.rotation = angle
	_hips.position = pelvis - _root.position - WAIST.rotated(angle)
	var chest := deg_to_rad(pose.w) * _fall_sign + float(_fall_start.tilt) * t - _fall_sign * 0.09 * jolt
	_upper.rotation = chest - angle + float(_fall_start.torso) * (1.0 - release)
	var offset: Vector2 = _fall_start.offset
	_upper.position = offset * (1.0 - release) + (WAIST - WAIST.rotated(_upper.rotation)) * release
	for i in 2:
		var leg := _leg_front if i == 0 else _leg_back
		var pivot := HIP_FRONT if i == 0 else HIP_BACK
		var initial: Transform2D = _fall_start.legs[i]
		var side := 1.0 if i == 0 else -1.0
		# Mientras soporta peso, cada pie conserva su apoyo hasta que la pelvis lo arrastra.
		var base := pelvis + (pivot - WAIST).rotated(angle)
		var foot := Vector2(pivot.x + side * 32.0, FEET_Y)
		var planted := (foot - base).angle() - PI * 0.5
		var lift := smoothstep(0.16 + 0.11 * i, 0.94 + 0.06 * i, progress)
		var trail := sin(PI * progress) * (0.32 if i == 0 else 0.54)
		var flex := deg_to_rad(rest[i]) * (0.50 + _fall_bend) - _fall_sign * trail + side * jolt * 0.16
		var rotation_local := lerp_angle(planted - angle, flex, lift)
		var compression := lerpf(clampf(base.distance_to(foot) / (FEET_Y - pivot.y), 0.66, 1.0), 1.0, lift)
		var target_pose := Transform2D(rotation_local, pivot).scaled_local(Vector2(1.0, compression) / DOWN)
		leg.transform = initial.interpolate_with(target_pose, release)
	_hf.attached = false
	_hb.attached = false
	var front: Vector2 = _fall_start.front
	var back: Vector2 = _fall_start.back
	var reach := sin(PI * t) * (1.15 if _fall_style in [1,5,11] else 0.38)
	var relax := smoothstep(0.35, 1.0, t) * 0.75 + settle * 0.25
	var near_angle := deg_to_rad(rest.z) * relax - reach - jolt * 0.24
	var far_angle := deg_to_rad(rest.w) * relax - 0.56 * reach + jolt * 0.17
	_hf.pos = front.lerp(SH_FRONT + Vector2(32, 196).rotated(near_angle), smoothstep(0.0, 0.27, elapsed))
	_hb.pos = back.lerp(SH_BACK + Vector2(-40, 188).rotated(far_angle), smoothstep(0.04, 0.37, elapsed))
	var nod := Vector2(5.0 * _fall_sign,6.0-jolt*9.0)
	match _shot_zone:
		"head":
			nod += Vector2(-22,-9)*snap
			_hf.pos = _hf.pos.lerp(SH_FRONT+Vector2(185,-112),snap)
		"heart":
			_hf.pos = _hf.pos.lerp(Vector2(40,108-14*pulse),clutch)
			_hb.pos = _hb.pos.lerp(Vector2(-63,158),clutch)
			nod.y += 12*clutch
		"lung":
			_hf.pos = _hf.pos.lerp(Vector2(74,203+22*breath),clutch)
			_hb.pos = _hb.pos.lerp(Vector2(-83,144-19*breath),clutch)
			nod.y += 15*breath
		"neck":
			_hf.pos = _hf.pos.lerp(Vector2(18,16),clutch)
			_hb.pos = _hb.pos.lerp(SH_BACK+Vector2(-172,110),clutch)
			nod += Vector2(-14,-16)*snap
		"belly":
			_hf.pos = _hf.pos.lerp(Vector2(40,218),clutch)
			_hb.pos = _hb.pos.lerp(Vector2(-46,216),clutch)
			nod.y += 20*clutch
		"side":
			_hf.pos = _hf.pos.lerp(Vector2(151,175),clutch)
			_hb.pos = _hb.pos.lerp(SH_BACK+Vector2(-189,-84),clutch)
	_solve_arms()
	var shift := _head_shift.lerp(nod, release)
	_outfit.pose(0.0,shift)
	if _hit_stain and _shot_zone == "head":
		_hit_stain.position = _body.position + HIT_POINTS.head + shift
	_outfit.body_mat.set_shader_parameter("blink", smoothstep(0.0, 0.14, elapsed))
	fall_center = pelvis + Vector2(0, -235).rotated(chest)
	var weight := smoothstep(0.55, 1.0, t)
	_contact_shadow.visible = weight > 0.0
	_contact_shadow.position = Vector2(fall_center.x, FEET_Y + float(_fall_start.drift) + 60.0)
	_contact_shadow.scale = Vector2(0.55 + weight * 0.45, 0.8 + weight * 0.2)
	_contact_shadow.modulate.a = weight
	if t >= 1.0 and not _fall_contact:
		_fall_contact = true
		_landing_dust()


func _landing_dust() -> void:
	for i in 5:
		var puff := Polygon2D.new()
		var points := PackedVector2Array()
		for j in 10:
			points.append(Vector2.from_angle(TAU * j / 10.0) * Vector2(86, 44))
		puff.polygon = points
		puff.color = Color(0.88, 0.78, 0.56, 0.52)
		puff.position = fall_center + Vector2((i - 2) * 136, 102)
		add_child(puff)
		var tw := puff.create_tween().set_parallel()
		tw.tween_property(puff, "position", puff.position + Vector2((i - 2) * 93, -96), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "scale", Vector2(1.7, 1.35), 0.32)
		tw.tween_property(puff, "modulate:a", 0.0, 0.32)
		tw.chain().tween_callback(puff.queue_free)

## Celebración: las manos quedan libres y la carrera se anima sin IA de combate.
func start_cheer() -> void:
	_props.visible = false
	_hips.position.y = -FEET_Y
	_wpivot.hide()
	_grenade.hide()
	_flash.hide()
	_flash_t = 0.0
	_throw_t = -1.0
	_swap_t = -1.0
	_hf.attached = false
	_hb.attached = false
	_reload_amt = 0.0
	_recoil = 0.0
	_walk_amt = 0.0
	_body.position.x = 0.0
	clear_aim()
	_apply_layering(true)


func cheer(style: int, elapsed: float, delta: float, run: bool, leave: int = 0, t: float = 0.0) -> void:
	var phase := elapsed * TAU * 1.65
	var beat := sin(phase)
	var pulse := cos(phase)
	var step := beat
	var rise := 0.0
	var lean := 0.0
	var shift := Vector2.ZERO
	var near := Vector2(88, 140)
	var far := Vector2(-85, 140)
	var tilt := 0.0
	if run:
		_walk_phase += delta * 21.0
		phase = _walk_phase
		step = sin(phase)
		rise = -4.0 + 27.0 * cos(phase * 2.0) if leave == 0 else 24.0 + 34.0 * cos(phase * 2.0)
		lean = 0.16 + 0.02 * sin(phase * 2.0)
		near = Vector2(-175.0 * step, 99.0)
		far = Vector2(175.0 * step, 99.0)
		if leave != 0:
			step = 0.0
			phase = PI * 0.5
			var wave := sin(t * 11.0)
			var hop := absf(sin(t * 6.5))
			near = Vector2(188, -65)
			far = Vector2(-188, -65)
			match leave:
				1: # Skate
					shift.y = -150
					rise = -62 + 30 * wave
					lean = 0.22
					far.y += 92 * wave
					_leg_kick = maxf(0, sin(t * 8))
				2: # Pogo
					shift.y = -185 - 520 * hop
					rise = -105 * (1 - hop)
					near = Vector2(-112, 145)
					far = Vector2(182, 146)
				3: # Globos
					shift.y = -smoothstep(0,0.42,t) * (410 + 82 * wave)
					lean = -0.13
					near = Vector2(28,-225)
					far.y = 95 * wave
					step = 0.38 * wave
				4: # Pino con apoyos alternos hasta salir de pantalla.
					var up := smoothstep(0.0, 0.34, t)
					tilt = PI * up
					shift = Vector2(0,-FEET_Y) - Vector2(0,-FEET_Y).rotated(tilt)
					shift.y -= 175 * sin(PI * up) + up * (110 + 18 * absf(wave))
					rise = 0.0
					lean = 0.0
					step = 0.48 * wave
					near = Vector2(95,-205)
					far = Vector2(-95,-205)
				5: # Tobogan de barriga
					tilt = 1.49 * smoothstep(0,0.32,t)
					shift = Vector2(0,-FEET_Y) - Vector2(0,-FEET_Y).rotated(tilt)
					shift.y += 245 * smoothstep(0,0.32,t) - 200 * sin(PI * minf(t/0.32,1))
					near = Vector2(-75,-195)
					far = Vector2(75,-195)
					step = wave * 0.47
			if leave <= 3:
				if not _ride:
					_ride = VictoryRide.new()
					_root.add_child(_ride)
					_ride.kind = leave
				_ride.time = t
				_ride.queue_redraw()
	else:
		match style:
			0: # Deslizamiento hacia atrás, talones alternos.
				lean = 0.14
				shift.x = -elapsed * 395.0
				rise = 15.0 * pulse
				near = Vector2(185, 55 + 60 * beat)
				far = Vector2(-170, 80 - 63 * beat)
			1: # Saltos con los dos puños en alto.
				var jump := fposmod(elapsed * 1.65, 1.0)
				var arc := 4.0 * jump * (1.0 - jump)
				shift.y = -340.0 * arc
				rise = -69.0 * (1.0 - arc)
				near = Vector2(108, 80 - 268 * arc)
				far = Vector2(-108, near.y)
				step = 0.42 * arc
			2: # Baile robot a contratiempo.
				var snap := clampf(beat * 3.6, -1.0, 1.0)
				lean = snap * 0.15
				near = Vector2(128, -154 * snap)
				far = Vector2(-128, 154 * snap)
				rise = -42.0 * absf(pulse)
				step = 0.0
			3: # Paso disco con el brazo en diagonal.
				lean = -0.17 * beat
				near = Vector2(142, -148 * beat)
				far = Vector2(61, 166)
				rise = -45.0 * pulse * pulse
				step = 0.23 * beat
				shift.x = 69.0 * beat
			4: # Voltereta con impulso, giro y aterrizaje.
				var u := clampf((elapsed - 0.29) / 1.05, 0.0, 1.0)
				var air := 4.0 * u * (1.0 - u)
				tilt = TAU * smoothstep(0.0, 1.0, u)
				shift = Vector2(315 * u, -620 * air)
				shift += Vector2(0,-FEET_Y) - Vector2(0,-FEET_Y).rotated(tilt)
				rise = -75.0 * (1.0 - air) * absf(beat)
				near = Vector2(-66, 150 - 290 * smoothstep(1.34,1.58,elapsed))
				far = Vector2(66, near.y)
				step = air * 0.45
			5: # Zapateado con rodillas altas y palmas al frente.
				near = Vector2(-178, -78 * absf(pulse))
				far = Vector2(178, near.y)
				near.x += 130.0 * absf(beat)
				far.x -= 130.0 * absf(beat)
				lean = 0.09 * beat
				rise = 64.0 * absf(beat)
	_root.rotation = tilt
	_root.position = Vector2(0, FEET_Y) + shift
	_upper.position = Vector2(316.0 * sin(lean), -rise)
	_upper.rotation = lean
	_step_leg(_leg_front, HIP_FRONT, step, cos(phase) if run or style in [0,5] else 0.0, 1.0, rise)
	_step_leg(_leg_back, HIP_BACK, -step, -cos(phase) if run or style in [0,5] else 0.0, 1.0, rise)
	if run and leave == 0:
		_running_pose(phase, 1.0, rise)
	else:
		_regular_legs()
	if run and leave == 1:
		_leg_back.rotation += 0.57 * _leg_kick
	if not run and style == 5:
		_leg_front.position.y -= maxf(0.0, pulse) * 87.0
		_leg_back.position.y -= maxf(0.0, -pulse) * 87.0
	var follow := 1.0 - exp(-delta * (32.0 if run else 24.0))
	_hf.pos = _hf.pos.lerp(SH_FRONT + near, follow)
	_hb.pos = _hb.pos.lerp(SH_BACK + far, follow)
	_solve_arms()
	if run and leave == 4:
		var blend := smoothstep(0.06, 0.34, t)
		for front in [true,false]:
			var shoulder := SH_FRONT if front else SH_BACK
			var hand := _hand_f if front else _hand_b
			var arm := _limb_f if front else _limb_b
			var side := 1.0 if front else -1.0
			var stride := side * sin(t * 15.0)
			var lift := maxf(0.0, -side * cos(t * 15.0))
			var palm := Vector2(side * 324 + 172 * stride, -FEET_Y - 110 - 18 * absf(sin(t * 11.0)) + 68 + 115 * lift)
			hand.position = hand.position.lerp(palm, blend)
			var elbow := shoulder.lerp(hand.position, 0.48) + Vector2(side * (85 + 55 * lift),0)
			arm.set_pose(shoulder, elbow, hand.position)
			hand.rotation = (hand.position - elbow).angle()
	_outfit.pose(delta, Vector2(2 * beat, 4 * pulse))

var _ride: VictoryRide
var _leg_kick := 0.0

class VictoryRide extends Node2D:
	var kind: int
	var time: float
	const INK := Color("242033")

	func _draw() -> void:
		if kind == 1:
			for x in [-225,225]:
				var hub := Vector2(x,91)
				draw_circle(hub,60,INK)
				draw_circle(hub,38,Color.GOLD)
				draw_circle(hub + Vector2.from_angle(time*25)*16,14,INK)
			var deck := PackedVector2Array([Vector2(-385,-32),Vector2(-300,16),Vector2(300,16),Vector2(385,-32)])
			draw_polyline(deck,INK,81,true)
			draw_polyline(deck,Color.ORANGE_RED,42,true)
		elif kind == 2:
			draw_line(Vector2(0,-460),Vector2(0,155),INK,66)
			draw_line(Vector2(0,-460),Vector2(0,155),Color.GOLD,32)
			for y in [-460,10]:
				draw_line(Vector2(-206,y),Vector2(206,y),INK,72)
				draw_line(Vector2(-185,y),Vector2(185,y),Color.DEEP_SKY_BLUE,39)
			draw_circle(Vector2(0,145),48,INK)
		else:
			var hand := Vector2(150,-830)
			for i in range(3):
				var center := Vector2(400 + i*222 + 45*sin(time*6),-1520 - (i%2)*189)
				draw_line(hand,center,INK,14)
				draw_circle(center,157,INK)
				draw_circle(center,136,[Color.TOMATO,Color.GOLD,Color.DEEP_SKY_BLUE][i])
				draw_circle(center-Vector2(46,57),31,Color.WHITE)
