extends "res://_dev/previews/terrain_squads.gd"
## Segunda muestra exploratoria. No cambia las campañas ni el ensayo principal.
class Reduced extends EffectsNode:
	func _hit(unit: Node, fraction: float, pulses := 1, toxic := false) -> void:
		super(unit, fraction * 0.5, pulses, toxic)

	func apply(unit: Node, biome: String, center: Vector2) -> void:
		if biome == "vacio":
			center = unit.position.lerp(center, 0.5)
		super(unit, biome, center)
		var effect = unit.statuses.get("terrain")
		if effect:
			effect.speed = lerpf(1.0, effect.speed, 0.5)
			effect.cadence = lerpf(1.0, effect.cadence, 0.5)


func _ready() -> void:
	fx.free()
	fx = Reduced.new()
	print("EXPLORATORIO: intensidad reducida")
	super()
