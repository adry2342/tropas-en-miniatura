extends Node2D
## Seis combatientes por bando. Una única exposición al empezar, sin reactivación.
const Soldier = preload("res://Scenes/Troops/troop.tscn")
const EffectsNode = preload("res://_dev/previews/hazard_effects.gd")
var trial := preload("res://_dev/previews/terrain_trial.gd").new()
var fx := EffectsNode.new()
var grid := DeploymentGrid.new()
var size_per_side := 6
var alive := [6, 6]
var timeouts := 0


func _ready() -> void:
	for manager in [GameStateManager, ProfileManager, SettingsManager]:
		manager.persist = false
	trial.install(self)
	add_child(grid)
	add_child(fx)
	run.call_deferred()


func _physics_process(delta: float) -> void:
	fx.tick(delta)


func run() -> void:
	var opts := OS.get_cmdline_user_args()
	var id := "control" if opts.is_empty() else opts[0]
	if "--duelo" in opts:
		size_per_side = 1
	var wins := 0
	var ties := 0
	for n in range(1, 13 if size_per_side == 1 else 41):
		for side in 2:
			var outcome := await fight(id, n, side)
			wins += int(outcome == side)
			ties += int(outcome == -1)
		print("SQUAD ", [id, n * 2, wins, ties])
	print("TIMEOUTS ", timeouts)
	get_tree().quit(1 if timeouts else 0)


func fight(id: String, n: int, side: int) -> int:
	seed(n)
	alive = [size_per_side, size_per_side]
	var arena := Node2D.new()
	add_child(arena)
	var exposed: Node
	for team in 2:
		for i in size_per_side:
			var u = Soldier.instantiate()
			u.set_meta("no_snap", true)
			u.team = team
			u.card = TroopCard.new()
			u.card.is_enemy = team == 1
			u.card.weapons.assign([GameContent.find_weapon("pistola")])
			var cell: int = [10, 2, 6, 14, 18, 8][i]
			u.position = grid.enemy_cells[cell] if team else grid.grid_cells[cell]
			arena.add_child(u)
			u.died.connect(func(t): alive[t.team] -= 1)
			if i == 0 and team == side:
				exposed = u
	await get_tree().physics_frame
	EventBus.battle_fight_started.emit()
	seed(n)
	if id != "control":
		fx.apply(exposed, id, exposed.position + Vector2(18, 0) * (1 if side == 0 else -1))
	for _frame in 5400:
		await get_tree().physics_frame
		if alive[0] == 0 or alive[1] == 0:
			break
	fx.clear()
	arena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	if alive[0] * alive[1] > 0:
		timeouts += 1
		return -1
	return -1 if alive[0] == alive[1] else int(alive[0] == 0)
