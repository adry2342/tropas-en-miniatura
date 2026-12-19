class_name TroopRegistry
extends RefCounted
## Lista compartida de tropas vivas, calculada una vez por paso de física.
## Va en su propio script SIN preloads a propósito: si viviera en battle.gd (que precarga troop.tscn),
## troop.gd → battle.gd → troop.tscn formaría un ciclo de carga y la escena de la tropa quedaría vacía.

static var _frame: int = -1
static var _tree: SceneTree
static var _living: Array = []


## Tropas vivas del árbol (no liberadas ni muertas). Se recalcula como mucho una vez por paso de física.
static func troops(tree: SceneTree) -> Array:
	if tree == null or not is_instance_valid(tree):
		return []
	var frame: int = Engine.get_physics_frames()
	if _tree != tree or _frame != frame:
		_tree = tree
		_frame = frame
		_living.clear()
		for unit in tree.get_nodes_in_group("troops"):
			if is_instance_valid(unit) and not unit.is_queued_for_deletion() and not unit.get("is_dead"):
				_living.append(unit)
		return _living
	# Mismo paso: filtra las que se hayan liberado entre medias
	return _living.filter(func(u): return is_instance_valid(u) and u.is_in_group("troops") and not u.get("is_dead"))


## Fuerza a recalcular la lista en la siguiente consulta (al añadirse o morir una tropa).
static func invalidate() -> void:
	_frame = -1
