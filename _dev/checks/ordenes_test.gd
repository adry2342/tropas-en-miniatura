extends Node
## Comprueba el catálogo activo y ejecuta cada orden en su propia batalla sin guardar.
const Orders = preload("res://Scripts/UI/golden_orders.gd")
const OrderFx := preload("res://Scripts/Battle/order_fx.gd")
const IDS := ["ruleta_rusa", "ultimo_en_pie", "tiempo_bala", "cambio_sitio"]
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for manager in [GameStateManager, ProfileManager, SettingsManager]:
		manager.persist = false
	run.call_deferred()

func run() -> void:
	var tree := get_tree()
	tree.current_scene = null
	for id in ["a_quemarropa", "ataque_oportunidad", "bateria_emergencia", "constitucion",
			"correccion_tiro", "fuego_cruzado", "manos_rapidas", "piernas_ligeras", "punto_debil",
			"rabia_contenida", "reactor_inestable", "recarga_marcha", "respirar_hondo", "tirador_paciente"] + IDS:
		check(GameContent.find_skill(id) in GameContent.skills(), id)
	for id in ["armadura_reactiva", "bolsa_herramientas", "botas_militares", "cargador_ligero",
			"casco_acero", "dron_vigilancia", "escudo_cinetico", "filo_dentado", "granada_humo",
			"placas_desechables", "polvora_comprimida", "reloj_averiado"]:
		check(GameContent.find_item(id) in GameContent.items(), id)
	for id in IDS:
		print("ORDEN ", id)
		tree.change_scene_to_file("res://_dev/previews/ordenes.tscn")
		await tree.scene_changed
		await tree.scene_changed
		await tree.create_timer(0.5).timeout
		var battle = tree.current_scene
		for unit in tree.get_nodes_in_group("troops"):
			unit.ai_enabled = false
		battle.get_node("PrepUI").start_button.pressed.emit()
		var deadline := get_tree().create_timer(5.0)
		while not battle.is_battle_started and deadline.time_left > 0:
			await get_tree().process_frame
		if not battle.is_battle_started:
			push_error("No comenzó el combate en 5 s")
			get_tree().quit(1)
			return
		await tree.process_frame
		var ui: Orders
		for child in battle.get_children():
			if child is Orders:
				ui = child
		if not ui or not ui.buttons.has(id):
			check(false, "Falta botón " + id)
			continue
		check(ui.buttons.keys() == Orders.IDS, "Las cuatro, en su orden")
		var actor = ui.buttons[id][1]
		if id == "tiempo_bala":
			for other in tree.get_nodes_in_group("troops"):
				if other.team == 0 and other != actor:
					other.card.skills.append(GameContent.find_skill(id))
					actor.is_dead = true
					ui._update_buttons()
					check(ui.buttons[id][0].visible and ui.buttons[id][1] == other, "hereda la orden")
					actor.is_dead = false
					actor = other
					break
		if id == "cambio_sitio": # con todos sanos no hay a quién relevar
			check(ui.targets(id).is_empty(), "relevo sin heridos")
			var ahead: Node = actor
			for unit in tree.get_nodes_in_group("troops"):
				if unit.team == 0 and unit.global_position.x > ahead.global_position.x:
					ahead = unit
			if ahead == actor:
				actor.health *= 0.3
			else:
				ahead.health *= 0.3
		var who: Array = ui.targets(id)
		if who.is_empty():
			check(false, "Sin objetivo " + id)
			continue
		var from: Vector2 = actor.global_position
		var dest: Vector2 = who[0].global_position
		ui._update_buttons()
		check(not ui.buttons[id][0].disabled, "Botón listo " + id)
		ui.buttons[id][0].pressed.emit() # un toque: nada más que pulsar
		check(tree.paused == (id == "ruleta_rusa"), "Solo el duelo para el combate: " + id)
		check(GameStateManager.order_ready.get(id) == 7, "Consumo " + id)
		ui.use("tiempo_bala" if id != "tiempo_bala" else "ultimo_en_pie")
		check(GameStateManager.order_ready.size() == 1, "Una por ronda " + id)
		match id:
			"ultimo_en_pie": check(who.size() <= 3 and who.all(func(u): return u.effects.tactics.flag_left > 0), id)
			"tiempo_bala": check(who.size() <= 2 and who.all(func(u): return u.effects.tactics.slow_left > 0), id)
			"cambio_sitio":
				await tree.create_timer(0.4).timeout
				check(actor.global_position.distance_to(dest) < 1 and who[0].global_position.distance_to(from) < 1, id)
			"ruleta_rusa":
				await tree.create_timer(1.95).timeout # ya parado y aún sin disparar
				var drum: Node2D = ui.duel_view.find_children("*", "Node2D", true, false).filter(func(n): return n is OrderFx)[0]
				var toward := cos(drum.bullet)
				check(not drum.fired and absf(absf(toward) - 1.0) < 0.001, "La bala se para justo delante de un retrato")
				await tree.create_timer(1.1).timeout
				check(not tree.paused and actor.is_dead != who[0].is_dead, id)
				check(actor.is_dead == (toward < 0), "Cae el que señalaba la bala")
		await tree.create_timer(0.7).timeout
	print("ORDENES FIN errores=", failures)
	tree.quit(1 if failures else 0)
