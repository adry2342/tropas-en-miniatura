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
	pm.dev_unlock_all = true
	var medals := pm.medals
	var rng := RandomNumberGenerator.new()
	rng.seed = 420
	for i in 5:
		pm.vault.append(UnitFactory.make_recruit(rng, false, true))
	check(not gsm.endless_start(), "cinco veteranos no desbloquean")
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
	gsm.endless_resolve(true)
	check(gsm.current_stage == 2 and gsm.endless_lives == 3, "victoria")
	gsm.endless_resolve(true)
	check(gsm.current_stage == 2, "sin doble cobro")
	gsm.endless_prepare()
	gsm.run_phase = gsm.PHASE_COMBAT
	var data: Dictionary = JSON.parse_string(JSON.stringify(Save.serialize(gsm)))
	check(Save._valid(data), "JSON válido")
	var path := "user://qa_endless_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	check(RunSave.write_dict(data, path), "escritura en disco")
	check(Save.read(path).get("lives") == 3, "lectura en disco")
	check(RunSave.write_dict({"endless_version": -1}, path), "rotación")
	data = Save.read(path)
	check(Save._valid(data), "recupera la copia de seguridad")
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
	check(gsm.endless_lives == 0 and not gsm.endless_buy(), "fin")
	gsm.endless_leave()
	check(not gsm.endless_active and gsm.endless_army.is_empty() and pm.medals == medals, "limpieza sin medallas")
	print("ENDLESS_STATE checks=%d failures=%d" % [checks, failures])
	get_tree().quit(1 if failures else 0)