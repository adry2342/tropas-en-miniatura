extends "res://Scripts/Battle/battle.gd"
## Exhibición de las ocho armas activas, una por fila y bando.

const TROOP := preload("res://Scenes/Troops/troop.tscn")

var _zones := false
var _all_weapons := false
var _switching := false

func _ready() -> void:
	_zones = get_tree().get_meta("demo_zones",false)
	_all_weapons = get_tree().get_meta("demo_all_weapons",true)
	var strip := HBoxContainer.new()
	strip.position = Vector2(30,578)
	strip.add_theme_constant_override("separation",12)
	add_child(strip)
	for mode in [false,true]:
		var button := Button.new()
		button.text = "  2   Todas las armas  " if mode else "  1   Bazucas y escopetas  "
		button.custom_minimum_size.y = 42
		button.modulate = Color("ffe28a") if not _zones and mode == _all_weapons else Color.WHITE
		button.pressed.connect(_switch_demo.bind(mode))
		strip.add_child(button)
	var replay := Button.new()
	replay.text = "  3   Impactos por zona  "
	replay.modulate = Color("ffe28a") if _zones else Color.WHITE
	replay.pressed.connect(_switch_demo.bind(false,true))
	strip.add_child(replay)
	_intel_t = 5.0 # En exhibición no hay fase de planificación.
	add_child(Biome.create("pradera", 7, 1))
	if _zones:
		set_process(false)
		_show_zones()
		return
	var ids := ["rifle_francotirador","bazuca","pistola","ametralladora","fusil_asalto","subfusil","escopeta","cuchillo"]
	if not _all_weapons:
		ids = ["bazuca","escopeta","bazuca","escopeta","bazuca","escopeta","bazuca","escopeta"]
	var enemy_ids := ids.duplicate()
	enemy_ids.shuffle()
	for i in ids.size():
		if enemy_ids[i] == ids[i]:
			for j in ids.size():
				if enemy_ids[j] != ids[i] and ids[j] != ids[i]:
					var swap = enemy_ids[i]
					enemy_ids[i] = enemy_ids[j]
					enemy_ids[j] = swap
					break
	var catalog := {}
	for weapon in GameContent.weapons():
		catalog[weapon.id] = weapon
	for i in ids.size():
		var c: TroopCard = UnitFactory.make_recruit()
		c.weapons = [catalog[ids[i]]]
		c.equipped_weapon = 0
		c.unit_name = catalog[ids[i]].display_name
		c.is_female = i % 2 == 0
		c.look_id = [6729,40386,7896,10595,25060,11565,10643,6975][i]
		var pos := Vector2(70 + 48*(i%2), 64 + i*62)
		_spawn(c,pos,0)
		var rival := c.duplicate() as TroopCard
		rival.look_id = [10643,25156,11709,6975,4873,39526,6729,40386][i]
		rival.weapons = [catalog[enemy_ids[i]]]
		rival.unit_name = catalog[enemy_ids[i]].display_name
		if _all_weapons:
			rival.specialty = GameContent.specialties()[i] if i < GameContent.specialties().size() else null
		rival.is_enemy = true
		rival.is_female = not c.is_female
		_spawn(rival,Vector2(1152-pos.x,pos.y),1)
	if _all_weapons:
		var inspector := preload("res://Scripts/UI/troop_detail_panel.gd").new()
		add_child(inspector)
		var start := Button.new()
		start.text = "  Iniciar combate  "
		start.modulate = Color("acff99")
		strip.add_child(start)
		var tip := Label.new()
		tip.text = "Pulsa en un aliado para elegir objetivo"
		strip.add_child(tip)
		_intel_t = 99999
		await start.pressed
		start.queue_free()
		tip.queue_free()
	else:
		await get_tree().create_timer(3.0).timeout
	GameStateManager.begin_round_tracking()
	is_battle_started = true
	EventBus.battle_fight_started.emit()
	# Solo en esta exhibición, mostrar la recarga tras el primer disparo.
	for unit in get_tree().get_nodes_in_group("troops"):
		if unit.stats.magazine > 0:
			unit.ammo = 1
			unit.weapon_ammo[unit.active_weapon] = 1
			unit._update_reload_bar()

func _show_zones() -> void:
	var troops := []
	var zones := TroopRig.HIT_POINTS.keys()
	for i in zones.size():
		for side in 2:
			var c: TroopCard = UnitFactory.make_recruit()
			c.weapons = [GameContent.weapons()[0]]
			c.equipped_weapon = 0
			c.is_enemy = side == 1
			c.look_id = [6729,40386,7896,10595,25060,11565,10643,25156,11709,6975,4873,39526][i*2+side]
			c.is_female = i % 2 == 1
			var unit = _spawn(c,Vector2(100+side*290+int(i/3)*555,122+(i%3)*178),side)
			unit.ai_enabled = false
			troops.append(unit)
	EventBus.battle_fight_started.emit()
	for unit in troops:
		unit.rig.configure(132.0,unit.team == 1,false,unit.card.look_id,"",unit.card.is_female)
		unit.get_node("HealthBar").hide()
	for i in zones.size():
		await get_tree().create_timer(1.4 if i==0 else 1.94).timeout
		var shooter = troops[2*i]
		var victim = troops[2*i+1]
		shooter.rig.aim_at(victim.global_position)
		shooter.rig.fire()
		var b = preload("res://Scenes/Battle/bullet.tscn").instantiate()
		b.kind = WeaponData.Projectile.BALA
		b.shooter = shooter
		b.shooter_team = 0
		b.target = victim
		b.target_pos = victim.global_position
		b.speed = 690.0
		b.info = {"attacker":shooter,"weapon_id":"pistola","bullet":true,"lethal":true,"damage":9.0,"zone":zones[i]}
		b.position = shooter.rig.muzzle_global()
		add_child(b)


func _spawn(c: TroopCard, p: Vector2, team: int):
	var t = TROOP.instantiate()
	t.set_meta("no_snap", true)
	t.set_meta("demo_unit",true)
	t.team = team
	t.card = c
	add_child(t)
	t.set_process_input(false)
	t.global_position = p
	_connect_troop(t)
	return t

# Una derrota de exhibición no registra una partida ni altera el perfil.
func _trigger_game_over(_won: bool, _reason: String = "") -> void:
	if is_battle_over:
		return
	is_battle_over = true
	_next_demo()

func _show_reward_screen() -> void:
	victory_pending = false
	_next_demo()

func _next_demo() -> void:
	if not _all_weapons:
		await get_tree().create_timer(2.0).timeout
		_switch_demo(true)

func _input(event: InputEvent) -> void:
	if not _all_weapons or _zones or is_battle_started or GameStateManager.ui_blocking:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for unit in get_tree().get_nodes_in_group("troops"):
			if unit.team == 0 and unit.get_global_transform_with_canvas().origin.distance_to(event.position) <= 35.0:
				get_viewport().set_input_as_handled()
				EventBus.troop_inspect_requested.emit(unit)
				return


func _unhandled_key_input(event: InputEvent) -> void:
	if GameStateManager.ui_blocking:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_3:
			_switch_demo(false,true)
		elif event.keycode in [KEY_1,KEY_2]:
			_switch_demo(event.keycode == KEY_2)

func _switch_demo(all_weapons: bool, zones := false) -> void:
	if _switching or not is_inside_tree():
		return
	_switching = true
	get_tree().set_meta("demo_zones",zones)
	get_tree().set_meta("demo_all_weapons",all_weapons)
	get_tree().reload_current_scene.call_deferred()
