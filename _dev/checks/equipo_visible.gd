extends Node
## Compara piezas antes de equipar, después y tras dejar vacío el mismo hueco.
var failed := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error("ROPA: " + label)

func _ready() -> void:
	for manager in [GameStateManager, ProfileManager, SettingsManager]:
		manager.persist = false
	var card := TroopCard.new()
	var model := TroopRig.new()
	add_child(model)
	for role in [""] + TroopRig.Wardrobe.ROLES:
		model.configure(180, role == "medico", false, 723, role, role == "vigia")
		var outfit = model._outfit
		var layers: int = outfit._layers.size()
		var hair: Texture2D = outfit.hair_layer.texture
		var hat: Texture2D = outfit._layers.back().texture
		var boot: Texture2D = model._leg_front.boot.texture
		for id in TroopRig.Wardrobe.WEAR:
			var item := GameContent.find_item(id)
			check(card.add_item(item), id)
			model.set_equipment(card)
			match id:
				"casco_acero": check(outfit._layers.back().texture != hat, id)
				"botas_militares": check(model._leg_front.boot.texture != boot, id)
				"placas_desechables":
					model.set_plates(1)
					check(outfit._plates.size() == 2 and outfit._plates[0].visible and not outfit._plates[1].visible, id)
				_: check(outfit._layers.size() > layers, id)
			card.items.erase(item)
			model.set_equipment(card)
			check(outfit._layers.size() == layers and outfit.hair_layer.texture == hair and model._leg_front.boot.texture == boot, "retirar " + id)
		card.ammo = GameContent.find_item("balas_venenosas")
		model.set_equipment(card)
		check(model._gear_mask == 0, "munición")
		card.ammo = null
		await get_tree().process_frame
	print("ROPA FIN errores=", failed)
	get_tree().quit(1 if failed else 0)
