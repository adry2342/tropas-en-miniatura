extends Node
## Comprueba el catálogo activo y ejecuta cada orden en su propia batalla sin guardar.
const Orders = preload("res://Scripts/UI/golden_orders.gd")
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
		await tree.process_frame
		var ui: Orders
		for child in battle.get_children():
			if child is Orders:
				ui = child
		if not ui or not ui.buttons.has(id):
			check(false, "Falta botón " + id)
			continue
		check(ui.buttons.size() == 4, "Cuatro órdenes")
		ui.buttons[id][0].pressed.emit()
		if not tree.paused:
			check(false, "No se abrió " + id)
			continue
		for target in tree.get_nodes_in_group("troops"):
			if ui._valid(target):
				ui._select(target)
				break
		if not ui.selected:
			check(false, "Sin objetivo " + id)
			ui._close()
			continue
		var actor = ui.owner_unit
		var other = ui.selected
		var dest: Vector2 = other.global_position
		await ui._confirm()
		check(not tree.paused and GameStateManager.order_ready.get(id) == 7, "Consumo " + id)
		match id:
			"ultimo_en_pie": check(actor.effects.tactics.flag_left > 0, id)
			"cambio_sitio": check(actor.global_position.is_equal_approx(dest), id)
			"tiempo_bala": check(other.effects.tactics.slow_left > 0, id)
			"ruleta_rusa": check(actor.is_dead != other.is_dead, id)
		await tree.create_timer(0.7).timeout
	print("ORDENES FIN errores=", failures)
	tree.quit(1 if failures else 0)
