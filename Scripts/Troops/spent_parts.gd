class_name SpentParts
extends Node2D
## Vainas, cartuchos y cargadores que las tropas tiran al suelo. Un solo nodo por escena dibuja todas las
## piezas, con un tope: al superarlo desaparece la más antigua. Es decorativo y no afecta al combate.

const MAX_PARTS := 90
const REST := 4.0      # segundos en el suelo antes de borrarse
const FADE := 0.7
const GRAVITY := 11.0  # en alturas de tropa por segundo²

var parts: Array[Dictionary] = []
var _air := Node2D.new()


## El nodo de piezas de `parent` (lo crea la primera vez).
static func of(parent: Node) -> SpentParts:
	var node := parent.get_node_or_null("SpentParts") as SpentParts
	if node == null:
		node = SpentParts.new()
		node.name = "SpentParts"
		parent.add_child(node)
	return node


func _init() -> void:
	z_index = FxArt.GROUND_Z
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_air.z_index = 1 - z_index # relativo: hasta tocar el suelo se ve por delante de quien la suelta
	_air.draw.connect(_paint.bind(_air, false))
	add_child(_air)
	set_process(false)


## `part` llega de TroopRig.part_dropped: texture, at, angle, scale, velocity, spin y height (de la tropa).
func drop(part: Dictionary, ground: float) -> void:
	if part.get("texture") == null:
		return
	if parts.size() >= MAX_PARTS:
		parts.pop_front()
	var p := part.duplicate()
	# Su base, y no su centro, queda a la altura de los pies.
	var dims: Vector2 = p.texture.get_size() * absf(p.scale.y)
	p.ground = ground + randf_range(-0.01, 0.02) * p.height - minf(dims.x, dims.y) * 0.5
	p.age = 0.0
	p.bounces = 0
	p.landed = false
	parts.append(p)
	set_process(true)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	for p in parts:
		if p.landed:
			p.age += delta
			continue
		p.velocity.y += GRAVITY * p.height * delta
		p.at += p.velocity * delta
		p.angle += p.spin * delta
		if p.at.y >= p.ground and p.velocity.y > 0.0:
			p.at.y = p.ground
			p.bounces += 1
			p.velocity = Vector2(p.velocity.x * 0.45, -p.velocity.y * 0.3)
			p.spin *= 0.4
			if p.bounces > 2 or absf(p.velocity.y) < 0.5 * p.height:
				p.landed = true
	parts = parts.filter(func(p): return p.age < REST + FADE)
	# Al posarse queda tumbada sobre su lado largo.
	for p in parts:
		if p.landed:
			var flat: float = roundf((p.angle - p.lie) / PI) * PI + p.lie
			p.angle = lerp_angle(p.angle, flat, 1.0 - exp(-18.0 * delta))
	if parts.is_empty():
		set_process(false)
	queue_redraw()
	_air.queue_redraw()


func _draw() -> void:
	_paint(self, true)


## Desde el primer bote la pieza pertenece al suelo y nadie queda por debajo de ella.
func _paint(on: Node2D, grounded: bool) -> void:
	for p in parts:
		if (p.bounces > 0) != grounded:
			continue
		var alpha := 1.0 - clampf((p.age - REST) / FADE, 0.0, 1.0)
		var tex: Texture2D = p.texture
		if p.landed:
			on.draw_set_transform(p.at + Vector2(0, 0.012 * p.height), 0.0, Vector2(1.0, 0.3))
			on.draw_circle(Vector2.ZERO, tex.get_size()[tex.get_size().max_axis_index()] * absf(p.scale.y) * 0.46, Color(0.08, 0.07, 0.1, 0.28 * alpha))
		on.draw_set_transform(p.at, p.angle, p.scale)
		on.draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, alpha))
	on.draw_set_transform(Vector2.ZERO)
