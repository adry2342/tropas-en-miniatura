class_name SpecialtyProgression
extends RefCounted
## Meta-progresión de especialidades (persistente entre runs; el rango de cada una lo guarda ProfileManager).
##
## Cada especialidad tiene un ÁRBOL VERTICAL sin ramas:
##   rango 0 = la especialidad tal cual (siempre "desbloqueada")
##   rangos 1..MAX_RANK = mejoras que se compran en orden, de abajo arriba, con Medallas de mando (🏅).
## Las mejoras se aplican SOLO a las tropas del jugador (TroopCard.is_enemy == false) con esa especialidad.
##
## ─── CÓMO RELLENAR LAS MEJORAS (diseño) ───────────────────────────────────────────────────────────
## Edita DEFAULT_TREES. Cada especialidad (id de GameContent) es una lista de MAX_RANK nodos, del rango 1
## (abajo, el primero que se compra) al rango 4 (arriba). Cada nodo es un diccionario:
##   "name":        texto corto que se ve en el árbol ("Mejora I", "Vendas de campaña"…)
##   "description": una frase con lo que hace
##   "passive":     texto opcional de la pasiva acumulada que se muestra desde este rango
##   "cost":        Medallas de mando que cuesta desbloquearlo
##   "modifiers":   modificadores de estadística que SUMA este rango, con las mismas claves que
##                  TroopStats.MODIFIER_KEYS (p. ej. {"health": 10.0, "accuracy": 5.0})
##   "effects":     efectos especiales {effect_id: params}, igual que SpecialtyData.extra_effects
##                  (se resuelven en effects.gd; p. ej. {"autocuracion": {"hps": 2.0}})
## Los rangos se ACUMULAN: con rango 3 la tropa tiene los modificadores de los nodos 1, 2 y 3 sumados
## (y los efectos de los tres fusionados: si un efecto se repite, gana el mayor de cada parámetro).
## ──────────────────────────────────────────────────────────────────────────────────────────────────

const MAX_RANK := 4
const DEFAULT_COSTS: Array[int] = [3, 5, 8, 12]

## Medallas de mando: se ganan AL MOMENTO al derrotar a un jefe (no al terminar la run).
##   Jefe de Sector N (ronda 10·N): MEDALS_SUBBOSS_BASE + MEDALS_SUBBOSS_PER_TIER·(N−1)  → 3, 4, 5, 6…
##   Jefe Final: MEDALS_FINAL_BOSS
## Valores PROVISIONALES: se equilibran aquí.
const MEDALS_SUBBOSS_BASE := 3
const MEDALS_SUBBOSS_PER_TIER := 1
const MEDALS_FINAL_BOSS := 8

