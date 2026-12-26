class_name GuardBond
extends Node2D
## Unión de Carne de cañón entre el protector y su protegido. Es solo dibujo: el reparto del daño está en
## `troop.gd` y avisa con `absorb`.
##  - Al empezar, el protector lanza un escudo atado a una cadena. Llega al protegido, la cadena se tensa y se rompe.
##  - Después no queda nada cruzando el campo: solo una insignia pequeña junto a la vida de cada uno.
##  - Con cada golpe repartido, el escudo salta delante del protegido y un tramo de cadena al rojo corre hasta el
##    protector, que acusa su parte.

const FLY := 0.42                 ## lo que tarda el escudo en llegar
const TAUT := 0.30                ## cadena tensa y vibrando
const FALL := 0.45                ## eslabones cayendo
const RUN := 0.28                 ## lo que tarda un golpe en recorrer la cadena
const PITCH := 11.0               ## separación entre eslabones
const TAIL := 74.0                ## largo del tramo de cadena que corre con cada golpe
const HOT := Color("ff8a3c")
const CHAIN := [Color("ffcb4d"), Color("c9d6e6")]     ## dorada la nuestra, de acero la enemiga
const SHIELD := ["escudo_guardia", "escudo_guardia_rival"]

var guardian: Node2D
var ward: Node2D

var _age := 0.0
var _side := 0
var _leaving := 0.0
var _pulses: Array[float] = []    ## avance de cada golpe, de 0 (protegido) a 1 (protector)
var _struck := 0.0                ## el protector acaba de recibir su parte
var _guarded := 0.0               ## el escudo del protegido acaba de parar algo
var _front := Node2D.new()        ## escudos y destellos, por delante de las figuras


static func tie(protector: Node2D, protected: Node2D) -> GuardBond:
	var parent := protector.get_parent()
	if parent == null:
		return null
	var bond := GuardBond.new()
	bond.guardian = protector
	bond.ward = protected
	bond._side = 0 if protector.team == 0 else 1
	parent.add_child(bond)
	return bond


func _ready() -> void:
	z_index = -1 # detrás de las figuras y por encima del suelo
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_front.z_as_relative = false
	_front.z_index = 9
	_front.draw.connect(_draw_front)
	add_child(_front)


## El protector acaba de quedarse con parte de un golpe.
func absorb() -> void:
	_guarded = 1.0
	if _age > FLY and (_pulses.is_empty() or _pulses[-1] > 0.45): # una ráfaga no los amontona
		_pulses.append(0.0)


func _process(delta: float) -> void:
	if not is_instance_valid(guardian) or not is_instance_valid(ward):
		queue_free()
		return
	if _leaving > 0.0 or guardian.is_dead or ward.is_dead or guardian.celebrating or ward.celebrating:
		_leaving += delta / 0.3
		if _leaving >= 1.0:
			queue_free()
			return
	_age += delta
	_struck = move_toward(_struck, 0.0, delta * 3.2)
	_guarded = move_toward(_guarded, 0.0, delta * 2.6)
	for i in range(_pulses.size() - 1, -1, -1):
		_pulses[i] += delta / RUN
		if _pulses[i] >= 1.0:
			_pulses.remove_at(i)
			_struck = 1.0
	queue_redraw()
	_front.queue_redraw()


func _tall(who: Node2D) -> float:
	return who._sprite_height


func _chest(who: Node2D) -> Vector2:
	return to_local(who.global_position) + Vector2(0, _tall(who) * 0.14)


## Lado hacia el que mira: 1 a la derecha.
func _ahead(who: Node2D) -> float:
	return signf(who.rig.scale.x) if who.get("rig") else 1.0


## Dónde va el escudo que lanza el protector: un arco alto que cae sobre el protegido.
func _thrown(k: float) -> Vector2:
	var a := _chest(guardian)
	var b := _chest(ward)
	return a.lerp(b, k) - Vector2(0, sin(k * PI) * minf(20.0 + a.distance_to(b) * 0.16, 62.0))


