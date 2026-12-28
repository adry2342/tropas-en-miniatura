class_name TroopRig
extends Node2D
## Esqueleto 2D con cinemática de brazos, pistas de apoyo y poses especiales.
## Las proporciones y pivotes se expresan en el espacio de diseño de 1086 × 1448.
##
## Reglas (simples a propósito, para que nada quede flotando ni atravesado):
##  1. El ARMA manda: cada fotograma se calcula su pose (puntería, retroceso, recarga, bajarla…) y las
##     manos van a sus puntos de agarre (empuñadura y apoyo). Nunca al revés.
##  2. Brazos con IK de dos huesos de longitud fija: no se estiran. Si la empuñadura quedara fuera de
##     alcance, se acerca el arma a la mano (la mano de disparo nunca se despega).
##  3. El codo queda hacia abajo/atrás, salvo el delantero sin arma y en reposo, que cae hacia fuera
##     como el otro (_elbow). Las manos agarradas giran con el arma; sueltas, con el antebrazo.
##  4. Al cambiar de agarre (cambio de arma, granada) la mano se desliza a su nuevo sitio en ~0,1 s
##     en vez de saltar. El arma nunca se vuelve transparente: se baja a la cadera y se cambia ahí.
##  - Pistola y cuchillo: a una mano (brazo delantero). Resto: a dos manos; la trasera en la
##    empuñadura y la delantera en el apoyo, con el arma a la altura del pecho.
##
## Todas las medidas están en píxeles del sprite ORIGINAL (1086x1448); el nodo se escala entero.

## Una pieza sale despedida o cae: vaina, cartucho o cargador. La recoge SpentParts.drop.
signal part_dropped(part: Dictionary)

const GroundShadow = preload("res://Scripts/Troops/ground_shadow.gd")
const WeaponArt = preload("res://Scripts/Troops/equipment_art.gd")
const SRC_H := 1448.0
const DOWN := 0.5                       # las texturas de las piezas están a la mitad
const FEET_Y := 672.0                   # de centro del sprite a la suela
const HIP_BACK := Vector2(-73, 316)
const HIP_FRONT := Vector2(137, 316)
const SH_FRONT := Vector2(200, 42)      # hombro del brazo delantero (el más cercano)
const SH_BACK := Vector2(-182, 46)
const REST_FRONT := Vector2(258, 254)   # mano delantera sin arma y quieta, junto al muslo y con el codo fuera
const FIST_FRONT := Vector2(262, 250)   # manos sueltas al andar (brazo colgando, algo doblado)
const FIST_BACK := Vector2(-212, 254)
const UPPER_LEN := 118.0                # húmero
const FORE_LEN := 118.0                 # antebrazo
const REACH := UPPER_LEN + FORE_LEN - 4.0
const ARM_OUTLINE := 14.0
const WEAPON_SCALE := 0.95
const TEX_K := WEAPON_SCALE / DOWN      # px de textura del arma → px originales
const AIM_LIMIT := 0.3
const SWAP_TIME := 0.35
const HANDOFF := Vector2(9, 155)
const THROW_TIME := 0.8
const THROW_RELEASE := 0.56             # fracción de THROW_TIME en que suelta la granada
const HAND_BLEND := 16.0                # rapidez con que una mano se recoloca al cambiar de agarre
const LUNGE := 0.16                     # giro del pecho que acompaña la cuchillada o el puñetazo
const FIST_GUARD := Vector2(362, 86)    # puño adelantado al pelear sin arma
const LOW_ONE_HAND := Vector2(256, 246) # arma bajada (cambio/granada): a una mano, junto a la cadera
const LOW_TWO_HAND := Vector2(-56, 214) #                               a dos manos, cruzada abajo

const OUTLINE_COL := Color8(34, 20, 14)
const SKIN_FRONT := Color8(226, 147, 100)
const SKIN_BACK := Color8(206, 128, 86)

const Leg = preload("res://Scripts/Troops/troop_leg.gd")
const BodyArt = preload("res://Scripts/Troops/figurine_art.gd")

## Anclajes en píxeles del SVG, hold en coordenadas del torso. El retroceso expresa
## desplazamiento, ángulo y duración. Cada pieza móvil se recorta del mismo SVG.
const WEAPON_RIG := {
	"pistola": {grip = Vector2(62, 100), muzzle = Vector2(224, 43), hold = Vector2(376, 122),
		kick = Vector3(27, 0.23, 0.15)},
	"cuchillo": {grip = Vector2(62, 61), muzzle = Vector2(235, 22), hold = Vector2(380, 130)},
	"subfusil": {grip = Vector2(126, 112), muzzle = Vector2(330, 56), support = Vector2(278, 75),
		hold = Vector2(0, 153), kick = Vector3(20, 0.10, 0.10)},
	"fusil_asalto": {grip = Vector2(177, 130), muzzle = Vector2(480, 79), support = Vector2(363, 88),
		hold = Vector2(-18, 153), kick = Vector3(36, 0.13, 0.135)},
	"escopeta": {grip = Vector2(162, 111), muzzle = Vector2(500, 44), support = Vector2(347, 83),
		hold = Vector2(-22, 170), kick = Vector3(55, 0.18, 0.215), slide = Rect2(282, 50, 170, 144)},
	"rifle_francotirador": {grip = Vector2(188, 143), muzzle = Vector2(570, 97), support = Vector2(374, 107),
		hold = Vector2(1, 164), kick = Vector3(57, 0.125, 0.24)},
	"ametralladora": {grip = Vector2(173, 148), muzzle = Vector2(555, 91), support = Vector2(362, 107),
		hold = Vector2(-17, 175), kick = Vector3(31, 0.07, 0.12)},
	"lanzagranadas": {grip = Vector2(160, 138), muzzle = Vector2(454, 78), support = Vector2(344, 98),
		hold = Vector2(-20, 159), kick = Vector3(45, 0.16, 0.21)},
	"bazuca": {grip = Vector2(220, 166), muzzle = Vector2(560, 100), support = Vector2(329, 163),
		hold = Vector2(-24, 177), kick = Vector3(38, 0.09, 0.26)},
}


## Las cuatro piezas tienen transformaciones interpolables igual que el puño.
## Ambos contornos quedan debajo de ambos rellenos para cerrar el codo.
class Limb extends Node2D:
	const Art := preload("res://Scripts/Troops/figurine_art.gd")
	var shoulder := Vector2.ZERO
	var elbow := Vector2.ZERO
	var hand := Vector2.ZERO
	var bones: Array[Sprite2D] = []
	var skin := Color.WHITE:
		set(color):
			skin = color
			bones[2].self_modulate = color
			bones[3].self_modulate = color

	## Complexión de Art.BUILDS. Cambia el volumen, nunca la longitud de los huesos.
	var build := -1:
		set(value):
			if build == value:
				return
			build = value
			for i in 4:
				var grow := TroopRig.ARM_OUTLINE if i < 2 else 0.0
				var length := TroopRig.UPPER_LEN if i % 2 == 0 else TroopRig.FORE_LEN
				bones[i].texture = Art.arm(build, i % 2 == 1, length, grow)
				# El hueso empieza a media altura del margen, igual en ambos ejes.
				bones[i].offset = -Vector2.ONE * bones[i].texture.get_height() * 0.5

	func _init() -> void:
		for i in 4:
			var sprite := Sprite2D.new()
			sprite.centered = false
			if i < 2:
				sprite.self_modulate = TroopRig.OUTLINE_COL
			bones.append(sprite)
			add_child(sprite)
		build = 0

	func set_pose(s: Vector2, e: Vector2, h: Vector2) -> void:
		if shoulder == s and elbow == e and hand == h:
			return
		shoulder = s
		elbow = e
		hand = h
		bones[0].transform = Transform2D((e-s).angle(), Vector2.ONE / TroopRig.DOWN, 0.0, s)
		bones[1].transform = Transform2D((h-e).angle(), Vector2.ONE / TroopRig.DOWN, 0.0, e)
		bones[2].transform = bones[0].transform
		bones[3].transform = bones[1].transform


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
var _composite: CanvasGroup
var _hips: Node2D
var _upper: Node2D       # tronco + brazos + arma: se balancea al andar
var _pistol_service := false
var _service_grip := 0.0
var _reload_from := 0.0
var _recoil_profile := Vector3(34, 0.13, 0.13)
var _leg_back := Leg.new(false, HIP_BACK)
var _leg_front := Leg.new(true, HIP_FRONT)
const Wardrobe = preload("res://Scripts/Troops/troop_wardrobe.gd")
var _outfit := Wardrobe.new()
var _gear_mask := 0
var _look := -1
var _new_pose := true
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
	var flame := Sprite2D.new()

	func _init() -> void:
		flame.texture = BodyArt.texture("flash", Rect2i(-226,-276,604,552), """
<g stroke="none">
<circle cx="50" r="265" fill="#ff8224" opacity=".16"/>
<circle cx="65" r="155" fill="#ffcd47" opacity=".35"/>
<path fill="#ff7614" d="M-12 0L92 -126L82 -48L188 -72L145 -30L352 0L138 30L208 84L82 50L63 107Z"/>
<path fill="#ffe44f" d="M0 0L68 -82L60 -29L140 -48L112 -16L280 0L104 21L143 55L65 32L45 74Z"/>
<path fill="#ffffeb" d="M6 0Q35 -62 93 -26L216 0L92 26Q36 58 6 0Z"/>
<path fill="#ffe996" d="M202 -104L255 -127L216 -95ZM216 87L267 113L237 89Z"/>
</g>""")
		flame.centered = false
		flame.offset = Vector2(-226,-276)
		add_child(flame)

	func pulse(light: float) -> void:
		flame.self_modulate.a = light
		flame.scale = Vector2.ONE * (0.45 + 0.55 * light)


