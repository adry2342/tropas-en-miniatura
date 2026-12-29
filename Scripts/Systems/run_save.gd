class_name RunSave
extends RefCounted
## Serialización completa y guardado seguro de la operación (run) en curso.
## Usa el mismo patrón .tmp/.bak que ProfileManager y separa editor (run_dev.json) de release (run.json).

const SAVE_PATH_RELEASE := "user://run.json"
const SAVE_PATH_EDITOR := "user://run_dev.json"
const SAVE_VERSION := 1
## Distribución del tablero en que se guardaron las casillas: 1 = 7 × 5, 2 = 5 × 4 (v0.8).
const BOARD := 2
const ProfileScript := preload("res://Scripts/Autoloads/profile_manager.gd")

const VALID_PHASES: Array[String] = ["map", "planning", "combat"]
const VALID_NODE_TYPES: Array[String] = [
	"Batalla Normal",
	"Batalla Élite",
	"Jefe de Sector",
	"Jefe Final",
]


## Ruta del archivo de operación para esta ejecución (editor o juego exportado).
static func save_path() -> String:
	return SAVE_PATH_EDITOR if OS.has_feature("editor") else SAVE_PATH_RELEASE


# ---------------------------------------------------------------- cartas y ofertas

## Serializa una TroopCard completa para la run (incluye is_boss, is_enemy y pending_offers).
static func card_to_dict(card: TroopCard) -> Dictionary:
	var d: Dictionary = ProfileScript.card_to_dict(card)
	d["is_boss"] = card.is_boss
	d["is_enemy"] = card.is_enemy
	var offers: Array = []
	for o in card.pending_offers:
		if o is Dictionary:
			var serialized := offer_to_dict(o)
			if not serialized.is_empty():
				offers.append(serialized)
	d["pending_offers"] = offers
	return d


## Reconstruye una TroopCard completa de la run. Devuelve null si los datos no son válidos.
static func card_from_dict(data: Variant) -> TroopCard:
	var card: TroopCard = ProfileScript.card_from_dict(data)
	if card == null:
		return null
	var d: Dictionary = data as Dictionary
	card.is_boss = bool(d.get("is_boss", false))
	card.is_enemy = bool(d.get("is_enemy", false))
	card.pending_offers.clear()
	var raw_offers: Variant = d.get("pending_offers", [])
	if raw_offers is Array and not (raw_offers as Array).is_empty():
		for item in raw_offers:
			var offer := offer_from_dict(item)
			if not offer.is_empty():
				card.pending_offers.append(offer)
		# Si había ofertas pagadas pero su contenido ya no existe, evita perder los PM gastados.
		if card.pending_offers.is_empty():
			card.pending_offers.append({"type": "training", "resource": null})
	return card


## Serializa una oferta pendiente de subida de nivel ({type, resource}).
static func offer_to_dict(offer: Dictionary) -> Dictionary:
	var offer_type := str(offer.get("type", ""))
	if offer_type == "":
		return {}
	if offer_type == "training":
		return {"type": "training", "id": ""}
	var res: Variant = offer.get("resource")
	if res is Resource and "id" in res:
		return {"type": offer_type, "id": str(res.id)}
	return {}


## Reconstruye una oferta pendiente de subida de nivel. Devuelve {} si ya no es válida.
static func offer_from_dict(data: Variant) -> Dictionary:
	if not data is Dictionary:
		return {}
	var d: Dictionary = data
	var offer_type := str(d.get("type", ""))
	var res_id := str(d.get("id", ""))
	match offer_type:
		"training":
			return {"type": "training", "resource": null}
		"specialty":
			var sp := GameContent.find_specialty(res_id)
			return {"type": "specialty", "resource": sp} if sp else {}
		"skill":
			var sk := GameContent.find_skill(res_id)
			return {"type": "skill", "resource": sk} if sk else {}
		"item":
			var it := GameContent.find_item(res_id)
			return {"type": "item", "resource": it} if it else {}
		"weapon":
			var wp := GameContent.find_weapon(res_id)
			return {"type": "weapon", "resource": wp} if wp else {}
	return {}


# ---------------------------------------------------------------- serialización de la run