# ================================================================ cadena (detrás de las figuras)

func _draw() -> void:
	if not is_instance_valid(guardian) or not is_instance_valid(ward):
		return
	var fade := 1.0 - _leaving
	if _age < FLY + TAUT + FALL:
		_draw_cast(fade)
	for k in _pulses:
		_draw_run(k, fade)
	draw_set_transform(Vector2.ZERO)


## La cadena sigue al escudo, se tensa de golpe y se deshace.
func _draw_cast(fade: float) -> void:
	var k := clampf(_age / FLY, 0.0, 1.0)
	var a := _chest(guardian)
	var b := _thrown(ease(k, 0.7))
	var span := a.distance_to(b)
	var count := int(span / PITCH)
	if count < 2:
		return
	var side := (b - a).orthogonal().normalized()
	var tense := clampf((_age - FLY) / TAUT, 0.0, 1.0)
	var fall := _age - FLY - TAUT
	var slack := minf(8.0 + span * 0.10, 30.0) * (1.0 - k)
	var tint: Color = CHAIN[_side]
	var angle := (b - a).angle()
	for i in range(1, count):
		var u := i / float(count)
		var at := a.lerp(b, u) + Vector2(0, slack * 4.0 * u * (1.0 - u)) - Vector2(0, sin(u * PI) * 10.0 * (1.0 - k))
		var turn := angle
		var size := 1.0
		var alpha := fade
		if k < 1.0: # los eslabones recién salidos llegan con un salto
			at += side * sin(u * 9.0 - _age * 26.0) * 4.0 * sin(u * PI)
			size = 1.0 + 0.35 * smoothstep(0.75, 1.0, u)
		elif fall < 0.0:
			at += side * sin(u * PI * 3.0) * cos(_age * 75.0) * 5.0 * (1.0 - tense) * (1.0 - tense)
		else: # cada eslabón cae por su cuenta, empezando por el centro
			var late := absf(u - 0.5) * 0.18
			var t := maxf(0.0, fall - late)
			var spin := fposmod(sin(i * 12.9898) * 43758.5453, 1.0) - 0.5
			at += Vector2(spin * 70.0 * t, -46.0 * t + 420.0 * t * t)
			turn += spin * 16.0 * t
			alpha *= 1.0 - smoothstep(0.45, 1.0, t / (FALL - 0.09))
		var glow := (1.0 - tense) if k >= 1.0 else 0.0
		_link(at, turn, i % 2 == 0, size, Color(tint.lerp(Color.WHITE, glow * 0.7), alpha))


## Tramo de cadena encendido que lleva el golpe del protegido al protector.
func _draw_run(k: float, fade: float) -> void:
	var a := _chest(ward)
	var b := _chest(guardian)
	var span := a.distance_to(b)
	var way := (b - a).normalized()
	var head := span * k * k * (3.0 - 2.0 * k)
	var tint: Color = CHAIN[_side]
	for i in range(int(span / PITCH) + 1):
		var behind := head - i * PITCH
		if behind < 0.0 or behind > TAIL:
			continue
		var near := 1.0 - behind / TAIL
		var at := a + way * (i * PITCH) - Vector2(0, sin(behind / TAIL * PI) * 5.0)
		var color := tint.lerp(HOT, smoothstep(0.25, 0.7, near)).lerp(Color.WHITE, smoothstep(0.8, 1.0, near) * 0.8)
		_link(at, way.angle(), i % 2 == 0, 0.7 + 0.6 * near, Color(color, smoothstep(0.0, 0.35, near) * fade))


func _link(at: Vector2, angle: float, flat: bool, size: float, color: Color) -> void:
	draw_set_transform(at, angle)
	FxArt.stamp(self, "eslabon" if flat else "eslabon_canto", Vector2.ZERO, (18.0 if flat else 13.0) * size, color)


# ================================================================ escudos (delante de las figuras)