const DEFAULT_TREES := {
	"soldado": [
		{
			"name": "Fuego sostenido", "description": "La supresión de cada impacto dura 2 s en lugar de 1,5 s.",
			"passive": "Cada impacto suprime al blanco 2 s: −15 de precisión, −22 de movilidad y −20 de cadencia. Los impactos renuevan la duración.",
			"cost": 3, "modifiers": {}, "effects": {"supresion": {"duration": 2.0}}
		},
		{
			"name": "Cabezas abajo", "description": "Los enemigos que suprime hacen además 6 de daño menos.",
			"passive": "Cada impacto suprime al blanco 2 s: −15 de precisión, −22 de movilidad, −20 de cadencia y −6 de daño.",
			"cost": 5, "modifiers": {}, "effects": {"supresion": {"weaken": 6.0}}
		},
		{
			"name": "Aprovechad el hueco", "description": "Si cae un enemigo que él mató o tenía suprimido, él y el aliado más cercano (200 px) ganan +12 de cadencia 3 s.",
			"passive": "Cada impacto suprime 2 s (−15 de precisión, −22 de movilidad, −20 de cadencia, −6 de daño). Si cae un enemigo suyo o suprimido, él y el aliado más cercano ganan +12 de cadencia 3 s.",
			"cost": 8, "modifiers": {}, "effects": {"rafaga": {"fire_rate": 12.0, "duration": 3.0, "radius": 200.0}}
		},
		{
			"name": "Última línea", "description": "Una vez por combate, al bajar del 35 % de vida, él y hasta dos aliados a 220 px ganan un escudo del 12 % de su vida.",
			"passive": "Cada impacto suprime 2 s (−15 de precisión, −22 de movilidad, −20 de cadencia, −6 de daño). Con cada baja propia o suprimida, +12 de cadencia 3 s a él y a un aliado. Con menos del 35 % de vida, escudo del 12 % para él y dos aliados.",
			"cost": 12, "modifiers": {}, "effects": {"ultima_linea": {"threshold": 0.35, "shield": 0.12, "allies": 2.0, "radius": 220.0}}
		},
	],
	"medico": [ # Doctor
		{
			"name": "Cuidados intensivos", "description": "+30 de curación en todas sus curas, incluido el botiquín.",
			"passive": "Con +30 de curación, cada 4 s cura un 7,8 % al aliado más herido a 220 px. Una vez por combate estabiliza a quien iba a caer, con un 32,5 % de vida.",
			"cost": 3, "modifiers": {"heal": 30.0}, "effects": {}
		},
		{
			"name": "Botiquín completo", "description": "Antes de curar, limpia el veneno y la supresión del aliado.",
			"passive": "Cada 4 s limpia el veneno y la supresión del aliado más herido a 220 px y le cura un 7,8 %. Una vez por combate estabiliza a quien iba a caer, con un 32,5 % de vida.",
			"cost": 5, "modifiers": {}, "effects": {"primeros_auxilios": {"cleanse": 1.0}}
		},
		{
			"name": "Dos camillas", "description": "Cada cura llega también al segundo aliado más herido, al 70 %.",
			"passive": "Cada 4 s limpia el veneno y la supresión del más herido a 220 px y le cura un 7,8 %; al segundo, el 70 % de eso. Una vez por combate estabiliza a quien iba a caer, con un 32,5 % de vida.",
			"cost": 8, "modifiers": {}, "effects": {"primeros_auxilios": {"second": 0.7}}
		},
		{
			"name": "Milagro de campaña", "description": "Estabilizar devuelve un 45 % de la vida en lugar del 25 %, y el rescatado recibe la mitad de daño durante 0,8 s.",
			"passive": "Cada 4 s limpia y cura un 7,8 % al más herido a 220 px y el 70 % de eso al segundo. Una vez por combate estabiliza a quien iba a caer: recupera un 58,5 % y recibe la mitad de daño 0,8 s.",
			"cost": 12, "modifiers": {}, "effects": {"estabilizar": {"heal_pct": 0.45, "guard": 0.5, "guard_time": 0.8}}
		},
	],
	"comunicaciones": [ # Radioperador: el radar de los rangos I–IV lo pinta enemy_heatmap.gd
		{
			"name": "Recuento", "description": "El radar dice cuántos enemigos hay al fondo, en el centro y cerca.",
			"passive": "Radar con recuento de enemigos por franjas. En combate marca cada 4 s al más peligroso (+15 de daño recibido) y pide artillería una vez, a los 6 s.",
			"cost": 3, "modifiers": {}, "effects": {"radar": {"rank": 1.0}}
		},
		{
			"name": "Coordenadas", "description": "El radar señala la casilla exacta de cada enemigo.",
			"passive": "Radar con recuento y casillas exactas. En combate marca cada 4 s al más peligroso (+15 de daño recibido) y pide artillería una vez, a los 6 s.",
			"cost": 5, "modifiers": {}, "effects": {"radar": {"rank": 2.0}}
		},
		{
			"name": "Escucha enemiga", "description": "El radar revela el arma y el oficio de cada enemigo.",
			"passive": "Radar con casillas exactas, armas y oficios. En combate marca cada 4 s al más peligroso (+15 de daño recibido) y pide artillería una vez, a los 6 s.",
			"cost": 8, "modifiers": {}, "effects": {"radar": {"rank": 3.0}}
		},
		{
			"name": "Línea directa", "description": "El radar añade nombre, nivel y vida. La primera marca llega a 1 s en lugar de 2 s y la artillería a los 5,5 s en lugar de 6 s.",
			"passive": "Radar con la ficha completa de cada enemigo. Marca al más peligroso a 1 s y luego cada 4 s (+15 de daño recibido). Pide artillería una vez, a los 5,5 s.",
			"cost": 12, "modifiers": {}, "effects": {"radar": {"rank": 4.0}, "radio": {"first_mark": 1.0, "artillery_rush": 0.5}}
		},
	],
	"mecanico": [
		{
			"name": "Mantenimiento y minimoto", "description": "Elige antes de combatir. A pie, la torreta aguanta un tercio más y se repara un 3 % por segundo sin recibir disparos. En moto, avanzas rápido en lugar de montar el taller.",
			"passive": "Puede salir en minimoto. A pie, da un escudo del 8 % de vida al aliado más cercano y monta una torreta reforzada que se repara un 3 % por segundo cuando no le disparan.",
			"cost": 3, "modifiers": {}, "effects": {"taller": {"level": 1.0}}
		},
		{
			"name": "Blindaje y pólvora", "description": "La torreta gana 20 de armadura y explota al caer: 22 de daño a los enemigos a 65 px.",
			"passive": "Da un escudo del 8 % de vida al aliado más cercano y monta una torreta blindada (20 de armadura) que se repara y explota al caer.",
			"cost": 5, "modifiers": {}, "effects": {"taller": {"level": 2.0}}
		},
		{
			"name": "Mini tanque", "description": "La torreta se convierte en un mini tanque teledirigido: con el mismo cañón y el mismo blindaje, ahora avanza con el pelotón. Tiene un cuarto menos de vida.",
			"passive": "Da un escudo del 8 % de vida al aliado más cercano y dirige un mini tanque blindado que avanza, dispara, se repara y explota al caer.",
			"cost": 8, "modifiers": {}, "effects": {"taller": {"level": 3.0}}
		},
		{
			"name": "Taller sobre ruedas", "description": "El escudo inicial sube al 10 %, el tanque frena a quien alcanza (−15 de movilidad) y, si lo destruyen, monta una torreta de emergencia una vez.",
			"passive": "Da un escudo del 10 % de vida al aliado más cercano y dirige un mini tanque blindado cuyos disparos quitan 15 de movilidad 1 s. Si se lo destruyen, monta una torreta de emergencia una vez.",
			"cost": 12, "modifiers": {}, "effects": {"taller": {"shield": 0.1, "bullet_slow": 15.0, "spare": 0.4}}
		},
	],
	"infiltrado": [
		{
			"name": "Por la espalda", "description": "+25 de daño contra enemigos que apuntan a otro.",
			"passive": "Nadie le apunta los primeros 1,5 s si hay otro aliado, hasta que ataca. Hace +25 de daño a quien apunta a otro.",
			"cost": 3, "modifiers": {}, "effects": {"infiltrado": {"backstab": 25.0}}
		},
		{
			"name": "Paso ligero", "description": "+35 de movilidad durante los primeros 2,5 s del combate.",
			"passive": "Nadie le apunta los primeros 1,5 s si hay otro aliado, hasta que ataca. Empieza con +35 de movilidad 2,5 s y hace +25 de daño a quien apunta a otro.",
			"cost": 5, "modifiers": {}, "effects": {"infiltrado": {"rush": 35.0, "rush_time": 2.5}}
		},
		{
			"name": "Bomba de humo", "description": "Una vez por combate, al bajar del 35 % de vida, desaparece 1 s y salta 70 px lejos del enemigo.",
			"passive": "Empieza sin que nadie le apunte 1,5 s y con +35 de movilidad 2,5 s. Hace +25 de daño a quien apunta a otro. Con menos del 35 % de vida desaparece 1 s y salta atrás, una vez.",
			"cost": 8, "modifiers": {}, "effects": {"infiltrado": {"escape": 0.35, "vanish": 1.0, "jump": 70.0}}
		},
		{
			"name": "Tras las líneas", "description": "Empieza el combate detrás de las filas enemigas con un escudo del 12 % de vida 2,5 s. Durante 3,5 s, ni atacando le apuntan.",
			"passive": "A los 0,5 s aparece detrás de las filas enemigas con un escudo del 12 % 2,5 s; si hay otro aliado, nadie le apunta 3,5 s aunque ataque. +25 de daño a quien apunta a otro. Con menos del 35 % de vida, humo y salto atrás una vez.",
			"cost": 12, "modifiers": {}, "effects": {"infiltrado": {"behind": 1.0, "ambush": 3.5, "shield": 0.12, "shield_time": 2.5}}
		},
	],
	"vigia": [
		{
			"name": "Alerta temprana", "description": "Entra en guardia tras 0,8 s sin moverse en lugar de 1,2 s.",
			"passive": "Tras 0,8 s quieto gana 50 de alcance y 10 de precisión. Reacciona una vez por enemigo que entra en su alcance, con +50 de daño. Prioriza las amenazas.",
			"cost": 3, "modifiers": {}, "effects": {"guardia": {"still_time_bonus": 0.4}}
		},
		{
			"name": "Pulso de centinela", "description": "Conserva la guardia durante 0,8 s al moverse y en guardia gana +15 de precisión en lugar de +10.",
			"passive": "Tras 0,8 s quieto gana 50 de alcance y 15 de precisión, y los conserva 0,8 s al moverse. Reacciona una vez por enemigo que entra en su alcance, con +50 de daño.",
			"cost": 5, "modifiers": {}, "effects": {"guardia": {"grace": 0.8, "accuracy": 0.15}}
		},
		{
			"name": "Alto ahí", "description": "Su disparo de reacción quita 35 de movilidad 1,5 s y ya no se pierde: si no puede disparar cuando el enemigo entra, lo hace en cuanto pueda.",
			"passive": "Tras 0,8 s quieto gana 50 de alcance y 15 de precisión (los conserva 0,8 s al moverse). Reacciona una vez a cada enemigo que entra o ya está en su alcance: +50 de daño y −35 de movilidad 1,5 s.",
			"cost": 8, "modifiers": {}, "effects": {"guardia": {"slow": 35.0, "slow_time": 1.5, "hold": 1.0}}
		},
		{
			"name": "Zona prohibida", "description": "Contra marcados o suprimidos, la reacción hace +30 de daño y puede repetirse con otro enemigo a los 0,25 s en lugar de 0,8 s.",
			"passive": "Tras 0,8 s quieto gana 50 de alcance y 15 de precisión (0,8 s más al moverse). Reacciona una vez a cada enemigo a su alcance: +50 de daño y −35 de movilidad 1,5 s. Contra marcados o suprimidos, +30 de daño y vuelve a los 0,25 s.",
			"cost": 12, "modifiers": {}, "effects": {"guardia": {"pinned_damage": 0.3, "pinned_cd": 0.25}}
		},
	],
	"saboteador": [
		{
			"name": "Tornillos flojos", "description": "El sabotaje dura 4,5 s en lugar de 3,5 s y ese enemigo recibe +5 de daño mientras tanto.",
			"passive": "Sabotea al enemigo más peligroso: desde su primer ataque pierde 25 de cadencia y 15 de precisión y recibe +5 de daño durante 4,5 s.",
			"cost": 3, "modifiers": {}, "effects": {"sabotaje": {"duration": 4.5, "exposed": 5.0}}
		},
		{
			"name": "Regalo en el camino", "description": "Empieza con un cepo gratis en la zona que va a cruzar el enemigo: 8 de daño y 0,6 s clavado.",
			"passive": "Sabotea al enemigo más peligroso 4,5 s (−25 de cadencia, −15 de precisión, +5 de daño recibido) y deja un cepo en la zona que va a cruzar el enemigo.",
			"cost": 5, "modifiers": {}, "effects": {"sabotaje": {"cepo": 8.0, "root": 0.6}}
		},
		{
			"name": "Campo minado", "description": "Añade una mina gratis de 12 de daño. Sus cepos, minas, cables y cebos son un 15 % más fuertes y quitan 20 de movilidad 1,5 s.",
			"passive": "Sabotea al enemigo más peligroso 4,5 s (−25 de cadencia, −15 de precisión, +5 de daño recibido). Deja un cepo y una mina; todas sus trampas son un 15 % más fuertes y frenan. Máximo 3 al empezar.",
			"cost": 8, "modifiers": {}, "effects": {"sabotaje": {"mina": 12.0, "power": 0.15, "trap_slow": 20.0, "trap_slow_time": 1.5}}
		},
		{
			"name": "Sabotaje en cadena", "description": "Sabotea a un segundo enemigo, con la mitad de efecto y de tiempo. A los dos, su primera recarga tarda un 30 % más (2 s como mucho) y a un arma blanca le bloquea el primer golpe 0,6 s.",
			"passive": "Sabotea al enemigo más peligroso 4,5 s (−25 de cadencia, −15 de precisión, +5 de daño recibido) y al segundo la mitad; a los dos les encasquilla la primera recarga o el primer golpe. Deja un cepo y una mina reforzados que frenan.",
			"cost": 12, "modifiers": {}, "effects": {"sabotaje": {"targets": 2.0, "second": 0.5, "jam": 0.3, "jam_max": 2.0, "block": 0.6}}
		},
	],
}

