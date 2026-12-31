extends Node2D
## Las losas se sortean una vez con la semilla guardada. Ni el despliegue ni el radar
## influyen en la tirada. En combate se mide la posición de los pies, no la del arma.
const Grid = preload("res://Scripts/Battle/deployment_grid.gd")
const Art = preload("res://_dev/previews/hazard_art.gd")
const Effects = preload("res://_dev/previews/hazard_effects.gd")
const IMMUNITY := 4.0
const TIPS := {
	"pradera": "Zarzas · Pierdes un 3 % de vida y un 40 % de movilidad durante 2 s.",
	"nieve": "Hielo · Resbalas sin control durante 0,25 s.",
	"desierto": "Arenas movedizas · Pierdes un 60 % de movilidad durante 2 s.",
	"volcan": "Lava · El fuego consume un 3 % de tu vida máxima en 3 s.",
	"bajamar": "Agua · El arma se moja y dispara un 35 % más despacio durante 3 s.",
	"laboratorio": "Residuos tóxicos · Pierdes un 8 % de vida en 4 s y recibes la mitad de curación.",
	"vacio": "Anomalía gravitatoria · Te atrae hacia el centro durante 1 s.",
	"neon": "Descarga · Pierdes un 1 % de vida y quedas aturdido durante 0,25 s.",
}
var biome: String
var patches: Array[Node2D] = []
var areas: Array[Rect2] = []
var _tiles: Array[PackedVector2Array] = []
var center_y := -1.0
var _tips: Array[Control] = []
var _ally_index := -1
var _warn := false
var _effects := Effects.new()
var _ready_at := {}
var _clock := 0.0

## Del 0 al 19, aliados. Del 20 al 39, enemigos. Del 40 al 44, pasillo.
## Como máximo uno por zona, sin privilegiar a ningún bando.
static func roll(map_seed: int, stage: int) -> Array[int]:
	var result: Array[int] = []
	if stage <= 1:
		return result
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["terreno", map_seed, stage])
	if rng.randf() >= 0.5:
		return result
	var zones := [0, 20, 40]
	for i in rng.randi_range(1, 3):
		var base: int = zones.pop_at(rng.randi_range(0, zones.size() - 1))
		result.append(base + rng.randi_range(0, 4 if base == 40 else 19))
	return result


