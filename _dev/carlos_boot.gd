extends Node
## Escena temporal (2026-11-11): monta una run para revisar los cambios pedidos por Carlos
## (trampas, señuelo, ficha al pasar el ratón, mejora de arma, victoria y precios). No forma parte del juego.

func _ready() -> void:
	var gsm := GameStateManager
	gsm.reset_run()
	gsm.coins = 12
	gsm.command_points = 20
	gsm.current_stage = 18
	gsm.current_node_type = "Batalla Normal"
	var defs := [
		["Trampero", "fusil_asalto", ["trampas", "cable_trampa", "senuelo"], 12],
		["Navaja", "cuchillo", ["segunda_piel", "pildora", "esquiva", "piel_dura", "velocista", "inercia", "ojo_por_ojo"], 13],
		["Vigilante", "rifle_francotirador", ["trinchera", "mira_laser"], 6],
		["Corto", "escopeta", ["senuelo", "trampas"], 8],
	]
	for d in defs:
		var c: TroopCard = UnitFactory.make_recruit()
		c.unit_name = d[0]
		c.weapons = [GameContent.find_weapon(d[1])]
		c.equipped_weapon = 0
		c.level = 4
		c.base_health = 420.0
		c.base_damage = 1.6
		for id in d[2]:
			var sk: SkillData = GameContent.find_skill(id)
			if id == "trampas":
				sk = sk.duplicate() # solo para la captura: siempre 2 cepos
				sk.params = sk.params.duplicate()
				sk.params["w0"] = 0.0
				sk.params["w1"] = 0.0
				sk.params["w2"] = 100.0
			c.skills.append(sk)
		gsm.deployed_troops_data.append({"card": c, "cell": d[3], "position": Vector2(160, 240)})
	var nav: TroopCard = gsm.deployed_troops_data[1].card
	nav.items.append(GameContent.find_item("chaleco_tactico"))
	nav.items.append(GameContent.find_item("botiquin"))
	var vig: TroopCard = gsm.deployed_troops_data[2].card
	vig.weapon_levels["rifle_francotirador"] = 3
	vig.weapons.append(GameContent.find_weapon("pistola"))
	vig.ammo = GameContent.find_item("balas_perforantes")
	get_tree().change_scene_to_file.call_deferred("res://Scenes/Battle/battle.tscn")