## Árboles en uso (copia profunda de DEFAULT_TREES; los tests pueden retocarla y luego llamar a reset_trees()).
static var trees: Dictionary = DEFAULT_TREES.duplicate(true)


## Restaura los árboles por defecto.
static func reset_trees() -> void:
	trees = DEFAULT_TREES.duplicate(true)


## Nodos (rangos 1..MAX_RANK, de abajo arriba) de una especialidad. Especialidad desconocida → [].
static func nodes(id: String) -> Array:
	return trees.get(id, [])


## Nodo de un rango (1..MAX_RANK). Fuera de rango o especialidad desconocida → {}.
static func node(id: String, rank: int) -> Dictionary:
	var list := nodes(id)
	if rank < 1 or rank > list.size():
		return {}
	return list[rank - 1]


## Un nodo reservado sin beneficio no debe consumir medallas.
static func has_upgrade(id: String, rank: int) -> bool:
	var n := node(id, rank)
	return not n.get("modifiers", {}).is_empty() or not n.get("effects", {}).is_empty()


## Coste en Medallas de mando del nodo de ese rango (0 si no existe).
static func cost(id: String, rank: int) -> int:
	var n := node(id, rank)
	if n.is_empty():
		return 0
	return int(n.get("cost", DEFAULT_COSTS[clampi(rank - 1, 0, DEFAULT_COSTS.size() - 1)]))