func setup(grid: DeploymentGrid, map_id: String, cells: Array[int]) -> void:
	name = "TerrainHazards"
	biome = map_id
	z_index = -2
	process_physics_priority = -5
	add_child(_effects)
	set_physics_process(false)
	for cell in cells:
		var middle := cell >= 40
		var idx := (cell - 40) * grid.columns if middle else cell % 20
		var quad := grid.tile_quad(idx, cell >= 20, 3)
		var at := (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
		if middle:
			at.x = Grid.FIELD.x * 0.5
			center_y = at.y
		var dim := Vector2(absf(quad[0].x - quad[1].x), quad[2].y - quad[0].y)
		var patch := Art.new()
		add_child(patch)
		patch.position = at
		patch.setup(biome, dim, cell)
		patches.append(patch)
		areas.append(Rect2(at - dim * 0.5, dim))
		if middle:
			var r := areas.back() as Rect2
			_tiles.append(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
		else:
			_tiles.append(grid.tile_quad(idx, cell >= 20))
		var tip := Control.new()
		add_child(tip)
		tip.position = at - dim * 0.5
		# La barra del ejército ocupa el borde inferior de la última fila.
		# Encajar la previsualización en la parte visible sin cambiar la zona de contacto.
		if at.y > 500:
			dim.y = 49
			patch.scale.y = dim.y / Art.SIZE.y
			patch.position.y = tip.position.y + dim.y * 0.5
		tip.z_index = 5
		tip.size = dim
		tip.mouse_filter = Control.MOUSE_FILTER_PASS
		tip.mouse_default_cursor_shape = Control.CURSOR_HELP
		tip.tooltip_text = TIPS[biome] + "\nAfecta a ambos bandos. Inmunidad de 4 s tras pisarlo."
		tip.gui_input.connect(_inspect.bind(tip))
		# Solo una losa puede pertenecer al tablero del jugador. Nunca se
		# conecta el dibujo a la zona enemiga, ni siquiera con radar.
		if cell < 20:
			_ally_index = _tips.size()
			tip.draw.connect(_warning.bind(tip))
		_tips.append(tip)
	set_process(_ally_index >= 0)


func _process(_delta: float) -> void:
	var occupied := false
	for unit in get_tree().get_nodes_in_group("troops"):
		if unit.team != 0 or unit.is_queued_for_deletion() or unit.has_meta("is_drag_preview") or unit.has_meta("summon"):
			continue
		if unit.is_dead or unit._moving_unit or not unit.visible:
			continue
		var feet: Vector2 = unit.global_position + Vector2.DOWN * Grid.FOOT_OFFSET
		if Geometry2D.is_point_in_polygon(feet, _tiles[_ally_index]):
			occupied = true
			break
	if _warn != occupied:
		_warn = occupied
		_tips[_ally_index].queue_redraw()


func _warning(tip: Control) -> void:
	if not _warn:
		return
	var p := Vector2(tip.size.x - 13, tip.size.y - 14)
	var sign := PackedVector2Array([p + Vector2(0,-12), p + Vector2(12,9), p + Vector2(-12,9), p + Vector2(0,-12)])
	tip.draw_polyline(sign, Color("352036"), 5, true)
	tip.draw_colored_polygon(sign.slice(0, 3), Color("ffbd39"))
	tip.draw_line(p + Vector2(-8, 4), p + Vector2(0, -9), Color("fff0a5"), 2, true)
	tip.draw_polyline(sign, Color("352036"), 2.5, true)
	tip.draw_line(p - Vector2(0,5), p + Vector2(0,1), Color("352036"), 3, true)
	tip.draw_circle(p + Vector2(0,5), 1.6, Color("352036"), true, -1, true)


func _inspect(event: InputEvent, tip: Control) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not GameStateManager.ui_blocking and not get_tree().paused and tip.is_visible_in_tree():
			tip.accept_event()
			_show_description(tip.tooltip_text)


func hide_tips() -> void:
	set_process(false)
	_warn = false
	for i in _tips.size():
		_tips[i].hide()
		patches[i].position = areas[i].get_center()
		patches[i].scale = areas[i].size / Art.SIZE


func begin() -> void:
	hide_tips()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if get_parent().is_battle_over:
		_effects.clear()
		set_physics_process(false)
		return
	_clock += delta
	_effects.tick(delta)
	for unit in TroopRegistry.troops(get_tree()):
		if not is_instance_valid(unit) or unit.is_queued_for_deletion() or unit.has_meta("summon") or unit.has_meta("is_drag_preview"):
			continue
		if unit.is_dead or not unit.is_battle_started or unit.celebrating or unit._air_height > 0.0 or unit.feign_left > 0.0:
			continue
		if not unit.effects or unit.effects.sp._entry_left > 0.0 or _clock < _ready_at.get(unit.get_instance_id(), 0.0):
			continue
		var feet: Vector2 = unit.global_position + Vector2.DOWN * Grid.FOOT_OFFSET
		for i in areas.size():
			if Geometry2D.is_point_in_polygon(feet, _tiles[i]):
				_ready_at[unit.get_instance_id()] = _clock + IMMUNITY
				patches[i].trigger()
				_effects.apply(unit, biome, patches[i].position - Vector2.DOWN * Grid.FOOT_OFFSET)
				break

# La tarjeta es hija de la escena de prueba. Se destruye junto con ella incluso
# si se cambia de mapa sin cerrar la explicación.
func _show_description(description: String) -> void:
	var layer := CanvasLayer.new()
	layer.name = "TerrainDescription"
	layer.layer = 60
	add_child(layer)
	var dismiss := Button.new()
	dismiss.flat = true
	layer.add_child(dismiss)
	dismiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dismiss.pressed.connect(layer.queue_free)
	var center := CenterContainer.new()
	dismiss.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := UiKit.panel(Color("151628"), UiKit.GOLD, 10, 2, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	var label := UiKit.wrap_label(description, 15, UiKit.TEXT, 320.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)


func leave_center_clear() -> void:
	var prep := get_parent().get_node_or_null("PrepUI")
	if not is_instance_valid(prep) or center_y < 0.0:
		return
	var zoom := Grid.view_transform(get_viewport_rect().size).get_scale().x
	var center := (center_y - Grid.FIELD.y * 0.5) * zoom
	var gap := clampi(roundi((center_y - 236.0) / 72.0), 0, 4)
	var controls := [prep.get_node("Control/ResourcesChip"), prep.shop_button, prep.start_button, prep.bike_button]
	for idx in controls.size():
		var button: Control = controls[idx]
		var k := button.scale.y
		var margin := 48.0 * zoom
		var y := button.offset_top
		if idx < gap:
			y = minf(y, center - margin - (button.size.y + 60 * (gap - idx - 1)) * k)
		else:
			y = maxf(y, center + margin + 60 * (idx - gap) * k)
		button.position.y += y - button.offset_top
