extends RefCounted
## El infinito siempre se reanuda en selección. Usa el mismo formato de cartas,
## objetos, órdenes y ofertas que la campaña, pero nunca comparte sus archivos.

const Save := preload("res://Scripts/Systems/run_save.gd")
const VERSION := 2
const SQUAD := 6


static func path() -> String:
	return "user://endless_dev.json" if OS.has_feature("editor") else "user://endless.json"


static func write(gsm: Node, target: String = path()) -> bool:
	var data := serialize(gsm)
	if not _valid(data):
		return false
	# La copia debe reflejar también la resolución, nunca el combate anterior.
	# Publicar el principal es el último paso. Si falla solo la copia al pulsar
	# Combatir, el principal conserva la planificación y no se cobra una vida.
	var bytes := JSON.stringify(data).to_utf8_buffer()
	var primary := ProjectSettings.globalize_path(target)
	var backup := primary + ".bak"
	var tmp := primary + ".tmp"
	var previous := PackedByteArray()
	if FileAccess.file_exists(backup):
		previous = FileAccess.get_file_as_bytes(backup)
		if previous.is_empty() and FileAccess.get_open_error() != OK:
			return false
	if not _replace(tmp, backup, bytes):
		return false
	if _replace(tmp, primary, bytes):
		return true
	# Si falla el principal, la copia tampoco debe confirmar la transición.
	if previous.is_empty():
		DirAccess.remove_absolute(backup)
	elif not _replace(tmp, backup, previous):
		push_error("Infinito: no se pudo restaurar la copia anterior")
	return false


static func _replace(tmp: String, dest: String, bytes: PackedByteArray) -> bool:
	if DirAccess.dir_exists_absolute(dest):
		return false
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.flush()
	var error := f.get_error()
	f.close()
	if error != OK or FileAccess.get_file_as_bytes(tmp) != bytes:
		return false
	return DirAccess.rename_absolute(tmp, dest) == OK


static func serialize(gsm: Node) -> Dictionary:
	var data := Save.serialize_run(gsm, {"phase": "map"})
	data.endless_version = VERSION
	data.interrupted = gsm.run_phase == gsm.PHASE_COMBAT
	data.lives = gsm.endless_lives
	data.veteran_count = gsm.endless_veterans.size()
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
		var file := FileAccess.open(target + suffix, FileAccess.READ)
		if not file:
			continue
		var parser := JSON.new()
		if parser.parse(file.get_as_text()) == OK and parser.data is Dictionary and _valid(parser.data):
			return parser.data
	return {}


static func _integer(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value == floorf(value))


static func _valid_card(card: Variant) -> bool:
	if not card is Dictionary:
		return false
	for key in ["unit_name", "target_priority", "specialty", "ammo"]:
		if not card.get(key) is String:
			return false
	for key in ["is_female", "is_boss", "is_enemy"]:
		if not card.get(key) is bool:
			return false
	for key in ["level", "look_id", "equipped_weapon", "training_ranks"]:
		if not _integer(card.get(key)):
			return false
	for key in ["base_damage", "base_health"]:
		if not typeof(card.get(key)) in [TYPE_INT, TYPE_FLOAT] or not is_finite(card[key]):
			return false
	for key in ["weapons", "items", "skills", "pending_offers"]:
		if not card.get(key) is Array:
			return false
	for key in ["weapons", "items", "skills"]:
		for id in card[key]:
			if not id is String:
				return false
	for offer in card.pending_offers:
		if not offer is Dictionary or not offer.get("id") is String or not offer.get("type") in ["training", "skill", "specialty", "weapon", "item"]:
			return false
	for key in ["weapon_levels", "skill_health"]:
		if not card.get(key) is Dictionary:
			return false
		for number in card[key].values():
			if not typeof(number) in [TYPE_INT, TYPE_FLOAT] or not is_finite(number):
				return false
	return card.level >= 1 and card.level <= TroopCard.MAX_LEVEL and Save.card_from_dict(card) != null


static func _valid(data: Dictionary) -> bool:
	if not data.get("interrupted") is bool or not data.get("result") is String:
		return false
	if data.get("phase") != "map" or data.get("board") != Save.BOARD:
		return false
	for key in ["version", "endless_version", "map_seed", "current_stage", "wins_count",
			"coins", "command_points", "lives", "reroll_count", "rolled_round", "run_medals",
			"subbosses_defeated", "enemy_wave_stage"]:
		if not _integer(data.get(key)) or data[key] < 0:
			return false
	if data.lives < 1 or data.lives > 3 or data.current_stage != data.wins_count + 1:
		return false
	if not int(data.endless_version) in [1, VERSION] or not data.get("order_ready") is Dictionary:
		return false
	for ready in data.order_ready.values():
		if not _integer(ready) or ready < 0:
			return false
	if not data.get("enemy_wave_node_type") is String or not data.get("current_node_type") is String:
		return false
	if not typeof(data.get("boss_chance")) in [TYPE_INT, TYPE_FLOAT] or not data.get("last_roll_was_boss") is bool:
		return false
	for key in ["deployed_troops", "player_bench", "equipment_offers", "shop_offers", "enemy_wave", "recent_unlocks"]:
		if not data.get(key) is Array:
			return false
	if not data.enemy_wave.is_empty():
		return false
	for id in data.recent_unlocks:
		if not id is String:
			return false
	for offer in data.equipment_offers:
		if offer == null:
			continue
		if not offer is Dictionary or not offer.get("kind") in ["item", "weapon"] or not offer.get("id") is String:
			return false
		if not _integer(offer.get("price")) or offer.price < 0:
			return false
	for offer in data.shop_offers:
		if offer != null and (not offer is Dictionary or not _valid_card(offer.get("card")) or not _integer(offer.get("price")) or offer.price < 0):
			return false
	for item in data.player_bench:
		if not item is Dictionary or not item.get("kind") in ["item", "weapon"] or not item.get("id") is String:
			return false
	if data.deployed_troops.size() < SQUAD:
		return false
	# Las expediciones v1 siempre partían con seis copias. Su antigua fuerza
	# calculada no participa en el presupuesto de la nueva curva.
	var expected: Variant = SQUAD if data.endless_version == 1 else data.get("veteran_count")
	if not _integer(expected) or expected < 0 or expected > SQUAD:
		return false
	var veterans := 0
	var cells: Array[int] = []
	for entry in data.deployed_troops:
		if not entry is Dictionary or not _valid_card(entry.get("card")):
			return false
		if entry.has("position") or not entry.get("veteran") is bool or not _integer(entry.get("cell")):
			return false
		if entry.veteran:
			veterans += 1
		var cell := int(entry.cell)
		if cells.size() < SQUAD:
			if cell < 0 or cell >= 20 or cell in cells:
				return false
			cells.append(cell)
		elif cell != -1:
			return false
	return veterans == expected and Save.validate_dict(data)


static func restore(gsm: Node, data: Dictionary) -> bool:
	if not _valid(data) or not Save.apply_to_state(gsm, data):
		return false
	gsm.endless_active = true
	gsm.endless_lives = int(data.lives)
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