## Suma de los modificadores de los nodos 1..rank.
static func modifiers_for(id: String, rank: int) -> Dictionary:
	var total := {}
	if rank <= 0:
		return total
	var list := nodes(id)
	for i in mini(rank, list.size()):
		var mods = list[i].get("modifiers", {})
		for k in mods:
			total[k] = float(total.get(k, 0.0)) + float(mods[k])
	return total


## Efectos fusionados de los nodos 1..rank (si un efecto se repite, gana el mayor de cada parámetro numérico).
static func effects_for(id: String, rank: int) -> Dictionary:
	var out := {}
	if rank <= 0:
		return out
	var list := nodes(id)
	for i in mini(rank, list.size()):
		var effs = list[i].get("effects", {})
		for eid in effs:
			var params: Dictionary = effs[eid] if effs[eid] is Dictionary else {}
			if not out.has(eid):
				out[eid] = params.duplicate()
				continue
			var cur: Dictionary = out[eid]
			for k in params:
				var v = params[k]
				if (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) and cur.has(k):
					cur[k] = maxf(float(cur[k]), float(v))
				else:
					cur[k] = v
	return out


# ---------------------------------------------------------------- desbloqueo de especialidades
## v7.1: en un perfil nuevo solo está el Soldado. Cada hito del juego desbloquea otra especialidad
## (una vez por perfil).
##   milestone: "" = desde el principio · "sector_N" = llegar al N.º Jefe de Sector (ronda 10·N)
##              "beat_sector_N" = derrotarlo · "final_boss" = vencer al Jefe Final
## v0.8: el Modo Infinito aún no existe y a la ronda 40 casi nunca se llega (antes suele salir el Jefe Final),
## así que Mecánico y Saboteador se consiguen derrotando Jefes de Sector. `old` = hito antiguo, que sigue valiendo.
const UNLOCKS := [
	{"id": "soldado", "milestone": "", "text": "Disponible desde el principio"},
	{"id": "medico", "milestone": "sector_1", "text": "Llega al 1.er Jefe de Sector (ronda 10)"},
	{"id": "comunicaciones", "milestone": "sector_2", "text": "Llega al 2.º Jefe de Sector (ronda 20)"},
	{"id": "mecanico", "milestone": "beat_sector_2", "old": "sector_4", "text": "Derrota al 2.º Jefe de Sector (ronda 20)"},
	{"id": "vigia", "milestone": "sector_3", "text": "Llega al 3.er Jefe de Sector (ronda 30)"},
	{"id": "saboteador", "milestone": "beat_sector_3", "old": "infinite_mode", "text": "Derrota al 3.er Jefe de Sector (ronda 30)"},
	{"id": "infiltrado", "milestone": "final_boss", "text": "Vence al Jefe Final (puede aparecer desde la ronda 11)"},
]


