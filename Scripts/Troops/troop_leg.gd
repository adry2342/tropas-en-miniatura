extends Node2D
## Cadena cadera → rodilla → tobillo, dibujada en el plano de tres cuartos.
## Las dos pistas de apoyo tienen el mismo ritmo y distinta profundidad.
const Art = preload("res://Scripts/Troops/figurine_art.gd")
const SOLE := 108.0
const SIDE_REST := 154.0
const HEAVY_STRIDE := 0.69
const CONTACT_TRAVEL := 45.0 * 12.0
# Avance, elevación del talón, inclinación de la bota y avance de rodilla.
# Contacto, carga, empuje, despegue, recuperación, extensión y contacto.
const STRIDE := [
	Vector4(104,0,0,8), Vector4(59,0,0,20), Vector4(14,0,0,24),
	Vector4(-31,0,0,18), Vector4(-76,0,0,7), Vector4(-113,8,.055,0),
	Vector4(-133,51,.265,9), Vector4(-114,92,.40,43), Vector4(-63,111,.31,77),
	Vector4(8,91,.14,82), Vector4(82,64,-.07,67), Vector4(128,24,-.11,26)
]
var boot := Sprite2D.new()
var thigh := Sprite2D.new()
var shin := Sprite2D.new()
var near: bool
var pivot: Vector2
var side: float
var knee: Vector2
var ankle: Vector2

func _init(front: bool, hip: Vector2) -> void:
	near = front
	side = 1.0 if front else -1.0
	pivot = hip
	position = hip
	for sprite in [boot, shin, thigh]:
		add_child(sprite)
		sprite.centered = false
		sprite.offset = Vector2(-56,-36) if sprite == boot else Vector2(-54,-46)
		sprite.scale = Vector2(2, 2)
	boot.texture = Art.boot(front)
	rest()


func dress(enemy: bool) -> void:
	thigh.texture = Art.leg_piece(enemy, near, true)
	shin.texture = Art.leg_piece(enemy, near, false)


static func sample(cycle: float) -> Vector4:
	var u := fposmod(cycle, 1.0) * STRIDE.size()
	var i := floori(u)
	var a: Vector4 = STRIDE[i]
	var p := a.cubic_interpolate(STRIDE[(i+1)%12], STRIDE[(i+11)%12], STRIDE[(i+2)%12], u-i)
	if u < 4.0:
		# La suela viaja a velocidad constante durante el apoyo.
		p.x = 104.0 - 45.0 * u
		p.y = 0.0
		p.z = 0.0
	return p


func step(phase: float, weight: float, pelvis: Vector2, heavy: bool) -> void:
	var key := sample(phase / TAU + (0.0 if near else 0.5))
	var stride := weight * (HEAVY_STRIDE if heavy else 1.0)
	# En tres cuartos el apoyo lejano queda algo detrás de su cadera.
	# La bota cercana recoge el talón bajo el muslo, sin tapar la de apoyo.
	var advance := key.x - (0.0 if near else 29.0)
	if near and advance < -76.0:
		advance = -76.0 + (advance + 76.0) * 0.46
	var pitch := key.z * stride
	var lift := maxf(key.y, 0.0) * stride
	# Al pivotar sobre puntera o talón se descuenta la esquina más baja.
	var clearance := maxf(0, (154.0 if pitch > 0 else -98.0) * sin(pitch) + SOLE * (cos(pitch)-1))
	var sole := Vector2(21 + side * SIDE_REST + advance * stride, 672 - maxf(lift, clearance))
	pose(pivot + pelvis, sole, pitch, key.w * stride)


func rest() -> void:
	pose(pivot, Vector2(21 + side * SIDE_REST, 672), 0.0, 0.0)


func pose(hip: Vector2, sole: Vector2, pitch: float, drive: float) -> void:
	transform = Transform2D(0.0, hip)
	ankle = sole - hip - Vector2(0, SOLE)
	var bend := sqrt(maxf(0.0, 134.0 * 134.0 - ankle.length_squared() * 0.25))
	var forward := Vector2(ankle.y, -ankle.x).normalized()
	knee = ankle * 0.5 + forward * (0.49 * bend + drive * 0.56)
	knee.y = clampf(knee.y, 36.0, maxf(36.0, ankle.y - 36))
	# Restringe solo la pierna lejana durante la recogida, sin cruzar la otra cadera.
	if not near:
		knee.x = 78.0 * tanh(knee.x / 78.0)
	_rebuild(pitch)


func fold(amount: float, pitch: float, blend := 1.0) -> void:
	# La cadera gira con la caída. La pantorrilla continúa plegándose bajo el muslo.
	knee = knee.lerp(Vector2(30 + amount * 84, 125 - amount * 37), blend)
	ankle = ankle.lerp(Vector2(17 - amount * 42, 248 - amount * 107), blend)
	_rebuild(lerp_angle(boot.rotation, pitch, blend))


func _rebuild(pitch: float) -> void:
	thigh.rotation = knee.angle() - PI/2
	thigh.scale.y = maxf(1.05, knee.length() / 55.0)
	shin.position = knee
	shin.rotation = (ankle-knee).angle() - PI/2
	shin.scale.y = maxf(1.1, ankle.distance_to(knee) / 55.0)
	boot.position = ankle
	boot.rotation = pitch
