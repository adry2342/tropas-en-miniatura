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
		await tree.process_frame
		check(prep.bike_button.visible == (test != "base" and test != "sin mecánico"), "botón de moto: " + test)
		if test == "base" or test == "sin mecánico" or test == "a pie":
			check(prep._pilot() == null, "a pie de serie")
			prep.start_button.pressed.emit()
			var deadline := get_tree().create_timer(5.0)
			while not battle.is_battle_started and deadline.time_left > 0:
				await get_tree().process_frame
			if not battle.is_battle_started:
				push_error("No comenzó el combate en 5 s")
				get_tree().quit(1)
				return
			check(battle.is_battle_started and not tree.paused, test)
			if test != "a pie":
				continue
		else:
			for k in (3 if test == "dos" else 2): # a pie → uno → (otro) → a pie
				prep.bike_button.pressed.emit()
			check(prep._pilot() == null, "la vuelta completa deja a todos a pie")
			prep.bike_button.pressed.emit()
			prep.start_button.pressed.emit()
			prep.start_button.pressed.emit() # doble toque
			check(tree.paused and not battle.is_battle_started, "entrada en moto")
			var deadline := get_tree().create_timer(5.0)
			while not battle.is_battle_started and deadline.time_left > 0:
				await get_tree().process_frame
			if not battle.is_battle_started:
				push_error("No comenzó el combate en 5 s")
				get_tree().quit(1)
				return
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
			check(pilot.celebrating and pilot.minimoto == null and pilot.rig.visible and not bike.rider.visible, "victoria montado")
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
