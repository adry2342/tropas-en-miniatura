extends Node
## Juega una partida de verdad con las pantallas reales: elegir recluta, ruleta, planificación, combate,
## recompensas y vuelta a empezar, hasta vencer al Jefe Final. Seis especialistas en rango IV.
##   -- --rondas=12 --semilla=1 [--rango=4] [--moto=1] [--capturas [--qhd]] [--entreno=0] [--escala=120]: con poco entrenamiento también prueba la derrota.
## No guarda perfil ni partida. Las tropas del jugador llevan ayuda: aquí se prueba el flujo, no el equilibrio.
const ROLES := ["soldado", "medico", "comunicaciones", "mecanico", "infiltrado", "saboteador", "vigia"]
var opt := {"moto": 0, "rondas": 12, "semilla": 1, "rango": 4, "entreno": 14, "escala": 100}
var shots := false
var out := "res://_dev/shots/partida/"
var ok := true
var maps := {}
var cells := {}          # tropa → casilla en la que empezó la ronda
var clock := 0.0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	SettingsManager.persist = false
	SettingsManager.set_ui_scale(100)
	SettingsManager.set_show_fps(false)
	ProfileManager.battle_tutorial_done = true
	for arg in OS.get_cmdline_user_args():
		for k in opt:
			if arg.begins_with("--%s=" % k):
				opt[k] = int(arg.get_slice("=", 1))
	shots = "--capturas" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if shots:
		if "--qhd" in OS.get_cmdline_user_args():
			out = "res://_dev/shots/partida_qhd/"
			get_window().borderless = true
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
		get_window().size = Vector2i(2560, 1440) if get_window().borderless else Vector2i(1600, 900)
	SettingsManager.set_ui_scale(int(opt.escala))
	if "--ventana43" in OS.get_cmdline_user_args():
		get_window().size = Vector2i(1200, 900)
	elif "--ventana21" in OS.get_cmdline_user_args():
		get_window().size = Vector2i(1680, 720)
	for id in SpecialtyProgression.DEFAULT_TREES:
		ProfileManager.specialty_ranks[id] = int(opt.rango)
	seed(int(opt.semilla))
	var tree := get_tree()
	tree.current_scene = null # el observador sobrevive al cambio de escena
	tree.change_scene_to_file("res://Scenes/UI/troop_selection_screen.tscn")
	await _scene("troop_selection_screen")
	tree.current_scene.select(int(opt.semilla) % 3)
	tree.current_scene._start_button.pressed.emit()
	for i in 5:
		GameStateManager.add_troop_to_army(UnitFactory.make_recruit())
	for i in GameStateManager.get_army_cards().size():
		var c: TroopCard = GameStateManager.get_army_cards()[i]
		c.level = 5
		c.specialty = GameContent.find_specialty(ROLES[(i + int(opt.semilla)) % ROLES.size()])
		c.training_ranks = int(opt.entreno)
	for r in range(1, int(opt.rondas) + 1):
		if not await _round(r, r == int(opt.rondas)):
			break
	if int(opt.entreno) >= 14 and maps.size() < 8:
		opt.rondas = GameStateManager.current_stage
		_check("se ven al menos %d mapas" % mini(8, ceili(opt.rondas / 2.0)), maps.size() >= mini(8, ceili(opt.rondas / 2.0)))
	print("FULL_RUN mapas=%s medallas=%d %s" % [",".join(maps.keys()), GameStateManager.run_medals, "OK" if ok else "FALLO"])
	tree.quit(0 if ok else 1)