## Hito que desbloquea una especialidad ("" = libre desde el principio).
static func unlock_milestone(id: String) -> String:
	for u in UNLOCKS:
		if u.id == id:
			return u.milestone
	return ""


## ¿Tiene ya ese perfil el hito de la especialidad? Vale también el hito antiguo, y haber llegado a un
## Jefe de Sector prueba que derrotó a los anteriores: los perfiles ya guardados no pierden nada.
static func milestone_met(id: String, reached: Array) -> bool:
	for u in UNLOCKS:
		if u.id != id or u.milestone == "":
			continue
		if u.milestone in reached or u.get("old", "") in reached:
			return true
		if u.milestone.begins_with("beat_sector_"):
			var n := int(u.milestone.trim_prefix("beat_sector_"))
			for m in reached:
				if str(m).begins_with("sector_") and int(str(m).trim_prefix("sector_")) > n:
					return true
	return false


## Texto de cómo se desbloquea (para la UI).
static func unlock_text(id: String) -> String:
	for u in UNLOCKS:
		if u.id == id:
			return u.text
	return ""


## Especialidades que desbloquea un hito.
static func ids_for_milestone(milestone: String) -> Array[String]:
	var out: Array[String] = []
	for u in UNLOCKS:
		if u.milestone == milestone and milestone != "":
			out.append(u.id)
	return out