func _draw_front() -> void:
	if not is_instance_valid(guardian) or not is_instance_valid(ward):
		return
	var fade := 1.0 - _leaving
	var art: String = SHIELD[_side]
	if _age < FLY:
		var k := ease(_age / FLY, 0.7)
		# Gira sobre sí mismo mientras vuela: el ancho pasa por cero y vuelve.
		var flip := absf(cos(k * PI * 3.0))
		_shield(art, _thrown(k), 25.0 + 9.0 * sin(k * PI), maxf(flip, 0.16), k * TAU * 0.5 * _ahead(guardian) * (1.0 - k), fade)
	else:
		_badge(ward, art, 1.0 + 0.7 * _guarded, fade)
		_badge(guardian, art, 1.0 + 0.7 * _struck, fade)
		# Llega y se planta.
		var landed := (_age - FLY) / 0.34
		if landed < 1.0:
			_burst(_chest(ward), landed, _tall(ward) * 0.62, CHAIN[_side], fade)
			_shield(art, _chest(ward), _tall(ward) * lerpf(0.62, 0.40, ease(landed, 0.3)), 1.0, 0.0, fade * (1.0 - smoothstep(0.7, 1.0, landed)))
	# Un golpe repartido: el escudo salta delante del protegido…
	if _guarded > 0.0 and _age > FLY + 0.34:
		var t := 1.0 - _guarded
		var pop := 1.0 + 0.45 * sin(minf(t * 3.4, 1.0) * PI) * (1.0 - t)
		var at := _chest(ward) + Vector2(_ahead(ward) * (0.36 - 0.07 * (1.0 - smoothstep(0.0, 0.25, t))), -0.02) * _tall(ward)
		var seen := fade * (1.0 - smoothstep(0.55, 1.0, t))
		_shield(art, at, _tall(ward) * 0.34 * pop, 0.86, 0.0, seen)
		if t < 0.4:
			_burst(at, t / 0.4, _tall(ward) * 0.40, Color.WHITE, seen)
	# … y el protector acusa su parte.
	if _struck > 0.0:
		_burst(_chest(guardian), 1.0 - _struck, _tall(guardian) * 0.50, HOT, fade)


## Insignia al final de la barra de vida, donde no tapa a nadie. Dice quién está unido a quién.
func _badge(who: Node2D, art: String, size: float, fade: float) -> void:
	var born := clampf((_age - FLY - 0.2) / 0.2, 0.0, 1.0)
	if born <= 0.0:
		return
	var top: float = -_tall(who) * 0.49 - 5.0 - who._bar_lift
	_shield(art, to_local(who.global_position) + Vector2(-34.0, top), 13.0 * size * ease(born, 0.4), 1.0, 0.0, fade)


## `turned` estrecha el escudo como si girase sobre su eje.
func _shield(art: String, at: Vector2, width: float, turned: float, angle: float, alpha: float) -> void:
	if alpha <= 0.01:
		return
	_front.draw_set_transform(at, angle, Vector2(turned, 1.0))
	FxArt.stamp(_front, art, Vector2.ZERO, width, Color(1, 1, 1, alpha))
	_front.draw_set_transform(Vector2.ZERO)


## Destello de dibujos: astillas que salen disparadas y encogen.
func _burst(at: Vector2, k: float, reach: float, color: Color, alpha: float) -> void:
	var out := 1.0 - (1.0 - k) * (1.0 - k)
	var size := 1.0 - k * k
	if size < 0.05 or alpha <= 0.01:
		return
	for i in 8:
		var angle := TAU * i / 8.0 + 0.2
		var far := reach * (1.0 if i % 2 else 0.78)
		_front.draw_set_transform(at + Vector2.from_angle(angle) * far * lerpf(0.55, 1.0, out), angle)
		FxArt.stamp(_front, "astilla", Vector2.ZERO, reach * (0.42 if i % 2 else 0.30) * size, Color(color.lerp(Color.WHITE, 0.25), alpha))
	_front.draw_set_transform(Vector2.ZERO)
