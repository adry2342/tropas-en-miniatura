extends "res://_dev/checks/full_run.gd"
## Reutiliza el recorrido de campaña real (ruleta, recompensas, combate y derrota).
const Terrain = preload("res://_dev/previews/terrain_hazards.gd")
var trial := preload("res://_dev/previews/terrain_trial.gd").new()
var enabled := false
var patches := 0


func _ready() -> void:
	trial.install(self)
	enabled = "--terreno" in OS.get_cmdline_user_args()
	super()


func _scene(id: String) -> bool:
	var ready_now: bool = await super(id)
	if ready_now and id == "battle" and enabled:
		var plan := Terrain.roll(GameStateManager.map_seed, GameStateManager.current_stage)
		patches += plan.size()
		trial.attach(get_tree().current_scene, plan)
	return ready_now


func _round(r: int, last: bool) -> bool:
	if not await _scene("map"):
		return false
	var gsm := GameStateManager
	if r == 1:
		# La selección de recluta usa entropía propia. Sustituir solo a los reclutas,
		# manteniendo el nivel, entrenamiento y especialidades de full_run.
		var recruits := RandomNumberGenerator.new()
		recruits.seed = int(opt.semilla)
		gsm.map_seed = int(opt.semilla)
		for i in gsm.player_bench.size():
			var old = gsm.player_bench[i]
			if old is TroopCard:
				var card := UnitFactory.make_recruit(recruits)
				card.specialty = old.specialty
				card.training_ranks = old.training_ranks
				card.level = old.level
				gsm.player_bench[i] = card
	gsm.rolled_round = 0
	seed(hash([int(opt.semilla), r]))
	gsm.roll_round_type()
	if last:
		gsm.current_node_type = gsm.BOSS_TYPE
	_seed_wave(r, gsm.current_node_type)
	EventBus.battle_fight_started.connect(_reset_rng.bind(r), CONNECT_ONE_SHOT)
	var more: bool = await super(r, last)
	if not more:
		print("CAMPAIGN ", [opt.semilla, enabled, r, not _team(0).is_empty(), patches, ok])
	return more


func _reset_rng(r: int) -> void:
	seed(hash([int(opt.semilla), "combate", r]))


func _seed_wave(r: int, kind: String) -> void:
	# La rama aleatoria de _setup_enemy_wave usa randomize(). Inyectar por su
	# ruta de reanudación las mismas cartas, presupuesto y posiciones en cada par.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(opt.semilla), "ola", r])
	var elite := kind == GameStateManager.ELITE_TYPE
	var sector := kind == GameStateManager.SUBBOSS_TYPE
	var boss := sector or kind == GameStateManager.BOSS_TYPE
	var diff := BattleController.difficulty_for(r, elite)
	var count: int = diff.boss_count if boss else rng.randi_range(diff.min_enemies, diff.max_enemies)
	var slots := range(20)
	var cards: Array[TroopCard] = []
	for i in count:
		var leader := boss and i == 0
		var card := UnitFactory.make_enemy(r, elite, leader, rng)
		if leader and sector:
			BattleController.apply_subboss(card, diff, r)
		else:
			BattleController.apply_difficulty(card, diff, leader)
		cards.append(card)
	var jitter := BattleController.POWER_JITTER
	var budget := BattleController.power_budget(r, kind) * rng.randf_range(1.0 - jitter, 1.0 + jitter)
	BattleController.normalize_wave(cards, budget, r if sector else 0)
	GameStateManager.enemy_wave_data.clear()
	for card in cards:
		var cell: int = slots.pop_at(rng.randi_range(0, slots.size() - 1))
		GameStateManager.enemy_wave_data.append({"card": card, "cell": cell, "is_leader": card.is_boss})
	GameStateManager.enemy_wave_stage = r
	GameStateManager.enemy_wave_node_type = kind