## Empaqueta el estado completo de GameStateManager en un diccionario listo para JSON.
## `overrides` permite ajustar campos concretos (p. ej. guardar el salto a la ronda siguiente tras vencer).
static func serialize_run(gsm: Node, overrides: Dictionary = {}) -> Dictionary:
	var phase := str(overrides.get("phase", gsm.run_phase))
	var stage := int(overrides.get("current_stage", gsm.current_stage))
	var wins := int(overrides.get("wins_count", gsm.wins_count))
	var node_type := str(overrides.get("current_node_type", gsm.current_node_type))
	var boss_chance := float(overrides.get("boss_chance", gsm.boss_chance))
	var rolled_round := int(overrides.get("rolled_round", gsm.rolled_round))
	var last_roll_was_boss := bool(overrides.get("last_roll_was_boss", gsm.last_roll_was_boss))
	var reroll_count := int(overrides.get("reroll_count", gsm.reroll_count))
	var clear_round_pools := bool(overrides.get("clear_round_pools", false))

	var deployed_list: Array = []
	for entry in gsm.deployed_troops_data:
		if not entry is Dictionary:
			continue
		var card: Variant = entry.get("card")
		if not card is TroopCard:
			continue
		var pos: Vector2 = entry.get("position", Vector2(160.0, 240.0))
		deployed_list.append({
			"card": card_to_dict(card as TroopCard),
			"cell": int(entry.get("cell", -1)),
			"position": [pos.x, pos.y],
		})

	var bench_list: Array = []
	for res in gsm.player_bench:
		if res is TroopCard:
			bench_list.append({"kind": "troop", "card": card_to_dict(res as TroopCard)})
		elif res is ItemData:
			bench_list.append({"kind": "item", "id": (res as ItemData).id})
		elif res is WeaponData:
			bench_list.append({"kind": "weapon", "id": (res as WeaponData).id})

	var recruit_offers_list: Array = []
	if not clear_round_pools:
		for offer in gsm.shop_offers:
			if offer is TroopCard:
				var c := offer as TroopCard
				recruit_offers_list.append({
					"card": card_to_dict(c),
					"price": Economy.recruit_price(c),
				})
			else:
				recruit_offers_list.append(null)

	var equip_offers_list: Array = []
	if not clear_round_pools:
		for offer in gsm.equipment_offers:
			if offer is ItemData:
				var it := offer as ItemData
				equip_offers_list.append({
					"kind": "item",
					"id": it.id,
					"price": Economy.price_of(it),
				})
			elif offer is WeaponData:
				var wp := offer as WeaponData
				equip_offers_list.append({
					"kind": "weapon",
					"id": wp.id,
					"price": Economy.price_of(wp),
				})
			else:
				equip_offers_list.append(null)

	var wave_list: Array = []
	var wave_stage: int = 0
	var wave_node_type: String = ""
	if not clear_round_pools:
		wave_stage = int(gsm.enemy_wave_stage)
		wave_node_type = str(gsm.enemy_wave_node_type)
		for entry in gsm.enemy_wave_data:
			if not entry is Dictionary:
				continue
			var enemy_card: Variant = entry.get("card")
			if not enemy_card is TroopCard:
				continue
			wave_list.append({
				"card": card_to_dict(enemy_card as TroopCard),
				"cell": int(entry.get("cell", 0)),
				"is_leader": bool(entry.get("is_leader", (enemy_card as TroopCard).is_boss)),
			})

	var recent_unlock_ids: Array[String] = []
	var pm: Node = gsm.get_node_or_null("/root/ProfileManager")
	if pm and "recent_unlocks" in pm:
		for sp in pm.recent_unlocks:
			if sp is SpecialtyData and not sp.id in recent_unlock_ids:
				recent_unlock_ids.append(sp.id)

	return {
		"version": SAVE_VERSION,
		"board": BOARD,
		"map_seed": int(gsm.map_seed),
		"phase": phase,
		"current_stage": stage,
		"wins_count": wins,
		"current_node_type": node_type,
		"boss_chance": boss_chance,
		"rolled_round": rolled_round,
		"last_roll_was_boss": last_roll_was_boss,
		"subbosses_defeated": int(gsm.subbosses_defeated),
		"order_ready": gsm.order_ready.duplicate(),
		"run_medals": int(gsm.run_medals),
		"coins": int(gsm.coins),
		"command_points": int(gsm.command_points),
		"reroll_count": reroll_count,
		"recent_unlocks": recent_unlock_ids,
		"deployed_troops": deployed_list,
		"player_bench": bench_list,
		"shop_offers": recruit_offers_list,
		"equipment_offers": equip_offers_list,
		"enemy_wave": wave_list,
		"enemy_wave_stage": wave_stage,
		"enemy_wave_node_type": wave_node_type,
	}


## Casilla guardada. Las partidas anteriores a la 0.8 usaban un tablero de 7 × 5.
static func _cell(data: Dictionary, entry: Dictionary, fallback: int) -> int:
	var cell := int(entry.get("cell", fallback))
	return cell if int(data.get("board", 1)) >= BOARD else DeploymentGrid.migrate_cell(cell)