var _flash: ShotFlash
var _mag: Sprite2D       # cargador suelto durante la recarga
var _emptied := false    # el arma muestra ahora su dibujo sin cargador
var _dropped := 0        # piezas ya soltadas en esta recarga
var _kick_strength := 1.0
var _grenade: Sprite2D   # granada en la mano (al lanzar)

var _hold: Vector2 = Vector2(326, 170)
var _support: Vector2 = Vector2.ZERO   # apoyo de la mano delantera (local del arma); ZERO = una mano
var _t: float = 0.0
var _walk_phase: float = 0.0
var _direction := 1.0
var _head_tilt := 0.0
var _walk_amt: float = 0.0
var _hop_left := 0.0
const HOP_TIME := 0.2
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
## Lado del codo delantero: 1 abajo/atrás, -1 hacia fuera. Entre ambos el brazo se estira y cambia
## de lado sin saltar. Solo baja de 1 con la mano vacía: agarrada, la mano debe llegar justo al arma.
var _elbow := -1.0
## Máxima separación mano-agarre del último fotograma (px originales). Lo usa la vista previa.
var debug_slip: float = 0.0


func _running_pose(phase: float, amount: float) -> void:
	var pelvis := _upper.transform * WAIST - WAIST
	_leg_front.step(phase, amount, pelvis, is_boss)
	_leg_back.step(phase, amount, pelvis, is_boss)


func _init() -> void:
	_root = Node2D.new(); _root.name = "Root"; _root.position = Vector2(0, FEET_Y); add_child(_root)
	_hips = Node2D.new(); _hips.position = Vector2(0, -FEET_Y); _root.add_child(_hips)
	_hips.add_child(_leg_back)
	_hips.add_child(_leg_front)
	_upper = Node2D.new(); _upper.name = "Upper"; _hips.add_child(_upper)
	_upper.add_child(_props)
	_props.visible = false
	_limb_b = Limb.new(); _limb_b.skin = SKIN_BACK; _upper.add_child(_limb_b)
	_hand_b = _hand()
	_body = _part(Vector2.ZERO)
	_body.centered = false
	_body.offset = Vector2(142,313) - Vector2(271.5,362)
	_upper.add_child(_outfit.back)
	_body.add_child(_outfit.front)
	_body.add_child(_outfit)
	_wpivot = Node2D.new(); _wpivot.name = "WeaponPivot"; _upper.add_child(_wpivot)
	_weapon = Sprite2D.new(); _weapon.centered = false; _weapon.scale = Vector2.ONE * TEX_K; _wpivot.add_child(_weapon)
	_mag = Sprite2D.new(); _mag.visible = false; _wpivot.add_child(_mag)
	_flash = ShotFlash.new()
	_flash.visible = false
	_wpivot.add_child(_flash)
	_sleeve_b = _part(SH_BACK)
	_limb_f = Limb.new(); _limb_f.skin = SKIN_FRONT; _upper.add_child(_limb_f)
	_sleeve_f = _part(SH_FRONT)
	_hand_f = _hand()
	_grenade = Sprite2D.new()
	_grenade.texture = BodyArt.grenade()
	_grenade.scale = Vector2.ONE * (0.85 / DOWN) / _hand_f.scale.x
	_grenade.position = Vector2(14, -26)
	_grenade.visible = false
	_hand_f.add_child(_grenade)
	_apply_layering(false)
	_hf.pos = REST_FRONT
	_hb.pos = FIST_BACK
	_solve_arms()


