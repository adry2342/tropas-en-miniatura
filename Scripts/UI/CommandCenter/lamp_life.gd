extends TextureRect
## Luz de la lámpara de MANDO CENTRAL (lamp_light.png, de _dev/art/base/fondo.py). Se suma a la pared, respira
## despacio y muy de vez en cuando parpadea, como una bombilla vieja.

const LAMP := Vector2(960, 126)
## Punto de la imagen en el que está la bombilla.
const BULB := Vector2(380, 112)
const POWER := 0.42

var _t := 0.0
var _next := randf_range(5.0, 11.0)
## Instantes que quedan del parpadeo: [segundos, luz].
var _dips: Array[Vector2] = []
var _light := 1.0


func _ready() -> void:
	texture = preload("res://Assets/CommandCenter/lamp_light.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = LAMP - BULB
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


func _process(delta: float) -> void:
	_t += delta
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(9.0, 20.0)
		for i in randi_range(1, 3):
			_dips.append(Vector2(randf_range(0.04, 0.09), randf_range(0.45, 0.75)))
			_dips.append(Vector2(randf_range(0.05, 0.16), 1.0))
	var goal := 1.0
	if not _dips.is_empty():
		goal = _dips[0].y
		_dips[0].x -= delta
		if _dips[0].x <= 0.0:
			_dips.pop_front()
	# Baja de golpe y vuelve con un poco de inercia
	_light = goal if goal < _light else move_toward(_light, goal, delta * 6.0)
	self_modulate.a = POWER * _light * (0.95 + 0.05 * sin(_t * 0.9))