func _round(r: int, last: bool) -> bool:
	if not await _scene("map"):
		return false
	var map := get_tree().current_scene
	_check("ronda %d" % r, GameStateManager.current_stage == r)
	if last: # la partida acaba con el Jefe Final aunque la ruleta no lo haya sacado
		GameStateManager.current_node_type = GameStateManager.BOSS_TYPE
		GameStateManager.rolled_round = r
	map.skip_spin()
	last = last or GameStateManager.current_node_type == GameStateManager.BOSS_TYPE # la ruleta puede adelantarlo
	map._fight_button.disabled = false
	map._fight_button.pressed.emit()
	if not await _scene("battle"):
		return false
	var battle := get_tree().current_scene as BattleController
	await _wait(8)
	maps[BattleController.current_map()] = true
	var grid: DeploymentGrid = battle.get_grid()
	var roster: Node = battle.get_children().filter(func(n): return n.has_method("_drop_resource"))[0]
	var i := 0
	for card in GameStateManager.get_bench_cards().duplicate(): # con el mismo código que arrastrar desde la barra
		while i < 20 and _used(grid, i * 7 % 20):
			i += 1
		roster._drop_resource(card, grid.grid_cells[i * 7 % 20])
		await _wait(2)
	var mine := _team(0)
	_check("ronda %d: 6 desplegadas" % r, mine.size() == 6 and GameStateManager.get_bench_cards().is_empty())
	for t in mine:
		var cell := grid.cell_index_of(t.global_position)
		_check("ronda %d: %s conserva su casilla" % [r, t.card.unit_name], cell >= 0 and (r == 1 or cells.get(t.card) == cell))
		cells[t.card] = cell
	_framed("ronda %d: planificación" % r, battle)
	_check("ronda %d: hay enemigos" % r, battle.get_enemies().size() > 0)
	if shots: # el cursor del escritorio puede caer sobre una tropa
		(battle.get_node("TroopHoverCard") as CanvasLayer).hide()
	await _wait(12)
	await _shot("%02d_%s_plan" % [r, BattleController.current_map()])
	var prep = battle.get_node("PrepUI")
	if opt.moto and prep._pilot() == null and not prep._pilots().is_empty():
		prep.bike_button.pressed.emit()
	battle.find_child("StartButton", true, false).pressed.emit()
	var deadline := get_tree().create_timer(5.0)
	while not battle.is_battle_started and deadline.time_left > 0:
		await get_tree().process_frame
	if not battle.is_battle_started:
		push_error("No comenzó el combate en 5 s")
		get_tree().quit(1)
		return false
	var began := clock
	var sampled := false
	while not battle.is_battle_over and clock - began < 90.0:
		await get_tree().physics_frame
		clock += 1.0 / Engine.physics_ticks_per_second
		if not sampled and clock - began > 1.6:
			sampled = true
			if r == 1: # cambiar la escala o la ventana en pleno combate no mueve a nadie de su sitio
				for k in [120, 80, int(opt.escala)]:
					SettingsManager.set_ui_scale(k)
					await get_tree().process_frame
					_framed("escala %d en combate" % k, battle)
			await _shot("%02d_%s_combate" % [r, BattleController.current_map()])
	_check("ronda %d: el combate termina" % r, battle.is_battle_over)
	if not battle.victory_pending and int(opt.entreno) < 14:
		await _wait(30)
		_check("la derrota abre su pantalla", battle.get_children().any(func(n): return n.has_method("skip_store")))
		await _shot("derrota")
		print("DERROTA en la ronda ", r)
		return false
	_check("ronda %d: victoria" % r, battle.victory_pending)
	print("RONDA %d %s %s %.1f s, quedan %d" % [r, BattleController.current_map(), GameStateManager.current_node_type, clock - began, _team(0).size()])
	var screen: Node = null
	for n in 900:
		await get_tree().physics_frame
		screen = battle.find_child("RewardScreen", false, false)
		if screen:
			break
	_check("ronda %d: sale la recompensa" % r, screen != null)
	if screen == null:
		return false
	await _wait(10)
	if last:
		await _shot("final_recompensa")
	screen.next_battle_button.pressed.emit()
	if last:
		await _wait(20)
		_check("sale la pantalla de fin de campaña", battle.get_children().any(func(n): return n.has_method("skip_store")))
		await _shot("final_campana")
		return false
	return true


func _team(team: int) -> Array:
	return get_tree().get_nodes_in_group("troops").filter(func(t): return is_instance_valid(t) and not t.is_queued_for_deletion() \
			and not t.is_dead and t.team == team and not t.has_meta("summon") and not t.has_meta("is_drag_preview"))


func _used(grid: DeploymentGrid, cell: int) -> bool:
	return _team(0).any(func(t): return t.global_position.distance_to(grid.grid_cells[cell]) < 12.0)


func _scene(id: String) -> bool:
	for i in 600:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path.ends_with("/%s.tscn" % id) and s.is_node_ready():
			await _wait(4)
			return true
	_check("se abre " + id, false)
	return false


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(id: String) -> void:
	if not shots:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + id + ".png")


## El campo entero cabe en la pantalla y el decorado usa el mismo encuadre que las tropas.
func _framed(what: String, battle: BattleController) -> void:
	var view := battle.get_canvas_transform()
	var screen := battle.get_viewport_rect().grow(0.6)
	var grid := battle.get_grid() as DeploymentGrid
	var inside := true
	for i in 20:
		for enemy in [false, true]:
			for p in grid.tile_quad(i, enemy):
				inside = inside and screen.has_point(view * p)
	_check(what + ": tablero dentro de la pantalla", inside)
	_check(what + ": suelo y tropas juntos", (battle.get_node("Biome") as Biome)._root.transform.is_equal_approx(view))


func _check(what: String, good: bool) -> void:
	if not good:
		ok = false
		print("  ✘ ", what)
