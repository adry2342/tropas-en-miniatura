extends Node2D
## Prueba aislada del atlas B. Cada columna de la escena muestra una acción.
const SHEET := preload("res://_dev/previews/recluta.png")
const CLIPS := ["Reposo", "Carrera", "Disparo", "Recarga"]
const SECONDS := [2.0, 0.72, 0.95, 1.65]
var elapsed := 0.0
var playing := true

func _ready() -> void:
	assert(SHEET.get_size() == Vector2(1536, 2048))
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var size := get_viewport_rect().size
	scale = Vector2.ONE * minf(size.x / 1152, size.y / 648)
	position = (size - Vector2(1152, 648) * scale) / 2

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_SPACE:
			playing = not playing
		elif event.keycode == KEY_RIGHT:
			playing = false
			elapsed += 1.0 / 60.0
			queue_redraw()

func _process(delta: float) -> void:
	if playing:
		elapsed += delta
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,1152,648), Color("cde3dd"))
	draw_rect(Rect2(0,358,1152,290), Color("e9c585"))
	for i in CLIPS.size():
		var frame := i * 12 + floori(fposmod(elapsed, SECONDS[i]) * 12 / SECONDS[i])
		var src := Rect2(frame % 6 * 256, floori(frame / 6.0) * 256, 256, 256)
		var x := 144 + i * 288
		draw_string(ThemeDB.fallback_font, Vector2(x-140,76), CLIPS[i], HORIZONTAL_ALIGNMENT_CENTER, 280, 24, Color("203440"))
		for side in [256, 96]:
			var floor_y := 358 if side == 256 else 508
			var rect := Rect2(x - side * 0.5, floor_y - 233 * side / 256.0, side, side)
			draw_texture_rect_region(SHEET, rect, src)
	draw_string(ThemeDB.fallback_font, Vector2(0,590), "Espacio para pausar o seguir     ·     Flecha derecha para avanzar 1/60 s", HORIZONTAL_ALIGNMENT_CENTER, 1152, 18, Color("203440"))
