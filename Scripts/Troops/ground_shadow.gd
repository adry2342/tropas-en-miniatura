extends RefCounted
## Una sola textura de penumbra compartida por todos los tamaños y escenas.
static var _soft: GradientTexture2D


static func texture() -> Texture2D:
	if _soft == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.22, 0.48, 0.72, 0.89, 1.0])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.93), Color(1,1,1,.61),
				Color(1,1,1,.23), Color(1,1,1,.045), Color(1,1,1,0)])
		_soft = GradientTexture2D.new()
		_soft.width = 256
		_soft.height = 96
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(.5,.5)
		_soft.fill_to = Vector2(1,.5)
		_soft.gradient = ramp
	return _soft


static func paint(canvas: CanvasItem, at: Vector2, radii: Vector2, density: float) -> void:
	canvas.draw_texture_rect(texture(), Rect2(at - radii, radii * 2), false,
			Color(.115, .072, .115, density))


static func sprite(radii: Vector2, density: float) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture = texture()
	node.scale = radii * 2 / node.texture.get_size()
	node.self_modulate = Color(.115, .072, .115, density)
	return node
