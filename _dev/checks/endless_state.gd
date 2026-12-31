extends Node
## Se ejecuta en una sesión de prueba aislada. Usa un archivo temporal propio para la prueba de recuperación.
const Save := preload("res://Scripts/Systems/endless_save.gd")
var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("ENDLESS_STATE: " + label)


func _ready() -> void:
	var gsm := GameStateManager
	var pm := ProfileManager
	for manager in [gsm, pm, SettingsManager]:
		manager.persist = false
	pm.test_mode = true
	pm.vault.clear()
	pm.dev_unlock_all = false
	pm.endless_best_round = 0
	var medals := pm.medals
	var rng := RandomNumberGenerator.new()
	rng.seed = 420
	for i in 4:
		pm.vault.append(UnitFactory.make_recruit(rng, false, true))
	check(not gsm.endless_start(), "cuatro veteranos no desbloquean")
	pm.dev_unlock_all = true
	check(gsm.endless_start() and gsm.endless_army.size() == 6, "botón de pruebas")
	check(gsm.endless_abandon() and pm.vault.size() == 4, "abandono sin alterar la bóveda")
	pm.dev_unlock_all = false
	pm.vault.append(UnitFactory.make_recruit(rng, false, true))
	check(gsm.endless_start() and gsm.endless_veterans.size() == 5, "cinco veteranos desbloquean")
	check(gsm.endless_army.size() == 6 and not gsm.endless_army[5] in gsm.endless_veterans, "provisional")
	var provisional := Save.serialize(gsm)
	pm.vault.pop_back()
	check(not pm.is_new_mode_unlocked() and gsm._restore_endless(provisional), "reanuda con cuatro")
	check(gsm.endless_bought == 0 and gsm.endless_price() == 12, "el provisional no cuenta como compra")
	gsm.endless_abandon()
	pm.vault.append(UnitFactory.make_recruit(rng, false, true))
	pm.vault.append(UnitFactory.make_recruit(rng, false, true))
	check(gsm.endless_start(), "seis desbloquean")
	check(Save.path() != RunSave.save_path(), "rutas separadas")
	check(gsm.endless_lives == 3 and gsm.endless_army.size() == 6, "inicio")
	check(not gsm.endless_buy(), "sin saldo")
	var card := gsm.endless_army[0]
	check(card != pm.vault[0], "copia independiente")
	gsm.coins = 100000
	gsm.command_points = 100
	for item in GameContent.items():
		if not card.is_ammo(item) and card.can_add_item(item):
			gsm.equipment_offers.append(item)
			check(ShopSystem.buy_equipment(card.items.size()), "compra")
			check(gsm.equip_item_from_bench(card, item), "equipar")
			if card.items.size() == 3:
				break
	check(card.items.size() == 3 and pm.vault[0].items.is_empty(), "tres objetos aislados")
	check(LevelUpSystem.begin_level_up(card, rng), "entrenar")
	LevelUpSystem.choose(card, 0)
	check(card.level == 2 and pm.vault[0].level == 1, "nivel aislado")
	for i in 20:
		var price := gsm.endless_price()
		var before := gsm.coins
		check(gsm.endless_buy() and gsm.coins == before - price and gsm.endless_price() > price, "precio %d" % i)
	var recruit := gsm.endless_army.pop_back() as TroopCard
	gsm.endless_army.push_front(recruit)
	for i in TroopCard.MAX_LEVEL - 1:
		check(LevelUpSystem.begin_level_up(recruit, rng), "entrenar refuerzo")
		LevelUpSystem.choose(recruit, 0)
	check(not recruit.can_level_up() and recruit.level == TroopCard.MAX_LEVEL, "tope")
	gsm.endless_prepare()
	check(gsm.deployed_troops_data.size() == 6 and gsm.get_bench_cards().is_empty(), "solo seis")
	gsm.deployed_troops_data[0].cell = 0
	gsm.run_phase = gsm.PHASE_COMBAT
	var balance := gsm.coins
	var gain := gsm.register_enemy_kill(card, gsm.NORMAL_TYPE)
	gsm.endless_resolve(true)
	check(gsm.coins == balance + gain + 7 and pm.endless_best_round == 1, "victoria y récord")
	check(gsm.current_stage == 2 and gsm.endless_lives == 3, "victoria")
	gsm.endless_resolve(true)
	check(gsm.current_stage == 2, "sin doble cobro")
	gsm.endless_prepare()
	gsm.run_phase = gsm.PHASE_COMBAT
	balance = gsm.coins
	var start := Save.serialize(gsm)
	gsm.register_enemy_kill(card, gsm.NORMAL_TYPE)
	gsm.order_ready["qa"] = 4
	var with_order := Save.serialize(gsm)
	gsm.register_enemy_kill(card, gsm.NORMAL_TYPE)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Save.serialize(gsm)))
	check(Save._valid(data), "JSON válido")
	for field in ["interrupted", "result", "lives", "coins", "order_ready", "current_stage", "veteran_count"]:
		var missing := data.duplicate()
		missing.erase(field)
		check(not Save._valid(missing) and not gsm._restore_endless(missing), "sin " + field)
	for field in ["equipment_offers", "recent_unlocks"]:
		var broken := data.duplicate(true)
		broken[field] = [false]
		check(not Save._valid(broken), "contenido inválido en " + field)
	for field in ["skills", "items", "weapons", "pending_offers"]:
		var broken := data.duplicate(true)
		broken.deployed_troops[0].card[field] = [42]
		check(not Save._valid(broken), "contenido inválido de carta en " + field)
	for bad in ["false", 0, null]:
		var broken := data.duplicate()
		broken.interrupted = bad
		check(not Save._valid(broken), "interrupción inválida")
	var legacy := data.duplicate()
	legacy.endless_version = 1
	legacy.base_power = 120.0
	legacy.erase("veteran_count")
	check(Save._valid(legacy), "versión anterior")
	for snapshot in [start, with_order, data]:
		check(gsm._restore_endless(snapshot) and gsm.endless_lives == 2 and gsm.coins == balance, "saldo tras interrupción")
	check(gsm.order_ready.get("qa") == 4, "descanso guardado")
	var path := "user://qa_endless_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	check(RunSave.write_dict(data, path), "escritura en disco")
	check(Save.read(path).get("lives") == 3, "lectura en disco")
	check(RunSave.write_dict({"endless_version": -1}, path), "rotación")
	data = Save.read(path)
	check(Save._valid(data), "recupera la copia de seguridad")
	check(Save.write(gsm, path), "guardar resolución")
	gsm.endless_prepare()
	gsm.run_phase = gsm.PHASE_COMBAT
	check(Save.write(gsm, path), "guardar combate")
	gsm.endless_resolve(true)
	check(Save.write(gsm, path), "guardar victoria")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	check(gsm._restore_endless(Save.read(path)), "principal dañado tras victoria")
	check(gsm.endless_lives == 2 and gsm.current_stage == 3 and gsm.coins == balance + 7, "respaldo conserva victoria")
	check(pm.endless_best_round == 2, "segunda ronda superada")
	RunSave.delete_files(path)
	check(Save.read(path).is_empty(), "limpia partida y copia")
	check(gsm._restore_endless(data), "cargar")
	check(gsm.endless_lives == 2 and gsm.run_phase == gsm.PHASE_MAP, "interrupción")
	check(gsm.endless_army.size() == 26 and gsm.endless_bought == 20, "ejército sin límite fijo")
	check(not gsm.endless_army[0] in gsm.endless_veterans and gsm.endless_army[1] in gsm.endless_veterans, "orden")
	check(gsm.endless_cells[0] == 0 and gsm.endless_army[1].items.size() == 3, "posiciones y equipo")
	for i in 2:
		gsm.endless_prepare()
		gsm.run_phase = gsm.PHASE_COMBAT
		gsm.endless_resolve(false)
	check(gsm.endless_lives == 0 and not gsm.endless_buy() and pm.endless_best_round == 2, "fin y récord")
	gsm.endless_leave()
	check(not gsm.endless_active and gsm.endless_army.is_empty() and pm.medals == medals, "limpieza sin medallas")
	if "--disco-infinito" in OS.get_cmdline_user_args():
		_check_disk()
	print("ENDLESS_STATE checks=%d failures=%d" % [checks, failures])
	get_tree().quit(1 if failures else 0)

