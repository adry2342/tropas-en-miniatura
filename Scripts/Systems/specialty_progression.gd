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
const PENDING_TEXT := "Mejora pendiente de definir"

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
			"passive": "Cada impacto suprime al blanco 2 s. Pierde 15 de precisión, 22 de movilidad y 20 de cadencia. Los impactos renuevan la duración.",
			"cost": 3, "modifiers": {}, "effects": {"supresion": {"duration": 2.0}}
		},
		{"name": "Mejora II", "description": PENDING_TEXT, "cost": 5, "modifiers": {}, "effects": {}},
		{"name": "Mejora III", "description": PENDING_TEXT, "cost": 8, "modifiers": {}, "effects": {}},
		{"name": "Mejora IV", "description": PENDING_TEXT, "cost": 12, "modifiers": {}, "effects": {}},
	],
	"medico": [ # Doctor
		{
			"name": "Cuidados intensivos", "description": "Mejora Primeros auxilios, Estabilizar y las curas propias, incluido el botiquín.",
			"passive": "Con +15 de curación, cada 4 s cura un 6,9 % al aliado más herido a 220 px. Una vez por combate estabiliza con 1 PV y una cura del 28,75 %. También mejora el botiquín.",
			"cost": 3, "modifiers": {"heal": 15.0}, "effects": {}
		},
		{"name": "Mejora II", "description": PENDING_TEXT, "cost": 5, "modifiers": {}, "effects": {}},
		{"name": "Mejora III", "description": PENDING_TEXT, "cost": 8, "modifiers": {}, "effects": {}},
		{"name": "Mejora IV", "description": PENDING_TEXT, "cost": 12, "modifiers": {}, "effects": {}},
	],
	"comunicaciones": [ # Radioperador
		{"name": "Mejora I", "description": PENDING_TEXT, "cost": 3, "modifiers": {}, "effects": {}},
		{"name": "Mejora II", "description": PENDING_TEXT, "cost": 5, "modifiers": {}, "effects": {}},
		{"name": "Mejora III", "description": PENDING_TEXT, "cost": 8, "modifiers": {}, "effects": {}},
		{"name": "Mejora IV", "description": PENDING_TEXT, "cost": 12, "modifiers": {}, "effects": {}},
	],
	"mecanico": [
		{"name": "Mejora I", "description": PENDING_TEXT, "cost": 3, "modifiers": {}, "effects": {}},
		{"name": "Mejora II", "description": PENDING_TEXT, "cost": 5, "modifiers": {}, "effects": {}},
		{"name": "Mejora III", "description": PENDING_TEXT, "cost": 8, "modifiers": {}, "effects": {}},
		{"name": "Mejora IV", "description": PENDING_TEXT, "cost": 12, "modifiers": {}, "effects": {}},
	],
	"infiltrado": [
		{"name": "Mejora I", "description": PENDING_TEXT, "cost": 3, "modifiers": {}, "effects": {}},
		{"name": "Mejora II", "description": PENDING_TEXT, "cost": 5, "modifiers": {}, "effects": {}},
		{"name": "Mejora III", "description": PENDING_TEXT, "cost": 8, "modifiers": {}, "effects": {}},
		{"name": "Mejora IV", "description": PENDING_TEXT, "cost": 12, "modifiers": {}, "effects": {}},
	],
	"vigia": [
		{
			"name": "Alerta temprana", "description": "Entra en guardia tras 1 s sin moverse en lugar de 1,2 s.",
			"passive": "Tras 1 s quieto gana 50 de alcance y 10 de precisión. Reacciona una vez por enemigo que entra en su alcance con 50 de daño adicional. Prioriza las amenazas.",
			"cost": 3, "modifiers": {}, "effects": {"guardia": {"still_time_bonus": 0.2}}
		},
		{"name": "Mejora II", "description": PENDING_TEXT, "cost": 5, "modifiers": {}, "effects": {}},
		{"name": "Mejora III", "description": PENDING_TEXT, "cost": 8, "modifiers": {}, "effects": {}},
		{"name": "Mejora IV", "description": PENDING_TEXT, "cost": 12, "modifiers": {}, "effects": {}},
	],
	"saboteador": [
		{"name": "Mejora I", "description": PENDING_TEXT, "cost": 3, "modifiers": {}, "effects": {}},
		{"name": "Mejora II", "description": PENDING_TEXT, "cost": 5, "modifiers": {}, "effects": {}},
		{"name": "Mejora III", "description": PENDING_TEXT, "cost": 8, "modifiers": {}, "effects": {}},
		{"name": "Mejora IV", "description": PENDING_TEXT, "cost": 12, "modifiers": {}, "effects": {}},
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
## (una vez por perfil). Orden y hitos PROVISIONALES: se cambian aquí.
##   milestone: "" = desde el principio · "sector_N" = llegar al N.º Jefe de Sector (ronda 10·N)
##              "final_boss" = vencer al Jefe Final · "infinite_mode" = completar el Modo Infinito
const UNLOCKS := [
	{"id": "soldado", "milestone": "", "text": "Disponible desde el principio"},
	{"id": "medico", "milestone": "sector_1", "text": "Llega al 1.er Jefe de Sector (ronda 10)"},
	{"id": "comunicaciones", "milestone": "sector_2", "text": "Llega al 2.º Jefe de Sector (ronda 20)"},
	{"id": "vigia", "milestone": "sector_3", "text": "Llega al 3.er Jefe de Sector (ronda 30)"},
	{"id": "infiltrado", "milestone": "final_boss", "text": "Vence al Jefe Final"},
	{"id": "mecanico", "milestone": "sector_4", "text": "Llega al 4.º Jefe de Sector (ronda 40)"},
	{"id": "saboteador", "milestone": "infinite_mode", "text": "Completa el Modo Infinito"},
]


## Hito que desbloquea una especialidad ("" = libre desde el principio).
static func unlock_milestone(id: String) -> String:
	for u in UNLOCKS:
		if u.id == id:
			return u.milestone
	return ""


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