func _part(pivot: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.scale = Vector2.ONE / DOWN
	s.position = pivot
	_upper.add_child(s)
	return s


func _hand() -> Sprite2D:
	var s := Sprite2D.new()
	s.scale = Vector2.ONE / DOWN * 0.84
	_upper.add_child(s)
	return s


## Orden de dibujo (de atrás adelante).
##  - Dos manos: los brazos pasan bajo el arma y los puños por encima de sus agarres.
##  - El equipo de la espalda va detrás de todo el tronco.
##  - Una mano: el brazo trasero queda detrás del cuerpo; el delantero bajo el arma y su mano encima.
func _apply_layering(two_handed: bool) -> void:
	var order: Array = []
	if two_handed:
		order = [_outfit.back, _body, _limb_b, _sleeve_b, _limb_f, _sleeve_f, _wpivot, _props, _hand_b, _hand_f]
	else:
		order = [_outfit.back, _limb_b, _hand_b, _body, _sleeve_b, _limb_f, _sleeve_f, _wpivot, _props, _hand_f]
	for i in order.size():
		_upper.move_child(order[i], i)


## Altura en pantalla y orientación (enemigos miran a la izquierda).
func configure(height_px: float, facing_left: bool, boss: bool, identity: int = 0, role: String = "", female: bool = false) -> void:
	is_boss = boss
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Un cambio de color por daño puede llegar después de girar hacia el rival.
	var reset_facing := _look == -1 or (_look & 1) != int(facing_left)
	var key := identity * 4 + int(facing_left) + int(boss) * 2
	if _look != key or _role != role or _female != female:
		_role = role
		_female = female
		_look = key
		_new_pose = true
		_outfit.dress([_body, _sleeve_f, _sleeve_b, _leg_front, _leg_back], identity, facing_left, role, female, _gear_mask)
		_limb_f.build = _outfit.build
		_limb_b.build = _outfit.build
		_limb_f.skin = _outfit.skin
		_limb_b.skin = _outfit.skin.darkened(0.1)
		_hand_f.texture = BodyArt.fist(_limb_f.skin)
		_hand_b.texture = BodyArt.fist(_limb_b.skin)
		_t = float(identity % 89) * 0.035
		_walk_phase = float(identity % 71) * 0.089
	if reset_facing:
		scale.x = -1.0 if facing_left else 1.0
	set_height(height_px)


## Cambia únicamente las piezas que se ven. El color y la animación conservan su fase.
func set_equipment(card: TroopCard) -> void:
	var mask := Wardrobe.equipped(card)
	if mask == _gear_mask:
		return
	_gear_mask = mask
	if _look >= 0:
		_outfit.dress([_body, _sleeve_f, _sleeve_b, _leg_front, _leg_back], _look >> 2, bool(_look & 1), _role, _female, mask)


func set_plates(count: int) -> void:
	_outfit.set_plates(count)


## Cambia el tamaño sin tocar la pose ni hacia dónde mira.
func set_height(height_px: float) -> void:
	var k := height_px / SRC_H
	scale = Vector2(-k if scale.x < 0 else k, k)


## Fundir la silueta una sola vez. Las tropas opacas no necesitan pase adicional.
func set_opacity(alpha: float) -> void:
	if _hit_stain and _hit_stain.z_index > 0: # por su z_index queda fuera del grupo
		_hit_stain.self_modulate.a = clampf(alpha, 0.0, 1.0)
	if alpha >= 1.0:
		if _composite:
			_root.reparent(self, false)
			_composite.queue_free()
			_composite = null
		return
	if not _composite:
		_composite = CanvasGroup.new()
		add_child(_composite)
		_root.reparent(_composite, false)
	_composite.self_modulate.a = clampf(alpha, 0.0, 1.0)


## Las sombras de caída y celebración quedan fuera de la silueta.
func fade_shadows(alpha: float) -> void:
	for shadow in [_contact_shadow, _cheer_shadow]:
		if is_instance_valid(shadow):
			shadow.self_modulate.a = alpha


func set_weapon(w: WeaponData) -> void:
	var wid: String = w.id if w else ""
	if wid == weapon_id:
		return
	_end_reload()
	_props.hide()
	_pistol_service = false
	_recoil = 0.0
	_stab = 0.0
	_flash_t = 0.0
	_flash.hide()
	weapon_id = wid
	var rig: Dictionary = WEAPON_RIG.get(wid, {})
	if rig.is_empty():
		_weapon.texture = null
		_flash.position = Vector2(120, 0)
		_support = Vector2.ZERO
		_hold = FIST_GUARD if wid == "punos" else REST_FRONT
		_apply_layering(wid == "punos")
		return
	var grip: Vector2 = rig.grip
	_weapon.texture = WeaponArt.texture(wid)
	_mag.texture = WeaponArt.magazine(wid)
	if _mag.texture:
		_wpivot.move_child(_mag, 1 if WeaponArt.MAGAZINE[wid][2] else 0)
	_weapon.offset = -grip
	_flash.position = (rig.muzzle - grip) * TEX_K
	_flash.scale = Vector2.ONE * (1.5 if wid in ["bazuca", "lanzagranadas", "ametralladora"] else 1.0)
	_support = (rig.support - grip) * TEX_K if rig.has("support") else Vector2.ZERO
	_hold = rig.hold
	_recoil_profile = rig.get("kick", Vector3(34, 0.13, 0.13))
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
	if dead or weapon_id.is_empty():
		return
	if is_melee_weapon():
		_stab = 1.0
		return
	_recoil = 1.0
	_kick_strength = clampf(_recoil_profile.x / 34.0, 0.72, 1.38)
	_flash.scale.x = _kick_strength * absf(_flash.scale.y)
	_flash_t = 0.105
	_flash.pulse(1.0)
	_flash.visible = true
	_flash.rotation = randf_range(-0.25, 0.25)
	_flash.scale.y = absf(_flash.scale.y) * (1.0 if randf() < 0.5 else -1.0)
	if weapon_id == "ametralladora": # hacia atrás y bajas, para que no crucen la cara
		_eject(WeaponArt.part("vaina"), Vector2(232, 60), Vector2(randf_range(-2.0, -1.3), randf_range(-1.3, -0.7)))


## Lanza una granada: guarda el arma, saca la granada, toma impulso y la suelta.
## `on_release(pos_global)` se llama en el momento de soltarla (ahí se crea el proyectil).
## `look` = "flare" enseña una bengala en la mano en vez de la granada.
func throw_grenade(on_release: Callable, look := "") -> void:
	_grenade.texture = FxArt.tex("bengala_suelo") if look == "flare" else BodyArt.grenade()
	_throw_t = 0.0
	_throw_cb = on_release
	_throw_released = false


## Accesorios y piezas móviles en coordenadas del arma, con origen en la empuñadura.
## Los cargadores son un Sprite2D aparte (_mag): el arma cambia a su dibujo sin cargador mientras dura.
class ReloadProps extends Node2D:
	const Art := preload("res://Scripts/Troops/equipment_art.gd")
	var id := ""
	var u := 0.0
	var grip := Vector2.ZERO
	var slide := Vector2.ZERO
	var source: Sprite2D
	const EDGE := Color("241b30")

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func restore() -> void:
		if is_instance_valid(source):
			source.region_enabled = false
		source = null

	func _notification(what: int) -> void:
		# La animación puede interrumpirse por una baja, impacto o celebración.
		if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
			restore()

	func update_piece(weapon: Sprite2D) -> void:
		var region: Rect2 = TroopRig.WEAPON_RIG[id].get("slide", Rect2())
		if region.has_area() and not slide.is_zero_approx():
			source = weapon
			source.region_rect = Rect2(0, 0, source.texture.get_width(), region.position.y)
			source.region_enabled = true
		else:
			restore()
		queue_redraw()

	## Guardamanos de la escopeta: se recorta de la misma ilustración.
	func _draw_piece() -> void:
		var window: Rect2 = TroopRig.WEAPON_RIG[id].slide
		var dims := source.texture.get_size()
		draw_set_transform(source.offset * TroopRig.TEX_K, 0.0, Vector2.ONE * TroopRig.TEX_K)
		# La parte alta sigue siendo el Sprite2D original. Restituye los laterales
		# bajo el corte manteniendo el pivote de la textura completa.
		var left := Rect2(0, window.position.y, window.position.x, window.size.y)
		var right := Rect2(window.end.x, window.position.y, dims.x - window.end.x, window.size.y)
		draw_texture_rect_region(source.texture, left, left)
		draw_texture_rect_region(source.texture, right, right)
		if id == "escopeta":
			draw_rect(Rect2(282,50,170,35), EDGE)
			draw_rect(Rect2(282,50,170,23), Color("555369"))
		var dest := Rect2(window.position + slide / TroopRig.TEX_K, window.size)
		draw_texture_rect_region(source.texture, dest, window)
		draw_set_transform(Vector2.ZERO)

	func _part(part_id: String, at: Vector2, angle := 0.0, size := 1.0) -> void:
		var tex := Art.part(part_id)
		draw_set_transform(at, angle, Vector2.ONE * TroopRig.TEX_K * size)
		draw_texture(tex, -tex.get_size() * 0.5)
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		if is_instance_valid(source):
			_draw_piece()
		match id:
			"escopeta":
				if u >= 0.16 and u < 0.64:
					var f := fposmod(u - 0.16, 0.24) / 0.24
					var k := smoothstep(0.0, 0.17, f) * (1.0 - smoothstep(0.80, 0.94, f))
					if k > 0.2:
						# Asoma por encima del puño, con la punta hacia la recámara.
						_part("cartucho", grip + Vector2(-46, -34), -0.5, k)
			"rifle_francotirador":
				var glint := sin(PI * clampf((u - 0.66) / 0.14, 0.0, 1.0))
				if glint > 0.01:
					var lens := Vector2(289, -190)
					for angle in [0.0, PI * 0.5]:
						var ray := Vector2.RIGHT.rotated(angle) * 85 * glint
						draw_line(lens - ray, lens + ray, Color("b9faff"), 18, true)
			"ametralladora":
				# La mano sube la cinta desde la caja nueva hasta la tolva.
				var origin: Vector2 = TroopRig.WEAPON_RIG[id].grip
				# Al empezar, el arma se traga las últimas balas de la vieja.
				var fed := smoothstep(0.66, 0.79, u) * Art.BELT_ROUNDS
				var left := (1.0 - smoothstep(0.0, 0.12, u)) * Art.BELT_ROUNDS
				for i in Art.BELT_ROUNDS:
					var k := clampf(maxf(fed - i, left - (Art.BELT_ROUNDS - 1 - i)), 0.0, 1.0)
					if k > 0.05:
						_part("bala", (Art.belt_at(i) + Vector2(0, 14.0 * (1.0 - k)) - origin) * TroopRig.TEX_K, 0.0, k)
			"lanzagranadas":
				var spin := smoothstep(0.20,0.72,u)
				if spin > 0.0 and spin < 1.0:
					var center := Vector2(201,-17)
					draw_circle(center, 115, EDGE, true, -1.0, true)
					for i in 3:
						var pt := center + Vector2.RIGHT.rotated((spin + i) * TAU / 3.0) * 62.0
						# Las recámaras se vacían al abrir y se llenan una a una.
						draw_circle(pt, 44, Color("533a81"), true, -1.0, true)
						if u > 0.34 + i * 0.13:
							draw_circle(pt, 38, Color("b076ff"), true, -1.0, true)
							draw_circle(pt, 22, Color("ffe16d"), true, -1.0, true)
			"bazuca":
				var tex := Art.part("cohete")
				var dims := tex.get_size()
				var shown := 1.0 - smoothstep(0.46,0.72,u)
				var grow := smoothstep(0.27,0.35,u)
				if grow > 0.05 and shown > 0.02:
					# Entra de punta por la recámara: solo se dibuja lo que queda fuera.
					var part := Rect2(0, 0, dims.x * shown, dims.y)
					draw_set_transform(grip, 0.0, Vector2.ONE * TroopRig.TEX_K * 1.25 * grow)
					draw_texture_rect_region(tex, Rect2(Vector2(-part.size.x, -dims.y * 0.5), part.size), part)
					draw_set_transform(Vector2.ZERO)

var _props := ReloadProps.new()

## Deja el arma entera: al acabar la recarga o si algo la interrumpe.
func _end_reload() -> void:
	_props.restore()
	_dropped = 0
	if _emptied:
		_emptied = false
		_mag.visible = false
		_weapon.texture = WeaponArt.texture(weapon_id)


## Suelta una pieza desde `at` (píxeles del dibujo del arma). `push` va en alturas de tropa por segundo,
## con +x hacia donde mira. `lie` es el ángulo con el que la pieza queda tumbada.
func _eject(tex: Texture2D, at: Vector2, push: Vector2, turn := 0.0, lie := 0.0, spin := 14.0) -> void:
	if part_dropped.get_connections().is_empty() or not is_inside_tree():
		return
	var facing := signf(scale.x)
	var height := absf(scale.y) * SRC_H
	var grow := 1.35 if tex == WeaponArt.part("vaina") else 1.0 # a tamaño real no se distinguen en el campo
	part_dropped.emit({
		"texture": tex, "at": _wpivot.to_global((at + _weapon.offset) * TEX_K),
		"angle": facing * (_wpivot.rotation + turn), "scale": Vector2(facing, 1.0) * absf(scale.y) * TEX_K * grow,
		"velocity": Vector2(push.x * facing, push.y) * height, "spin": -facing * spin * randf_range(0.7, 1.3),
		"lie": lie, "height": height})


## Suelta la pieza número `n` de esta recarga, una sola vez, al pasar por la fase `at_u`.
func _eject_once(n: int, u: float, at_u: float, tex: Texture2D, at: Vector2, push: Vector2, turn := 0.0, lie := 0.0, spin := 14.0) -> void:
	if _dropped == n and u >= at_u:
		_dropped += 1
		_eject(tex, at, push, turn, lie, spin)


## Cambio de cargador: sale el vacío y cae, la mano va al cinturón y trae otro lleno.
## `hold_at` es el agarre sobre el cargador y `pull` su recorrido de salida, en píxeles del dibujo.
## Devuelve la mano en el espacio del torso. `rest` es su sitio fuera de la recarga.
func _swap_magazine(u: float, hold_at: Vector2, pull: Vector2, rest: Vector2, shoulder: Vector2, pouch: Vector2, by_hand: bool) -> Vector2:
	var xf := _wpivot.transform
	var origin := _weapon.offset
	var seated := xf * ((hold_at + origin) * TEX_K)
	var below := xf * ((hold_at + pull + origin) * TEX_K)
	var out := smoothstep(0.20, 0.34, u) if by_hand else smoothstep(0.15, 0.24, u)
	var hand := rest
	if by_hand:
		hand = hand.lerp(seated, smoothstep(0.07, 0.19, u)).lerp(below, out)
	hand = hand.lerp(pouch, smoothstep(0.35, 0.45, u) if by_hand else smoothstep(0.10, 0.26, u))
	hand = hand.lerp(below, smoothstep(0.49, 0.62, u)).lerp(seated, smoothstep(0.63, 0.69, u))
	if weapon_id == "ametralladora":
		# Del pie de la caja a la tolva, tirando de la cinta.
		hand = hand.lerp(xf * ((WeaponArt.belt_at(0) + Vector2(66, 10) + origin) * TEX_K), smoothstep(0.69, 0.80, u))
		hand = hand.lerp(rest, smoothstep(0.82, 0.94, u))
	else:
		hand = hand.lerp(rest, smoothstep(0.75, 0.90, u))
	hand = shoulder + (hand - shoulder).limit_length(REACH)

	var window: Rect2 = WeaponArt.MAGAZINE[weapon_id][0]
	var release := 0.34 if by_hand else 0.24
	var offset := pull * out
	var tilt := 0.0
	_mag.visible = u < release or u > 0.45
	if u > 0.45 and u < 0.69:
		# El nuevo va en la mano, inclinado hasta encararlo con el arma.
		offset = xf.affine_inverse() * hand / TEX_K - origin - hold_at
		tilt = (0.55 if by_hand else -0.35) * (1.0 - smoothstep(0.47, 0.62, u))
	elif u >= 0.69:
		offset = Vector2.ZERO
	_mag.scale = Vector2.ONE * TEX_K * (smoothstep(0.43, 0.50, u) if u > 0.45 else 1.0)
	_mag.rotation = tilt
	# Gira alrededor del agarre para no salirse del puño.
	var pivot := hold_at - window.get_center()
	_mag.position = (hold_at + offset + origin) * TEX_K - (pivot * _mag.scale).rotated(tilt)
	if not _emptied:
		_emptied = true
		_weapon.texture = WeaponArt.texture(weapon_id, true)
	_eject_once(0, u, release, _mag.texture, window.get_center() + pull * out, Vector2(0.55 if by_hand else 1.25, 0.2), 0.0, PI * 0.5, 4.0) # queda tumbado de lado
	return hand


func reload_lift() -> float:
	return maxf(0.0, -FEET_Y - _hips.position.y) * absf(scale.y)


## Una mano cerrada se coloca exactamente en su anclaje. Las transiciones de carga
## tienen sus propias curvas hasta el punto de contacto, sin retraso exponencial.
func _lock(h: Hand, target: Vector2) -> void:
	h.pos = target
	h.attached = true
	h.off = Vector2.ZERO
	h.key = "lock"


## La empuñadura debe caer en la intersección de los discos de alcance de ambos
## hombros, una vez trasladado el segundo por el vector hasta el guardamanos.
func _fit_grips(pos: Vector2, support: Vector2, both: bool) -> Vector2:
	var shoulder := SH_BACK if is_two_handed() else SH_FRONT
	var adjusted := shoulder + (pos - shoulder).limit_length(REACH)
	if not both:
		return adjusted
	var other := SH_FRONT - support
	if other.distance_squared_to(adjusted) <= REACH * REACH:
		return adjusted
	adjusted = other + (pos - other).limit_length(REACH)
	if shoulder.distance_squared_to(adjusted) <= REACH * REACH:
		return adjusted
	var mid := (shoulder + other) * 0.5
	var cross := (other - shoulder).orthogonal().normalized()
	var h := sqrt(maxf(0.0, REACH * REACH - mid.distance_squared_to(shoulder)))
	return mid + cross * h * signf(cross.dot(pos - mid))


## Las poses se evalúan a partir de la fase real de recarga y no de fotogramas.
func _reload_pose(u: float) -> void:
	var env := smoothstep(0.0,0.18,u) * (1.0 - smoothstep(0.80,1.0,u))
	var seat := sin(PI * clampf((u - 0.65) / 0.11, 0, 1))
	var change := smoothstep(0.08,0.24,u) * (1.0 - smoothstep(0.69,0.84,u))
	var pos := _wpivot.position
	var rot := _wpivot.rotation
	var front := _support
	var back := Vector2.ZERO
	if u < _props.u: # otra recarga seguida, sin descanso entre las dos
		_dropped = 0
	_props.u = u
	_props.id = weapon_id
	_props.slide = Vector2.ZERO
	_props.grip = Vector2.ZERO
	var hold_at := Vector2.ZERO
	var pull := Vector2.ZERO
	match weapon_id:
		"pistola":
			pos = pos.lerp(Vector2(6, 82 - 15*seat), env)
			rot = lerpf(rot, -0.02, env)
			front = Vector2.ZERO
		"subfusil", "fusil_asalto", "ametralladora":
			var heavy := weapon_id == "ametralladora"
			pos = pos.lerp({"subfusil": Vector2(-14,137), "fusil_asalto": Vector2(-29,132)}.get(weapon_id, Vector2(-25,130)), env)
			rot = lerpf(rot, -0.08 if heavy else -0.13, env)
			pos.y -= 17 * seat
			hold_at = {"subfusil": Vector2(228,160), "fusil_asalto": Vector2(278,184)}.get(weapon_id, Vector2(322,196))
			pull = {"subfusil": Vector2(17,56), "fusil_asalto": Vector2(18,58)}.get(weapon_id, Vector2(8,46))
			front = _support.lerp((hold_at + pull*smoothstep(0.20,0.34,u)*(1.0-smoothstep(0.63,0.69,u)) + _weapon.offset) * TEX_K, change)
		"escopeta":
			var pump := smoothstep(0.73,0.82,u) * (1.0 - smoothstep(0.83,0.93,u))
			pos = pos.lerp(Vector2(-25, 135), env) + Vector2(-24,15) * pump
			rot = lerpf(rot, -0.13 + 0.16*pump, env)
			_props.slide = Vector2(-106*pump,0)
			var f := fposmod(u - 0.16,0.24) / 0.24 if u >= 0.16 and u < 0.64 else 0.0
			var push := smoothstep(0.2,0.78,f) * (1.0 - smoothstep(0.81,1.0,f))
			var reach := smoothstep(0.05,0.16,u) * (1.0 - smoothstep(0.62,0.73,u))
			_props.grip = Vector2(188,151).lerp(Vector2(150,-16),push)
			front = (_support + _props.slide).lerp(_props.grip + Vector2(30,8), reach)
		"rifle_francotirador":
			var unlock := smoothstep(0.07,0.19,u) * (1.0 - smoothstep(0.62,0.75,u))
			var bolt := smoothstep(0.20,0.36,u) * (1.0 - smoothstep(0.49,0.62,u))
			pos = pos.lerp(Vector2(-37,158), env) + Vector2(21,-22)*seat
			rot = lerpf(rot, 0.08 - 0.14*seat, env)
			back = Vector2(25*unlock - 132*bolt, -74*unlock)
		"lanzagranadas":
			var angle := -0.35 + smoothstep(0.20,0.72,u) * TAU/3.0
			pos = pos.lerp(Vector2(-24, 149 - 16*seat), env)
			rot = lerpf(rot, -0.18, env)
			front = _support.lerp(Vector2(201,-17) + Vector2.RIGHT.rotated(angle) * 83.0, change)
		"bazuca":
			# Adelanta el tubo para que la mano trasera llegue a la recámara.
			# La mano delantera sostiene el peso y permanece en su empuñadura.
			var shift := smoothstep(0.16,0.35,u) * (1.0 - smoothstep(0.71,0.85,u))
			var feed := smoothstep(0.46,0.72,u)
			var service := smoothstep(0.08,0.22,u) * (1.0 - smoothstep(0.82,0.94,u))
			pos = pos.lerp(Vector2(153 + 15*seat,198), service)
			rot = lerpf(rot, 0.0, service)
			_props.grip = Vector2(-384,-123)
			back = Vector2(-177, -66).lerp(_props.grip + Vector2(-133*(1.0-feed), 21), shift) * service
			# La mano rodea el hombro al alcanzar la recámara en vez de
			# atravesarlo, lo que invertiría el codo al plegarse el brazo.
			back.y += 94 * sin(shift * PI)
	_wpivot.rotation = rot
	if weapon_id == "bazuca":
		# Se libera la empuñadura trasera, por lo que manda el apoyo delantero.
		var held := front.rotated(rot)
		pos = SH_FRONT + (pos + held - SH_FRONT).limit_length(REACH) - held
	elif weapon_id == "rifle_francotirador":
		pos = _fit_grips(pos + back.rotated(rot), (front - back).rotated(rot), true) - back.rotated(rot)
	else:
		pos = _fit_grips(pos, front.rotated(rot), is_two_handed())
	_wpivot.position = pos
	_props.transform = _wpivot.transform
	_props.update_piece(_weapon)
	match weapon_id:
		"escopeta":
			_eject_once(0, u, 0.79, WeaponArt.part("cartucho"), Vector2(262,50), Vector2(-0.9,-2.3))
		"rifle_francotirador":
			_eject_once(0, u, 0.31, WeaponArt.part("vaina"), Vector2(205,72), Vector2(-0.8,-1.9))
		"lanzagranadas":
			for i in 3:
				_eject_once(i, u, 0.20 + 0.035*i, WeaponArt.part("vaina_40"), Vector2(262,150), Vector2(-0.5+0.45*i,-0.6), 0.6*i, 0.0, 7.0)
	if pull.is_zero_approx():
		_lock(_hf, _wpivot.transform * front)
	else:
		_lock(_hf, _swap_magazine(u, hold_at, pull, _wpivot.transform * _support, SH_FRONT, Vector2(88, 238), true))
	if weapon_id == "pistola":
		_service_grip = smoothstep(0.49,0.62,u) * (1.0 - smoothstep(0.75,0.90,u))
		_lock(_hb, _swap_magazine(u, Vector2(33,164), Vector2(-15,66), _swing(SH_BACK, FIST_BACK, sin(_walk_phase)), SH_BACK, Vector2(-118,252), false))
		_hb.attached = _service_grip > 0.85
	else:
		_lock(_hb, _wpivot.transform * back)

func hop() -> void:
	_hop_left = HOP_TIME


func animate(delta: float, moving: bool, speed: float, reloading: bool, reload_phase := 0.0, backwards := false, cycle := -1.0) -> void:
	if dead:
		return
	_hips.position.y = -FEET_Y
	_wpivot.scale.y = 1.0
	_t += delta
	var drive := lerpf(0.35, 1.0, smoothstep(5.0, 68.0, speed)) if moving else 0.0
	_walk_amt = move_toward(_walk_amt, drive, delta * (7.5 if moving else 9.0))
	_reload_amt = move_toward(_reload_amt, 1.0 if reloading else 0.0, delta * 5.0)
	_recoil = move_toward(_recoil, 0.0, delta / (_recoil_profile.z * (1.2 if is_boss else 1.0)))
	_stab = move_toward(_stab, 0.0, delta / (0.25 if weapon_id == "cuchillo" else 0.21))
	_aim = lerp_angle(_aim, _aim_target * (1.0 - _reload_amt), minf(1.0, delta * 10.0))
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		_flash.pulse(_flash_t / 0.105)
		_flash.visible = _flash_t > 0.0
	if cycle >= 0.0:
		# Inspección sincronizada a varias escalas, con respiración y mirada activas.
		_walk_phase = fposmod(cycle, 1.0) * TAU
	elif moving or _walk_amt > 0.0:
		if moving:
			_direction = -1.0 if backwards else 1.0
		var reach := drive if is_boss else smoothstep(0.0, 1.0, drive)
		var travel := Leg.travel(reach, is_boss) * absf(scale.y)
		var cadence := clampf(speed * TAU / maxf(0.001, travel), 2.0, 15.0 if is_boss else 22.0)
		_walk_phase = fposmod(_walk_phase + delta * _direction * (cadence if moving else 6.0 * _walk_amt), TAU)
	var s := sin(_walk_phase)
	if is_boss:
		_animate_boss(s, _walk_amt)
	else:
		_animate_trooper(s, _walk_amt)
	var attack_t := 1.0 - _stab
	var thrust := smoothstep(0.11,0.39,attack_t) * (1.0 - smoothstep(0.46,1.0,attack_t))
	var windup := sin(PI * clampf(attack_t / 0.25, 0.0, 1.0))
	if _stab > 0.0 and is_melee_weapon():
		# El pecho entra con el golpe girando en la cintura, sin mover la pelvis ni los pies.
		var turn := LUNGE * (thrust - 0.45 * windup)
		_upper.position += (WAIST - WAIST.rotated(turn)).rotated(_upper.rotation)
		_upper.rotation += turn

	if _hop_left > 0.0:
		_hop_left = maxf(0.0, _hop_left - delta)
		var arc := sin(PI * _hop_left / HOP_TIME)
		_root.position.y -= 14.0 * arc / maxf(absf(scale.y), 0.001)
		_leg_front.fold(0.45, 0.18, arc)
		_leg_back.fold(0.77, 0.34, arc)
	# La cabeza absorbe el paso con un ligero retraso y acompaña la mirada.
	var sway := sin(_walk_phase * 2.0 - 0.9) * _walk_amt
	var desired := Vector2(-6.0 * _recoil + 2.0 * sin(_t * 1.8), 4.0 * sway + 21.0 * _aim + 6.0 * _reload_amt)
	_head_shift = _head_shift.lerp(desired, 1.0 - exp(-18.0 * delta))
	var glance := .22 * _aim - .48 * _upper.rotation + .062 * _reload_amt - .068 * _recoil
	_head_tilt = lerp_angle(_head_tilt, clampf(glance, -.17, .17), 1.0 - exp(-15.0 * delta))
	_outfit.pose(delta, _head_shift, _head_tilt, _walk_amt * sin(_walk_phase * 2.0 - 1.64) * .17 - _recoil * .12)

	# Ambos tipos de agarre pasan por el mismo punto de entrega en el cambio.
	var lower := 0.0
	var stowed := false
	var release := 0.0
	if _swap_t >= 0.0:
		_swap_t += delta / SWAP_TIME
		if _swap_t >= 0.5 and _swap_to != null:
			set_weapon(_swap_to)
			_swap_to = null
		lower = smoothstep(0.0, 1.0, 1.0 - absf(_swap_t * 2.0 - 1.0))
		release = smoothstep(0.24,0.84,lower)
		if _swap_t >= 1.0:
			_swap_t = -1.0
	var throw_u := -1.0
	if _throw_t >= 0.0:
		_throw_t += delta / THROW_TIME
		throw_u = minf(_throw_t, 1.0)
		var env := smoothstep(0.0, 0.16, minf(throw_u, 1.0 - throw_u))
		lower = maxf(lower, env * (0.6 if is_two_handed() else 1.0))
		stowed = not is_two_handed() and env > 0.98
		release = env if is_two_handed() else float(stowed)
	_weapon.visible = not stowed
	_flash.visible = _flash.visible and not stowed

	# El fogonazo es inmediato. El golpe llega al hombro unos milisegundos
	# después y recupera la línea de tiro con un pequeño rebote.
	var kick := smoothstep(0.0, 0.17, 1.0 - _recoil) * pow(minf(1.0, _recoil / 0.83), 2)
	kick -= 0.075 * sin(_recoil * PI)
	var rot := _aim * (1.0 - lower) - kick * _recoil_profile.y * (1.25 if is_boss else 1.0)
	rot += lower * (0.74 if is_two_handed() else 0.93)
	if weapon_id == "bazuca":
		rot -= 0.05
	var low := LOW_TWO_HAND if is_two_handed() else LOW_ONE_HAND
	if _swap_t >= 0.0:
		low = HANDOFF
	var pos := _hold.lerp(low, lower)
	pos += Vector2(-kick * _recoil_profile.x * (1.25 if is_boss else 1.0), 0).rotated(rot)
	pos.y += _bob * (1.0 - lower)
	if is_melee_weapon():
		# La guardia ya va adelantada: el recorrido visible lo da recoger el brazo antes de estirarlo.
		pos += Vector2(74*thrust - 84*windup, -58*thrust + 22*windup)
		if weapon_id == "cuchillo":
			rot += 0.19*windup - 0.13*thrust
	var support := _support.rotated(rot)
	pos = _fit_grips(pos, support, is_two_handed() and release <= 0.0)
	_wpivot.rotation = rot
	_wpivot.position = pos
	_body.position.x = -kick * (14.0 if is_boss else 7.0)
	_outfit.back.position = _body.position

	var active := reloading and _swap_t < 0.0 and throw_u < 0.0 and not is_melee_weapon() and not weapon_id.is_empty()
	# El reloj de combate puede seguir avanzando durante el cambio. Usar
	# el tiempo que queda para dibujar la recarga desde el primer gesto.
	if not reloading or reload_phase < _reload_from:
		_reload_from = 0.0
	elif not active:
		_reload_from = reload_phase
	var u := clampf((reload_phase-_reload_from)/maxf(0.001, 1.0-_reload_from), 0.0, 1.0)
	var pistol := active and weapon_id == "pistola" and u > 0.08 and u < 0.91
	_service_grip = 0.0
	if pistol != _pistol_service:
		_pistol_service = pistol
		_apply_layering(pistol or is_two_handed())
	_props.visible = active
	_elbow = 1.0
	if active:
		_reload_pose(u)
	else:
		_end_reload()
		var free_front := _swing(SH_FRONT, FIST_FRONT, -s)
		if weapon_id.is_empty():
			var gait := smoothstep(0.0, 0.5, _walk_amt)
			free_front = _swing(SH_FRONT, REST_FRONT.lerp(FIST_FRONT, gait), -s)
			var gesture := smoothstep(0.0, 0.14, minf(throw_u, 1.0 - throw_u)) if throw_u >= 0.0 else release
			_elbow = lerpf(-1.0, 1.0, maxf(gait, gesture))
		if throw_u >= 0.0:
			free_front = _throw_hand(throw_u, free_front if weapon_id.is_empty() else LOW_ONE_HAND)
		var free_back := _swing(SH_BACK,FIST_BACK,s)
		if _swap_t >= 0.0:
			free_front = free_front.lerp(HANDOFF, release) if weapon_id.is_empty() else HANDOFF
		if is_two_handed():
			_lock(_hb, pos)
			_lock(_hf, (pos + support).lerp(free_front, release))
			_hf.attached = release <= 0.0
		else:
			if weapon_id == "punos":
				free_back = Vector2(-50,93) + Vector2(-40,31) * thrust
			_hb.follow(free_back, "free", false, delta)
			if _swap_t >= 0.0:
				_hb.pos = free_back.lerp(HANDOFF, release)
				_hb.off = Vector2.ZERO
			_lock(_hf, free_front if stowed or weapon_id.is_empty() else pos)
			_hf.attached = not stowed and not weapon_id.is_empty()
	_solve_arms()
	if _new_pose and is_inside_tree():
		# Evita interpolar desde el origen las piezas recién añadidas.
		reset_physics_interpolation()
		_new_pose = false
	if throw_u >= 0.0:
		_check_release(throw_u)
		if throw_u >= 1.0:
			_throw_t = -1.0
	else:
		_grenade.visible = false


## Mano suelta: cuelga junto a la cadera y se balancea con el paso.
func _swing(shoulder: Vector2, fist: Vector2, s: float) -> Vector2:
	# El brazo libre avanza cuando la pierna del mismo lado retrocede.
	var swing := s * 0.22 if is_boss else -s * 0.46
	var a := swing * _walk_amt + sin(_t * 2.4) * 0.03
	return shoulder + (fist - shoulder).rotated(a)


## IK de dos huesos (longitudes fijas). Con `side` 1 el codo queda hacia abajo/atrás y con -1, al otro lado.
## En los valores intermedios la mano se aleja lo que pida un brazo menos doblado: los huesos no encogen.
func _ik(shoulder: Vector2, target: Vector2, side := 1.0) -> PackedVector2Array:
	var a := UPPER_LEN
	var b := FORE_LEN
	var v := target - shoulder
	var d := clampf(v.length(), absf(a - b) + 1.0, a + b - 0.5)
	var dir := v.normalized() if v.length() > 0.01 else Vector2.DOWN
	var cos_s := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var bend := acos(cos_s) * side
	var elbow := shoulder + dir.rotated(bend) * a
	if absf(side) < 1.0:
		d = a * cos(bend) + sqrt(b * b - pow(a * sin(bend), 2.0))
	return PackedVector2Array([elbow, shoulder + dir * d])


func _solve_arms() -> void:
	debug_slip = 0.0
	for side in 2:
		var sh: Vector2 = SH_FRONT if side == 0 else SH_BACK
		var h: Hand = _hf if side == 0 else _hb
		var limb: Limb = _limb_f if side == 0 else _limb_b
		var spr: Sprite2D = _hand_f if side == 0 else _hand_b
		var r := _ik(sh, h.pos, _elbow if side == 0 else 1.0)
		limb.set_pose(sh, r[0], r[1])
		var sleeve := _sleeve_f if side == 0 else _sleeve_b
		sleeve.rotation = (r[0] - sh).angle() - PI * 0.5
		spr.position = r[1]
		if h.attached:
			debug_slip = maxf(debug_slip, r[1].distance_to(h.pos))
		# agarrada gira con el arma; suelta, con el antebrazo
		var fore := (r[1] - r[0]).angle()
		var want := _wpivot.rotation if h.attached and h.off.length() < 20.0 else fore
		if _swap_t >= 0.0:
			want = lerp_angle(want, 0.0, 1.0 - smoothstep(0.0, 0.25, absf(_swap_t - 0.5)))
		if side == 1 and weapon_id == "pistola" and _props.visible:
			want = lerp_angle(fore, _wpivot.rotation, _service_grip)
		spr.rotation = want


## Brazo delantero al lanzar: saca la granada, la echa atrás por encima del hombro y la suelta.
## `from` es de donde sale y adonde vuelve la mano cuando el arma no es de dos manos.
func _throw_hand(u: float, from: Vector2) -> Vector2:
	# La mano cruza por encima del hombro. La fase de salida se mantiene
	# sincronizada con el callback que crea el proyectil real.
	var rest := FIST_FRONT - SH_FRONT
	var arc := 2.49 * smoothstep(0.18,0.45,u)
	arc += 2.47 * smoothstep(0.45,0.60,u)
	arc += (TAU - 4.96) * smoothstep(0.60,0.91,u)
	var wind := sin(PI * smoothstep(0.18,0.53,u))
	_grenade.visible = u >= 0.16 and u < THROW_RELEASE and not _throw_released
	var hand := SH_FRONT + rest.normalized().rotated(arc) * (rest.length() - 65.0 * wind)
	if not is_two_handed():
		hand = from.lerp(hand, smoothstep(0.14, 0.21, minf(u,1.0-u)))
	return hand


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
	_props.visible = false
	_end_reload()
	_hips.position.y = -FEET_Y
	# animate() acaba de calcular el apoyo real. Entrar y salir desde esa misma pose.
	for leg in [_leg_front, _leg_back]:
		leg.position = leg.position.lerp(leg.pivot, blend)
	_leg_front.fold(kick*.45 + curl*.64, .35*kick, blend)
	_leg_back.fold(trail*.8 + catch*.32, .48*trail, blend)
	_leg_front.rotation = direction*(0.94*kick + 0.14*prone + 0.52*curl)*blend
	_leg_back.rotation = -direction*(0.53*trail + 0.18*catch + 0.24*curl)*blend
	var bend := direction*(-0.36*kick + 0.32*catch - 0.08*prone - 0.52*curl)
	_upper.rotation = lerpf(_upper.rotation,bend,blend)
	_upper.position = _upper.position.lerp(WAIST-WAIST.rotated(bend),blend)
	_wpivot.rotation = lerp_angle(_wpivot.rotation,direction*(0.85*trail-0.18*prone),blend)
	_wpivot.position = _wpivot.position.lerp(_hold+Vector2(-75*direction*trail,-130*kick),blend)
	_elbow = lerpf(_elbow, 1.0, blend)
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
	_outfit.relax()
	_outfit.close_eye(1.0)
	_flash.hide()
	_grenade.hide()
	_props.hide()
	_end_reload()


func _animate_trooper(_s: float, w: float) -> void:
	var stride := smoothstep(0.0, 1.0, w)
	var breath := sin(_t * 2.4) * 10.0 * (1.0 - stride)
	var running := smoothstep(.62, .96, stride)
	# Al caminar la cadera sube sobre el apoyo. En carrera sube al despegar.
	var walk_rise := -13.0 * cos(2.0 * _walk_phase - .30)
	var run_rise := 5.0 - 20.0 * sin(2.0 * _walk_phase + 0.18)
	var rise := lerpf(walk_rise, run_rise, running) * stride
	# Girar alrededor de la cintura mantiene el torso unido a la pelvis.
	var kick := _recoil * _recoil
	var transfer := 24.0 * sin(_walk_phase - 0.18) * stride
	var counter := -0.035 * sin(_walk_phase - 0.40)
	var lean := (lerpf(.035, .075, running) + counter + 0.014 * sin(2.0 * _walk_phase)) * stride
	_upper.rotation = lean - 0.044 * kick + 0.035 * _reload_amt
	var settle := 5.0 * sin(2.0 * _walk_phase - 0.55) * stride
	_upper.position = WAIST - WAIST.rotated(_upper.rotation) + Vector2(
			transfer - 8.0 * kick, breath - rise + settle + 10.0 * _reload_amt)
	_bob = sin(_walk_phase * 2.0 - 0.7) * 8.0 * stride - breath * 0.35
	_root.position.y = FEET_Y
	_running_pose(_walk_phase, stride)


## Jefe: paso corto y pesado (golpe al apoyar), hombros que suben y bajan despacio.
func _animate_boss(s: float, w: float) -> void:
	var breath := sin(_t * 1.5) * 12.0 * (1.0 - w)
	var stomp := pow(absf(cos(_walk_phase - 0.18)), 4.0)
	var rise := (8.0 - 34.0 * stomp) * w
	_upper.rotation = (0.082 - 0.032*s) * w + sin(_t * 1.5) * 0.02 * (1.0 - w)
	_upper.position = WAIST - WAIST.rotated(_upper.rotation) + Vector2(24.0*s*w, breath-rise)
	_bob = stomp * 10.0 * w
	_root.position.y = FEET_Y
	_running_pose(_walk_phase, w)
	var step := int(floor(_walk_phase / PI))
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
var _contact_shadow: Sprite2D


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
		return _outfit.to_global(Vector2(271.5, 362) + HIT_POINTS.head * DOWN)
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
	dead = true
	_outfit.relax()
	_props.visible = false
	_end_reload()
	_wpivot.scale.y = 1.0
	_flash.visible = false
	_grenade.visible = false
	# Si ya yace en el suelo no se suma un segundo giro al de derribo.
	if absf(rotation) > PI * 0.25:
		_outfit.close_eye(1.0)
		var settle := create_tween().set_parallel()
		settle.tween_property(self, "rotation", signf(rotation) * PI * 0.49, 0.18)
		settle.tween_property(self, "position:y", absf(scale.y) * SRC_H * 0.27, 0.18)
		settle.tween_property(_wpivot, "modulate:a", 0.0, 0.24)
		return 0.3
	if not is_zero_approx(rotation):
		var release := create_tween().set_parallel()
		release.tween_property(self, "rotation", 0.0, 0.16)
		release.tween_property(self, "position:y", 0.0, 0.16)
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
		"front": _hf.pos, "back": _hb.pos, "elbow": _elbow,
		"legs": [_leg_front.transform, _leg_back.transform],
		"tail": _outfit.tail_angle,
		"knees": [_leg_front.knee, _leg_back.knee],
		"ankles": [_leg_front.ankle, _leg_back.ankle],
		"boots": [_leg_front.boot.rotation, _leg_back.boot.rotation],
		"drift": clampf(motion.y * 1.3, -95.0, 95.0),
		"tilt": rng.randf_range(-0.07, 0.07)
	}
	# Separar el objeto del torso sin cambiar la pose del primer fotograma.
	var local_pose := _wpivot.transform
	_wpivot.reparent(_root, false)
	_wpivot.transform = _hips.transform * _upper.transform * local_pose
	_wpivot.reset_physics_interpolation()
	_contact_shadow = GroundShadow.sprite(Vector2(830, 141), .42)
	_contact_shadow.show_behind_parent = true
	_contact_shadow.position.y = FEET_Y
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
		var target_pose := Transform2D(rotation_local, pivot)
		var tuck := clampf((1.0 - compression) * 2.2 + absf(trail) + .28 * absf(flex), 0.0, 1.0)
		leg.fold(tuck, flex * .47)
		leg.knee = Vector2(_fall_start.knees[i]).lerp(leg.knee, release)
		leg.ankle = Vector2(_fall_start.ankles[i]).lerp(leg.ankle, release)
		leg._rebuild(lerp_angle(_fall_start.boots[i], leg.boot.rotation, release))
		leg.transform = initial.interpolate_with(target_pose, release)
	_hf.attached = false
	_hb.attached = false
	_elbow = lerpf(_fall_start.elbow, 1.0, release)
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
	_outfit.pose(0.0, shift, lerp_angle(_head_tilt, .08, release), _fall_start.tail * (1.0 - release))
	if _hit_stain and _shot_zone == "head":
		_hit_stain.global_position = shot_point("head")
	_outfit.close_eye(smoothstep(0.0, 0.14, elapsed))
	fall_center = pelvis + Vector2(0, -235).rotated(chest)
	var weight := smoothstep(0.55, 1.0, t)
	# El apoyo pasa de los pies al torso sin desaparecer durante el giro.
	_contact_shadow.position = Vector2(fall_center.x, FEET_Y + float(_fall_start.drift) * t + 60.0 * weight)
	_contact_shadow.scale = Vector2(1180, 240).lerp(Vector2(1660, 282), weight) / _contact_shadow.texture.get_size()
	_contact_shadow.modulate.a = 1.0 - .34 * sin(PI * t)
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
var _cheer_shadow: Sprite2D