## Solo en un directorio de datos vacío creado para esta ejecución.
func _check_disk() -> void:
	var dir := OS.get_environment("ENDLESS_QA_DIR").replace("\\", "/")
	if dir.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(dir + "/"):
		check(false, "ENDLESS_QA_DIR debe contener el directorio user:// aislado")
		return
	var gsm := GameStateManager
	var pm := ProfileManager
	for name in [Save.path(), pm.save_path(), RunSave.save_path()]:
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(name + suffix) or DirAccess.dir_exists_absolute(name + suffix):
				check(false, "directorio de prueba ocupado")
				return
	pm.persist = true
	gsm.persist = true
	pm.endless_best_round = 0
	pm.vault.resize(5)
	pm.save_profile()
	check(gsm.endless_start() and gsm.endless_leave(), "salir de formación")
	pm.vault.pop_back()
	pm.save_profile()
	pm.load_profile()
	check(not pm.is_new_mode_unlocked() and gsm.endless_has_save() and gsm.endless_resume(), "reanudar tras quitar veterano")
	check(gsm.endless_prepare(), "planificación")
	gsm.notification(NOTIFICATION_APPLICATION_PAUSED)
	gsm.reset_run()
	check(gsm.endless_resume() and gsm.endless_lives == 3, "cierre en planificación")
	var tmp := ProjectSettings.globalize_path(Save.path()) + ".tmp"
	if DirAccess.make_dir_absolute(tmp) == OK:
		check(not gsm.endless_leave() and gsm.endless_active, "guardar y salir cancelado")
		gsm.coins = 12
		check(not gsm.endless_buy() and gsm.coins == 12 and gsm.endless_army.size() == 6 and gsm.endless_bought == 0, "fallo de fichaje sin cobro")
		gsm.coins = 0
		check(not gsm.endless_prepare() and gsm.run_phase == gsm.PHASE_MAP, "planificación cancelada")
		check(DirAccess.remove_absolute(tmp) == OK, "desbloquear temporal")
	else:
		check(false, "bloquear temporal")
	for suffix: String in [".bak", ""]:
		check(gsm.endless_prepare(), "preparar intento fallido")
		var blocked := ProjectSettings.globalize_path(Save.path()) + suffix
		if DirAccess.remove_absolute(blocked) != OK or DirAccess.make_dir_absolute(blocked) != OK:
			check(false, "bloqueo de destino " + suffix)
			return
		gsm.run_phase = gsm.PHASE_COMBAT
		check(not gsm.save_run(), "destino bloqueado " + suffix)
		check(DirAccess.remove_absolute(blocked) == OK, "desbloquear destino " + suffix)
		gsm.reset_run()
		check(gsm.endless_resume() and gsm.endless_lives == 3, "fallo sin penalización " + suffix)
	for mode in ["cierre", "orden", "retirada"]:
		check(gsm.endless_prepare(), "preparar " + mode)
		gsm.run_phase = gsm.PHASE_COMBAT
		check(gsm.save_run(), "entrada " + mode)
		gsm.register_enemy_kill(gsm.endless_army[0], gsm.NORMAL_TYPE)
		if mode == "orden":
			gsm.order_ready["qa"] = 4
			check(gsm.save_run(), "guardar orden")
		gsm.register_enemy_kill(gsm.endless_army[0], gsm.NORMAL_TYPE)
		if mode == "retirada":
			check(gsm.endless_leave(), "retirada voluntaria")
		else:
			gsm.reset_run()
		check(gsm.endless_resume() and gsm.coins == 0, "saldo " + mode)
		if mode == "cierre":
			check(gsm.endless_lives == 2 and gsm.endless_resume() and gsm.endless_lives == 2, "una vida por cierre")
		elif mode == "orden":
			check(gsm.endless_lives == 1 and gsm.order_ready.get("qa") == 4, "orden y una vida")
	check(gsm.endless_lives == 0 and not gsm.endless_has_save(), "fin tras tercera interrupción")
	pm.dev_unlock_all = true
	pm.vault.clear()
	check(gsm.endless_start() and gsm.endless_prepare(), "probar sin veteranos")
	gsm.run_phase = gsm.PHASE_COMBAT
	check(gsm.save_run() and gsm.endless_resolve(true), "cobrar victoria")
	check(gsm.endless_abandon() and not gsm.endless_has_save(), "abandonar y eliminar respaldo")
	pm.load_profile()
	check(pm.endless_best_round == 1 and pm.vault.is_empty(), "récord persiste sin provisionales")
	check(not FileAccess.file_exists(RunSave.save_path()), "campaña intacta")
	check(gsm.endless_start() and gsm.current_stage == 1 and gsm.endless_lives == 3, "reiniciar expedición")
	gsm.endless_abandon()
	RunSave.delete_files(pm.save_path())
	pm.persist = false
	gsm.persist = false
