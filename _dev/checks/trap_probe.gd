extends Node
## Sonda temporal (2026-11-11): juega N combates reales a cámara rápida con Trampas + Cable trampa en
## una de las cuatro tropas del jugador y cuenta cuántos cepos y cables llegan a activarse. No forma parte del juego.

const BATTLES := 40
const SPEED := 8.0
const STAGES := [1, 2, 4, 6, 9, 13]

var done := 0
var placed := 0
var bitten := 0
var wires := 0
var tripped := 0
var _seen := {}
var _t := 0.0
var _state := ""


func _ready() -> void:
	ProfileManager.persist = false
	GameStateManager.persist = false
	if not has_meta("runner"):
		var o := Node.new()
		o.set_script(get_script())
		o.set_meta("runner", true)
		o.name = "TrapProbe"
		get_tree().root.add_child.call_deferred(o)
		return
	Engine.time_scale = SPEED
	_start.call_deferred()


func _start() -> void:
	var gsm := GameStateManager
	gsm.reset_run()
	gsm.current_stage = STAGES[done % STAGES.size()]
	gsm.current_node_type = "Batalla Normal"
	var cells: Array = range(25)
	cells.shuffle()
	for i in 4:
		var c: TroopCard = UnitFactory.make_recruit()
		c.level = 1 + gsm.current_stage / 2
		if i == 0: # caso realista: una sola tropa con trampas, cable y señuelo
			c.skills.append(GameContent.find_skill("trampas"))
			c.skills.append(GameContent.find_skill("cable_trampa"))
			c.skills.append(GameContent.find_skill("senuelo"))
		gsm.deployed_troops_data.append({"card": c, "cell": cells[i], "position": Vector2(160, 240)})
	_seen.clear()
	_state = "load"
	_t = 0.0
	get_tree().change_scene_to_file("res://Scenes/Battle/battle.tscn")


func _physics_process(delta: float) -> void:
	if _state == "":
		return
	_t += delta
	var scene := get_tree().current_scene
	if scene == null or not ("is_battle_over" in scene):
		return
	if _state == "load":
		if _t > 1.5:
			_state = "fight"
			_t = 0.0
			EventBus.battle_fight_started.emit()
		return
	for m in get_tree().get_nodes_in_group("mines"):
		if m.trap_mode and m.team == 0 and not _seen.has(m.get_instance_id()):
			_seen[m.get_instance_id()] = true
			placed += 1
			m.tree_exiting.connect(func() -> void:
				if m.exploded:
					bitten += 1)
	for ch in scene.get_children():
		if ch is SkillFX.Tripwire and ch.team == 0 and not _seen.has(ch.get_instance_id()):
			_seen[ch.get_instance_id()] = true
			wires += 1
			ch.tree_exiting.connect(func() -> void:
				if ch._snapped >= 0.0:
					tripped += 1)
	if _state == "fight" and (scene.is_battle_over or _t > 60.0):
		_state = "end"
		_t = 0.0
	elif _state == "end" and _t > 1.0:
		done += 1
		print("TRAP_PROBE %d/%d  cepos %d/%d  cables %d/%d" % [done, BATTLES, bitten, placed, tripped, wires])
		if done >= BATTLES:
			_state = ""
			print("TRAP_PROBE_FIN cepos activados %d de %d (%.0f %%) · cables %d de %d (%.0f %%)" % [
				bitten, placed, 100.0 * bitten / maxf(1.0, placed), tripped, wires, 100.0 * tripped / maxf(1.0, wires)])
			Engine.time_scale = 1.0
			get_tree().quit()
		else:
			_start()