## Comprueba que un diccionario leído del disco corresponde a una run válida y reanudable.
static func validate_dict(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var d: Dictionary = data
	var ver := int(d.get("version", 0))
	if ver < 1 or ver > SAVE_VERSION:
		return false
	var phase := str(d.get("phase", ""))
	if not phase in VALID_PHASES:
		return false
	if int(d.get("current_stage", 0)) < 1:
		return false
	var node_type := str(d.get("current_node_type", ""))
	if not node_type in VALID_NODE_TYPES:
		return false
	var deployed: Variant = d.get("deployed_troops", null)
	var bench: Variant = d.get("player_bench", null)
	if not deployed is Array or not bench is Array:
		return false
	var army_count := 0
	for entry in deployed:
		if entry is Dictionary and card_from_dict(entry.get("card")) != null:
			army_count += 1
	for entry in bench:
		if entry is Dictionary and str(entry.get("kind", "")) == "troop":
			if card_from_dict(entry.get("card")) != null:
				army_count += 1
	if army_count <= 0:
		return false
	if phase in ["planning", "combat"]:
		var raw_wave: Variant = d.get("enemy_wave", null)
		if not raw_wave is Array or (raw_wave as Array).is_empty():
			return false
		var valid_enemies := 0
		for item in raw_wave:
			if item is Dictionary and card_from_dict(item.get("card")) != null:
				valid_enemies += 1
		if valid_enemies <= 0:
			return false
	return true


## Resumen ligero para la interfaz del Centro de mando (sin modificar GameStateManager).
static func extract_summary(data: Dictionary) -> Dictionary:
	return {
		"stage": int(data.get("current_stage", 1)),
		"phase": str(data.get("phase", "map")),
		"node_type": str(data.get("current_node_type", "Batalla Normal")),
		"coins": maxi(0, int(data.get("coins", 0))),
		"command_points": maxi(0, int(data.get("command_points", 0))),
	}


## Aplica un diccionario validado sobre GameStateManager y ProfileManager.recent_unlocks.
static func apply_to_state(gsm: Node, data: Dictionary) -> bool:
	if not validate_dict(data):
		return false
	gsm.reset_run()

	gsm.run_phase = str(data.get("phase", "map"))
	gsm.current_stage = maxi(1, int(data.get("current_stage", 1)))
	gsm.map_seed = int(data.get("map_seed", gsm.map_seed))
	gsm.wins_count = maxi(0, int(data.get("wins_count", 0)))
	gsm.current_node_type = str(data.get("current_node_type", gsm.NORMAL_TYPE))
	gsm.boss_chance = clampf(float(data.get("boss_chance", 0.0)), 0.0, 1.0)
	gsm.rolled_round = maxi(0, int(data.get("rolled_round", 0)))
	gsm.last_roll_was_boss = bool(data.get("last_roll_was_boss", false))
	gsm.subbosses_defeated = maxi(0, int(data.get("subbosses_defeated", 0)))
	gsm.order_ready.clear()
	if data.get("order_ready") is Dictionary:
		for id in data.order_ready:
			var round_no = data.order_ready[id]
			if typeof(round_no) in [TYPE_INT, TYPE_FLOAT]:
				gsm.order_ready[id] = maxi(0, int(round_no))
	gsm.run_medals = maxi(0, int(data.get("run_medals", 0)))
	gsm.coins = maxi(0, int(data.get("coins", 0)))
	gsm.command_points = maxi(0, int(data.get("command_points", 0)))
	gsm.reroll_count = maxi(0, int(data.get("reroll_count", 0)))

	for entry in data.get("deployed_troops", []):
		if not entry is Dictionary:
			continue
		var card := card_from_dict(entry.get("card"))
		if card == null:
			continue
		var pos := Vector2(160.0, 240.0)
		var raw_pos: Variant = entry.get("position", [])
		if raw_pos is Array and (raw_pos as Array).size() >= 2:
			pos = Vector2(float(raw_pos[0]), float(raw_pos[1]))
		gsm.deployed_troops_data.append({
			"card": card,
			"cell": _cell(data, entry, -1),
			"position": pos,
		})

	for entry in data.get("player_bench", []):
		if not entry is Dictionary:
			continue
		match str(entry.get("kind", "")):
			"troop":
				var card := card_from_dict(entry.get("card"))
				if card != null:
					gsm.player_bench.append(card)
			"item":
				var it := GameContent.find_item(str(entry.get("id", "")))
				if it != null:
					gsm.player_bench.append(it)
			"weapon":
				var wp := GameContent.find_weapon(str(entry.get("id", "")))
				if wp != null:
					gsm.player_bench.append(wp)

	# Se conservan los huecos vendidos (null) para impedir recargar y rellenar la tienda.
	var raw_recruits: Variant = data.get("shop_offers", [])
	if raw_recruits is Array:
		for item in raw_recruits:
			if item == null:
				gsm.shop_offers.append(null)
			elif item is Dictionary:
				var card_data: Variant = item.get("card", item)
				gsm.shop_offers.append(card_from_dict(card_data))

	var raw_equip: Variant = data.get("equipment_offers", [])
	if raw_equip is Array:
		for item in raw_equip:
			if item == null:
				gsm.equipment_offers.append(null)
			elif item is Dictionary:
				var kind := str(item.get("kind", ""))
				var res_id := str(item.get("id", ""))
				if kind == "item":
					gsm.equipment_offers.append(GameContent.find_item(res_id))
				elif kind == "weapon":
					gsm.equipment_offers.append(GameContent.find_weapon(res_id))
				else:
					gsm.equipment_offers.append(null)

	var raw_wave: Variant = data.get("enemy_wave", [])
	if raw_wave is Array:
		for item in raw_wave:
			if not item is Dictionary:
				continue
			var enemy_card := card_from_dict(item.get("card"))
			if enemy_card == null:
				continue
			enemy_card.is_enemy = true
			gsm.enemy_wave_data.append({
				"card": enemy_card,
				"cell": maxi(0, _cell(data, item, 0)),
				"is_leader": bool(item.get("is_leader", enemy_card.is_boss)),
			})
	gsm.enemy_wave_stage = int(data.get("enemy_wave_stage", 0))
	gsm.enemy_wave_node_type = str(data.get("enemy_wave_node_type", ""))

	var pm: Node = gsm.get_node_or_null("/root/ProfileManager")
	if pm and "recent_unlocks" in pm:
		pm.recent_unlocks.clear()
		var raw_unlocks: Variant = data.get("recent_unlocks", [])
		if raw_unlocks is Array:
			for id in raw_unlocks:
				var sp := GameContent.find_specialty(str(id))
				if sp != null and not sp in pm.recent_unlocks:
					pm.recent_unlocks.append(sp)

	return true


# ---------------------------------------------------------------- lectura y escritura segura

## Escribe el diccionario en disco mediante temporal (.tmp), copia de respaldo (.bak) y renombrado.
static func write_dict(data: Dictionary, target: String = save_path()) -> bool:
	var path := ProjectSettings.globalize_path(target)
	var tmp := path + ".tmp"
	var backup := path + ".bak"
	var bytes := JSON.stringify(data, "\t").to_utf8_buffer()
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("RunSave: no se pudo abrir el temporal: %s" % FileAccess.get_open_error())
		return false
	f.store_buffer(bytes)
	f.flush()
	var write_error := f.get_error()
	var written := f.get_position()
	f.close()
	if write_error != OK or written != bytes.size() or FileAccess.get_file_as_bytes(tmp) != bytes:
		push_error("RunSave: escritura incompleta del temporal de operación")
		return false
	var had_previous := FileAccess.file_exists(path)
	if had_previous:
		var copy_error := DirAccess.copy_absolute(path, backup)
		if copy_error != OK:
			push_error("RunSave: no se pudo crear la copia de seguridad: %s" % copy_error)
			return false
		var remove_error := DirAccess.remove_absolute(path)
		if remove_error != OK:
			push_error("RunSave: no se pudo reemplazar el archivo anterior: %s" % remove_error)
			return false
	var rename_error := DirAccess.rename_absolute(tmp, path)
	if rename_error != OK:
		push_error("RunSave: no se pudo instalar el archivo de operación: %s" % rename_error)
		if had_previous:
			var restore_error := DirAccess.copy_absolute(backup, path)
			if restore_error != OK:
				push_error("RunSave: no se pudo restaurar la operación; se conserva en %s" % backup)
		return false
	return true


## Lee y valida el archivo principal; si falla o está corrupto, intenta la copia .bak.
static func read_valid_dict() -> Variant:
	var primary: Variant = _read_json_file(save_path())
	if validate_dict(primary):
		return primary
	var backup: Variant = _read_json_file(save_path() + ".bak")
	if validate_dict(backup):
		push_warning("RunSave: archivo principal ausente o inválido; se usa la copia de seguridad")
		return backup
	return null


## Borra run.json junto con sus archivos auxiliares .tmp y .bak.
static func delete_files(target: String = save_path()) -> void:
	var path := ProjectSettings.globalize_path(target)
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			var err := DirAccess.remove_absolute(path + suffix)
			if err != OK:
				push_error("RunSave: no se pudo borrar %s: %s" % [path + suffix, err])


static func _read_json_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var text := f.get_as_text()
	var err := f.get_error()
	f.close()
	if err != OK and err != ERR_FILE_EOF:
		return null
	return JSON.parse_string(text)
