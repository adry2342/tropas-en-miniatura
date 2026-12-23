class_name Mine
extends Node2D
## Mina del Zapador (v4). Se coloca al empezar el combate delante de su casilla y estalla cuando
## un enemigo pasa por encima. Las del jugador se ven (pequeño disco con luz roja); las enemigas
## no se ven hasta que estallan. El daño cae hacia el borde como el resto de explosiones y nunca
## daña a los compañeros de quien la puso.

const ARM_TIME := 0.6
const TRAP_FEET := DeploymentGrid.FOOT_OFFSET # los pies, respecto al centro de la tropa: ahí se dibujan y se pisan las trampas

var team: int = 0
var damage: float = 40.0
var radius: float = 70.0
var trigger_radius: float = 30.0
var owner_troop: Node = null
var visible_to_player: bool = true
var _armed_t: float = 0.0
var _blink: float = 0.0
var exploded: bool = false
## Habilidad Trampas (2026-10-10): en vez de explotar es un CEPO que muerde al primero que lo pisa
## (daño pequeño y se queda clavado `root_time` s).
var trap_mode: bool = false
var root_time: float = 2.0
## Rango III del Saboteador: además frena a quien pilla.
var slow: float = 0.0
var slow_time: float = 2.0


func _ready() -> void:
	z_index = FxArt.GROUND_Z
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_to_group("mines")
	visible = visible_to_player


func _physics_process(delta: float) -> void:
	if exploded:
		return
	_armed_t += delta
	var was_lit := fmod(_blink, 1.0) < 0.5
	_blink += delta
	if _armed_t < ARM_TIME or (not trap_mode and was_lit != (fmod(_blink, 1.0) < 0.5)):
		queue_redraw()
	if _armed_t < ARM_TIME:
		return
	for t in TroopRegistry.troops(get_tree()):
		if not is_instance_valid(t) or t.is_dead or t.has_meta("is_drag_preview") or not ("team" in t):
			continue
		if t.team == team:
			continue
		if t.has_meta("summon"):
			continue
		var at: Vector2 = t.global_position + Vector2(0, TRAP_FEET)
		if at.distance_to(global_position) <= trigger_radius:
			if trap_mode:
				_bite(t)
			else:
				detonate()
			return


func _bite(t: Node) -> void:
	exploded = true
	var att = owner_troop if is_instance_valid(owner_troop) else null
	CombatFX.flash(get_parent(), global_position, Color(1.0, 0.85, 0.6, 0.7), 16.0, 0.2)
	if get_parent() == null or not get_parent().has_meta("silent"):
		Audio.sfx_at(&"bullet_hit", global_position, -1.0)
	t.show_text("🪤 ¡Cepo!", Color(1.0, 0.75, 0.4), 12, -4.0)
	if t.has_method("root"):
		t.root(root_time)
	_hinder(t)
	CombatFX.apply_hit(t, {"damage": damage, "lethal": false, "attacker": att, "trap": true})
	queue_free()


func _hinder(t: Node) -> void:
	if slow > 0.0 and is_instance_valid(t) and not t.is_dead:
		t.add_buff("trampa_freno", "move_speed", -slow, slow_time)


func detonate() -> void:
	if exploded:
		return
	exploded = true
	visible = true
	CombatFX.explosion(get_parent(), global_position, radius)
	CombatFX.text(get_parent(), global_position + Vector2(0, -24), "💥 ¡Mina!", Color(1.0, 0.6, 0.2), 13)
	var att = owner_troop if is_instance_valid(owner_troop) else null
	var core := global_position - Vector2(0, TRAP_FEET) # a la altura del cuerpo de quien la pisa
	for e in CombatFX.enemies_in_radius(get_tree(), core, radius, team):
		var f := clampf(e.global_position.distance_to(core) / radius, 0.0, 1.0)
		CombatFX.apply_hit(e, {"damage": damage * lerpf(1.0, 0.35, f), "lethal": false,
				"attacker": att, "anti_armor": true, "mine": true})
		_hinder(e)
	queue_free()


func _draw() -> void:
	if exploded:
		return
	if trap_mode:
		FxArt.stamp(self, "cepo", Vector2.ZERO, 34.0 * _settle())
		return
	FxArt.stamp(self, "mina", Vector2.ZERO, 25.0 * _settle())
	var lit := fmod(_blink, 1.0) < 0.5
	if lit:
		FxArt.stamp(self, "brillo", Vector2(0, -1), 17.0, Color(1.0, 0.35, 0.25, 0.8))
	draw_circle(Vector2(0, -1), 2.2, Color("ff5a4a") if lit else Color("7a2a34"), true, -1.0, true)


## Se asienta en el suelo mientras se arma.
func _settle() -> float:
	return 1.0 + 0.25 * (1.0 - smoothstep(0.0, ARM_TIME * 0.5, _armed_t))