## ¿Está desbloqueada en el perfil del jugador? Sin perfil (herramientas, simulador) → todas.
static func is_unlocked(id: String) -> bool:
	var pm := _profile()
	if pm == null or not pm.has_method("is_specialty_unlocked"):
		return true
	return bool(pm.is_specialty_unlocked(id))


## Especialidades que puede usar el jugador (reclutas especializados y elección en Nv. 5).
static func available_specialties() -> Array[SpecialtyData]:
	var out: Array[SpecialtyData] = []
	for sp in GameContent.specialties():
		if is_unlocked(sp.id):
			out.append(sp)
	return out


static func _profile() -> Node:
	var loop := Engine.get_main_loop()
	if not loop is SceneTree or (loop as SceneTree).root == null:
		return null
	return (loop as SceneTree).root.get_node_or_null("/root/ProfileManager")


## Medallas que da derrotar a un jefe. `node_type` = "Jefe de Sector" / "Jefe Final"; `tier` = N.º de sector (1, 2…).
## Cualquier otra ronda → 0.
static func medals_for_boss(node_type: String, tier: int = 1) -> int:
	match node_type:
		"Jefe de Sector":
			return MEDALS_SUBBOSS_BASE + MEDALS_SUBBOSS_PER_TIER * maxi(0, tier - 1)
		"Jefe Final":
			return MEDALS_FINAL_BOSS
	return 0


## Texto corto de cómo se ganan las medallas (tooltips y paneles).
static func medals_hint() -> String:
	return "Se ganan al derrotar jefes: Jefe de Sector %d (+%d por sector) · Jefe Final %d." % [
		MEDALS_SUBBOSS_BASE, MEDALS_SUBBOSS_PER_TIER, MEDALS_FINAL_BOSS]


## Rango actual de una especialidad según el perfil (autoload ProfileManager). Sin perfil → 0.
## Barato y seguro desde código estático (TroopStats, Effects).
static func current_rank(id: String) -> int:
	var loop := Engine.get_main_loop()
	if not loop is SceneTree:
		return 0
	var root: Window = (loop as SceneTree).root
	if root == null:
		return 0
	var pm := root.get_node_or_null("/root/ProfileManager")
	if pm == null or not pm.has_method("get_rank"):
		return 0
	return int(pm.get_rank(id))


## La ficha de un rival siempre describe la especialidad base.
static func passive_text(sp: SpecialtyData, enemy := false) -> String:
	if not enemy:
		for rank in range(current_rank(sp.id), 0, -1):
			var upgrade := node(sp.id, rank)
			if upgrade.has("passive"):
				return upgrade.passive
	return sp.passive_description
