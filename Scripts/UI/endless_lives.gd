extends HBoxContainer
## El mismo indicador en formación y combate. Solo las transiciones reales
## de vida disparan el efecto de pérdida, nunca la carga de la partida.
const Art := preload("res://Scripts/UI/supply_art.gd")
const EMPTY := Color(0.35, 0.41, 0.56, 0.62)
var _count := -1
var _clock := 0.0
var _lost_at := [-1.0, -1.0, -1.0]


func _init(px: int = 28) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 1)
	for i in 3:
		add_child(UiKit.icon_rect(Art.icon("health"), px))


func _ready() -> void:
	set_lives(GameStateManager.endless_lives)


func set_lives(count: int) -> void:
	if count == _count:
		return
	for i in 3:
		_lost_at[i] = 0.0 if i >= count and i < _count else -1.0
		get_child(i).modulate = Color.WHITE if i < count or _lost_at[i] >= 0 else EMPTY
	_count = count


func _process(delta: float) -> void:
	_clock += delta
	for i in 3:
		var heart := get_child(i) as TextureRect
		heart.pivot_offset = heart.size * 0.5
		if _lost_at[i] >= 0:
			_lost_at[i] += delta
			var t := minf(1.0, _lost_at[i] / 0.68)
			heart.rotation = sin(TAU * 3 * t) * 0.32 * (1.0 - t)
			heart.scale = Vector2.ONE * (1.0 + 0.36 * sin(TAU * t))
			heart.modulate = Color(1.9, 1.55, 1.3).lerp(EMPTY, smoothstep(0.2, 0.82, t))
			if t >= 1:
				_lost_at[i] = -1.0
		elif i < _count:
			var beat := fposmod(_clock - 0.095 * i, 0.96 if _count == 1 else 1.85)
			var pulse := sin(PI * clampf(beat / 0.23, 0, 1))
			pulse += 0.56 * sin(PI * clampf((beat - 0.26) / 0.21, 0, 1))
			heart.scale = Vector2.ONE * (1.0 + pulse * (0.18 if _count == 1 else 0.11))
		else:
			heart.scale = Vector2.ONE
