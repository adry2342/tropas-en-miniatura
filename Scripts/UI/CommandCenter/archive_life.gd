extends CCLife
## Parte viva de archive.png: libro que asoma, carpetas del cajón abierto y luz del flexo con motas de polvo.

const BOOK := preload("res://Assets/CommandCenter/archive_libro.png")
const FOLDERS: Array[Texture2D] = [
	preload("res://Assets/CommandCenter/archive_carpeta1.png"),
	preload("res://Assets/CommandCenter/archive_carpeta2.png"),
	preload("res://Assets/CommandCenter/archive_carpeta3.png"),
]
const DRAWER := preload("res://Assets/CommandCenter/archive_cajon.png")
const LIGHT := preload("res://Assets/CommandCenter/archive_luz.png")
## Esquina de cada carpeta y cuánto sube al asomar.
const FOLDER_AT: Array[Vector2] = [Vector2(250, 182), Vector2(250, 189), Vector2(250, 196)]
const FOLDER_RISE: Array[float] = [12.0, 9.0, 5.0]
const FOLDER_TILT: Array[float] = [0.0, -0.035, 0.02]
## Pie del libro en la balda y su medida.
const BOOK_AT := Vector2(130, 255)
const BOOK_ANCHOR := Vector2(13, 57)
const BOOK_SIZE := Vector2(16, 49)
const PAGES := Color("fbeccb")
const COVER := Color("cf6250")
const MOTES := 4

var _top := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _rim := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _live() -> void:
	var hop := sin(kick * PI)
	_book(hover + 0.45 * hop)
	for i in FOLDERS.size():
		var up := smoothstep(0.12 * i, 0.76 + 0.12 * i, hover)
		var lift := up * FOLDER_RISE[i] + hop * (4.0 - i)
		layer(FOLDERS[i], FOLDER_AT[i] + Vector2(52, 60.0 - lift), Vector2(52, 60), up * FOLDER_TILT[i])
	layer(DRAWER, Vector2(248, 222))
	_lamp()


## El libro se vuelca hacia quien mira: baja, se inclina y enseña el canto de las hojas.
func _book(out: float) -> void:
	var foot := BOOK_AT + Vector2(3.0, 9.0) * out
	var angle := 0.1 * out
	var zoom := Vector2(1.0 + 0.07 * out, 1.0 - 0.03 * out)
	if out > 0.04:
		var pose := Transform2D(angle, zoom, 0.0, foot)
		var half := BOOK_SIZE.x * 0.5
		_top[0] = BOOK_AT + Vector2(-half, -BOOK_SIZE.y)
		_top[1] = BOOK_AT + Vector2(half, -BOOK_SIZE.y)
		_top[2] = pose * Vector2(half, -BOOK_SIZE.y + 3.0)
		_top[3] = pose * Vector2(-half, -BOOK_SIZE.y + 3.0)
		draw_colored_polygon(_top, PAGES)
		draw_line(_top[0] + Vector2(2, 0), _top[3] + Vector2(2, 0), COVER, 3.0, true)
		draw_line(_top[1] - Vector2(2, 0), _top[2] - Vector2(2, 0), COVER, 3.0, true)
		for i in 5:
			_rim[i] = _top[i % 4]
		stroke(_rim, INK, 3.0)
	layer(BOOK, foot, BOOK_ANCHOR, angle, zoom)


func _lamp() -> void:
	# Cada pocos segundos la bombilla flojea un instante.
	var beat := fposmod(t, 7.3)
	var dip := 0.22 * exp(-pow((beat - 5.0) * 7.0, 2.0)) + 0.14 * exp(-pow((beat - 5.45) * 9.0, 2.0))
	var power := lerpf(0.56, 0.84, hover) + 0.03 * wave(2.1) - dip + 0.15 * kick
	layer(LIGHT, Vector2(240, 36), Vector2.ZERO, 0.0, Vector2.ONE, Color(1, 1, 1, clampf(power, 0.0, 1.0)))
	for i in MOTES:
		var down := fposmod(t * 0.035 + i * 0.381, 1.0)
		var side := 0.5 + 0.36 * sin(t * 0.31 + i * 2.4)
		var from := Vector2(364, 52).lerp(Vector2(268, 142), down)
		var to := Vector2(404, 74).lerp(Vector2(424, 148), down)
		var at := from.lerp(to, side) + Vector2(0, 2.5 * sin(t * 0.9 + i))
		draw_circle(at, 1.2 + 0.35 * (i % 3), Color(1.0, 0.98, 0.86, sin(down * PI) * (0.3 + 0.2 * hover)), true, -1.0, true)
