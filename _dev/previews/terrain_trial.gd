extends RefCounted
## Las escenas del juego precargan la misma PackedScene de tropa. Solo durante el
## ensayo cambiamos su script en memoria, conservando el árbol y restaurándolo al salir.
const Unit = preload("res://Scenes/Troops/troop.tscn")
const Preview = preload("res://_dev/previews/terrain_unit.gd")
const Terrain = preload("res://_dev/previews/terrain_hazards.gd")
var original: Node


func install(host: Node) -> void:
	original = Unit.instantiate()
	var copy := Unit.instantiate()
	copy.set_script(Preview)
	var result := Unit.pack(copy)
	copy.free()
	assert(result == OK)
	host.tree_exiting.connect(restore, CONNECT_ONE_SHOT)


func restore() -> void:
	Unit.pack(original)
	original.free()


func attach(battle: BattleController, cells: Array[int]) -> void:
	if cells.is_empty():
		return
	var field := Terrain.new()
	battle.add_child(field)
	field.setup(battle.get_grid(), BattleController.current_map(), cells)
	EventBus.battle_fight_started.connect(field.begin, CONNECT_ONE_SHOT)
	var prep := battle.get_node("PrepUI")
	field.leave_center_clear()
	battle.get_viewport().size_changed.connect(field.leave_center_clear)
	if prep.has_signal("deployment_started"):
		prep.connect("deployment_started", field.hide_tips, CONNECT_ONE_SHOT)