func start_cheer() -> void:
	set_opacity(1.0)
	_outfit.smile()
	if not _cheer_shadow:
		_cheer_shadow = GroundShadow.sprite(Vector2(560, 116), .44)
		add_child(_cheer_shadow)
		move_child(_cheer_shadow,0)
	_cheer_shadow.position.y = FEET_Y
	_props.visible = false
	_end_reload()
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
	_outfit.back.position = _body.position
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
				4: # Equilibrio sobre el casco con braceo alterno.
					var up := smoothstep(0.0, 0.34, t)
					tilt = PI * up
					shift = Vector2(0,-FEET_Y) - Vector2(0,-FEET_Y).rotated(tilt)
					shift.y -= 175 * sin(PI * up) + up * (46 + 18 * absf(wave))
					rise = 0.0
					lean = 0.0
					step = 0.48 * wave
					near = Vector2(147 + 30 * wave, -123 + 63 * wave)
					far = Vector2(-147 + 30 * wave, -123 - 63 * wave)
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
	# Proyecta el centro sobre el suelo, incluso cuando gira sobre el casco.
	var center := _root.transform * Vector2(0,-FEET_Y)
	var air_height := clampf(-center.y / 760.0, 0, 1)
	_cheer_shadow.position.x = center.x
	_cheer_shadow.modulate.a = 1.0 - air_height * .70
	_cheer_shadow.scale = Vector2(1120 + absf(sin(tilt)) * 410, 232) / _cheer_shadow.texture.get_size() * (1.0 + .18 * air_height)
	_upper.rotation = lean
	_upper.position = WAIST - WAIST.rotated(lean) + Vector2(0,-rise)
	if run and leave == 0:
		_running_pose(phase, 1.0)
	else:
		for leg in [_leg_front, _leg_back]:
			var lift := 0.0
			var foot_slide: float = 58.0 * step * leg.side
			if not run and style in [0,5]:
				lift = maxf(0.0, pulse * leg.side) * (143.0 if style == 5 else 54.0)
			if run and leave == 1 and not leg.near:
				lift = 96 * _leg_kick
				foot_slide -= 115 * _leg_kick
			if run and leave in [3,4,5]:
				lift = absf(step) * 96.0
			leg.pose(leg.pivot - Vector2(0, rise), Vector2(21 + leg.side * Leg.SIDE_REST + foot_slide, FEET_Y - lift), lift * .0026, lift * .4)
	var follow := 1.0 - exp(-delta * (32.0 if run else 24.0))
	_elbow = 1.0 if _elbow > 0.98 else lerpf(_elbow, 1.0, follow)
	_hf.pos = _hf.pos.lerp(SH_FRONT + near, follow)
	_hb.pos = _hb.pos.lerp(SH_BACK + far, follow)
	_solve_arms()
	if run and leave == 3:
		_ride.hand = _root.to_local(_hand_f.global_position)
	_outfit.pose(delta, Vector2(2 * beat, 4 * pulse), -.055 * beat, .18 * pulse)

