extends RefCounted
## El infinito siempre se reanuda en selección. Usa el mismo formato de cartas,
## objetos, órdenes y ofertas que la campaña, pero nunca comparte sus archivos.

const Save := preload("res://Scripts/Systems/run_save.gd")
const VERSION := 1
const SQUAD := 6


static func path() -> String:
	return "user://endless_dev.json" if OS.has_feature("editor") else "user://endless.json"


static func write(gsm: Node) -> bool:
	return Save.write_dict(serialize(gsm), path())


static func serialize(gsm: Node) -> Dictionary:
	var data := Save.serialize_run(gsm, {"phase": "map"})
	data.endless_version = VERSION
	data.interrupted = gsm.run_phase == gsm.PHASE_COMBAT
	data.lives = gsm.endless_lives
	data.base_power = gsm.endless_base_power
	data.result = gsm.endless_result
	# Aprovecha el lector de tropas de RunSave. Aquí el orden representa el
	# ejército completo y las seis primeras posiciones son las de salida.
	data.deployed_troops.clear()
	for i in gsm.endless_army.size():
		var card: TroopCard = gsm.endless_army[i]
		data.deployed_troops.append({
			"card": Save.card_to_dict(card),
			"veteran": card in gsm.endless_veterans,
			"cell": gsm.endless_cells[i] if i < SQUAD else -1,
		})
	return data


static func read(target: String = path()) -> Dictionary:
	for suffix in ["", ".bak"]:
		var data: Variant = Save._read_json_file(target + suffix)
		if data is Dictionary and _valid(data):
			return data
	return {}


static func _valid(data: Dictionary) -> bool:
	if data.get("endless_version") != VERSION or not int(data.get("lives", 0)) in [1, 2, 3]:
		return false
	if not data.get("base_power") is float and not data.get("base_power") is int:
		return false
	if data.base_power <= 0 or not Save.validate_dict(data) or data.deployed_troops.size() < SQUAD:
		return false
	var veterans := 0
	var cells: Array[int] = []
	for entry in data.deployed_troops:
		if not entry is Dictionary or Save.card_from_dict(entry.get("card")) == null:
			return false
		if not entry.get("veteran") is bool:
			return false
		if entry.veteran:
			veterans += 1
		if cells.size() < SQUAD:
			var cell := int(entry.get("cell", -1))
			if cell < 0 or cell >= 20 or cell in cells:
				return false
			cells.append(cell)
	return veterans == SQUAD


static func restore(gsm: Node, data: Dictionary) -> bool:
	if data.is_empty() or not Save.apply_to_state(gsm, data):
		return false
	gsm.endless_active = true
	gsm.endless_lives = int(data.lives)
	gsm.endless_base_power = float(data.base_power)
	gsm.endless_result = str(data.get("result", ""))
	for i in gsm.deployed_troops_data.size():
		var entry: Dictionary = gsm.deployed_troops_data[i]
		gsm.endless_army.append(entry.card)
		if data.deployed_troops[i].veteran:
			gsm.endless_veterans.append(entry.card)
		if i < SQUAD:
			gsm.endless_cells[i] = entry.cell
	gsm.endless_bought = gsm.endless_army.size() - SQUAD
	gsm.deployed_troops_data.clear()
	return true
