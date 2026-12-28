extends Node
## Comprobaciones de planificación y combate sin escribir en el perfil.
var failed := 0

func check(ok:bool,what:String) -> void:
	if not ok:
		failed += 1
		push_error("MINIMOTO: "+what)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for manager in [GameStateManager,ProfileManager,SettingsManager]:
		manager.persist = false
	ProfileManager.battle_tutorial_done = true
	run.call_deferred()

func run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	for test in ["base","sin mecánico","a pie","moto","dos","victoria"]:
		print("MINIMOTO caso ",test)
		GameStateManager.reset_run()
		ProfileManager.specialty_ranks["mecanico"] = 0 if test=="base" else (4 if test=="dos" else 1)
		GameStateManager.current_stage = 4
		GameStateManager.current_node_type = "Batalla Normal"
		for i in 2:
			var c := UnitFactory.make_recruit()
			c.weapons.assign([GameContent.find_weapon("pistola")])
			c.unit_name = ["Vega","Luna"][i]
			var mechanic: bool = test=="dos" or (i==0 and test!="sin mecánico")
			c.specialty = GameContent.find_specialty("mecanico" if mechanic else "soldado")
			GameStateManager.deployed_troops_data.append({"card":c,"cell":[9,4][i],"position":Vector2.ZERO})
		tree.change_scene_to_file("res://Scenes/Battle/battle.tscn")
		await tree.scene_changed
		await tree.create_timer(0.45).timeout
		var battle = tree.current_scene
		var prep = battle.get_node("PrepUI")
		var units := []
		for unit in tree.get_nodes_in_group("troops"):
			if unit.team==0:
				units.append(unit)
			else:
				unit.ai_enabled = false
		prep.start_button.pressed.emit()
		if test=="base" or test=="sin mecánico":
			check(battle.is_battle_started and not tree.paused,test)
			continue
		check(tree.paused and not battle.is_battle_started,"selector")
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = true
		tree.root.push_input(escape)
		check(not tree.paused and not is_instance_valid(prep.transport), "Escape")
		escape.pressed = false
		tree.root.push_input(escape)
		await tree.process_frame
		prep.start_button.pressed.emit()
		prep.transport.find_child("Back",true,false).pressed.emit()
		check(not tree.paused and not battle.is_battle_started,"volver")
		await tree.process_frame
		prep.start_button.pressed.emit()
		var option = prep.transport.find_child("Foot" if test=="a pie" else "Bike",true,false)
		option.pressed.emit()
		if test!="a pie":
			await tree.create_timer(2.2).timeout
		await tree.create_timer(0.12).timeout
		check(battle.is_battle_started and not tree.paused,"inicio")
		if test=="a pie":
			check(units.any(func(u):return is_instance_valid(u.effects.sp.turret)),"torreta")
			check(units.any(func(u):return u.shield>0),"escudo")
			continue
		var pilots = units.filter(func(u):return u.chose_bike)
		check(pilots.size()==1,"un piloto")
		var pilot = pilots[0]
		var bike = pilot.minimoto
		var start:float = pilot.global_position.x
		if test == "victoria":
			battle._begin_victory()
			check(pilot.celebrating and pilot.minimoto == null and pilot.rig.visible and not bike.visible, "victoria montado")
			continue
		var hp:float = bike.capacity
		check(is_equal_approx(bike.absorb(hp*1.2),hp*0.6) and is_equal_approx(bike.chassis,hp*0.52),"reparación")
		bike.absorb(hp*0.2)
		check(is_equal_approx(bike.chassis,hp*0.42),"solo una reparación")
		check(not is_instance_valid(pilot.effects.sp.turret),"sin torreta en marcha")
		if test=="dos":
			check(units.any(func(u):return not u.chose_bike and is_instance_valid(u.effects.sp.turret)),"segundo a pie")
			bike.absorb(hp)
		await tree.create_timer(2.4).timeout
		if test=="moto":
			check(pilot.global_position.x>start, "avance")
			check(pilot.shield==0, "sin escudo del taller")
		check(is_instance_valid(pilot.effects.sp.turret),"torreta al bajar")
		check(pilot.minimoto==null and pilot.rig.visible,"desmontar")
	print("MINIMOTO FIN errores=",failed)
	await tree.create_timer(0.5).timeout
	tree.quit(1 if failed else 0)