var _ride: VictoryRide
var _leg_kick := 0.0

class VictoryRide extends Node2D:
	var kind: int
	var time: float
	var hand := Vector2.ZERO
	const INK := Color("242033")

	func _draw() -> void:
		if kind == 1:
			for x in [-225,225]:
				var hub := Vector2(x,91)
				draw_circle(hub,60,INK,true,-1,true)
				draw_circle(hub,39,Color("f7bb40"),true,-1,true)
				draw_circle(hub + Vector2.from_angle(time*25)*16,14,INK,true,-1,true)
			var deck := PackedVector2Array([Vector2(-385,-32),Vector2(-300,16),Vector2(300,16),Vector2(385,-32)])
			draw_polyline(deck,INK,81,true)
			draw_polyline(deck,Color("df493d"),42,true)
			draw_line(Vector2(-230,9),Vector2(174,9),Color("ffb456"),13,true)
		elif kind == 2:
			draw_line(Vector2(0,-460),Vector2(0,155),INK,66)
			draw_line(Vector2(0,-460),Vector2(0,155),Color.GOLD,32)
			for y in [-460,10]:
				draw_line(Vector2(-206,y),Vector2(206,y),INK,72)
				draw_line(Vector2(-185,y),Vector2(185,y),Color.DEEP_SKY_BLUE,39)
			for i in 4:
				draw_line(Vector2(-49,45+i*21), Vector2(49,33+i*21), INK,18,true)
			draw_circle(Vector2(0,145),48,INK,true,-1,true)
			draw_circle(Vector2(0,145),26,Color("f9653b"),true,-1,true)
		else:
			var centers: Array[Vector2] = []
			for i in 3:
				var pos := Vector2(400 + i*222 + 45*sin(time*6+i*.4),-1520 - (i%2)*189 + 19*sin(time*4+i))
				centers.append(pos)
				var knot := pos + Vector2(0,158)
				var mid := hand.lerp(knot,.5) + Vector2(28*sin(time*6),0)
				draw_polyline([hand,mid,knot],INK,14,true)
			for i in 3:
				var paint: Color = [Color("f05a49"),Color("ffca40"),Color("22bbdc")][i]
				var pos := centers[i]
				draw_set_transform(pos, 0.06*sin(time*5+i), Vector2(.96,1.10))
				draw_colored_polygon([Vector2(0,96), Vector2(-36,180), Vector2(36,180)],INK)
				draw_circle(Vector2.ZERO,155,INK,true,-1,true)
				draw_circle(Vector2.ZERO,135,paint.darkened(.26),true,-1,true)
				draw_circle(Vector2(-13,-16),114,paint,true,-1,true)
				draw_arc(Vector2.ZERO,95,3.54,4.39,12,Color("fff8ce"),21,true)
				draw_circle(Vector2(-84,-10),13,Color.WHITE,true,-1,true)
