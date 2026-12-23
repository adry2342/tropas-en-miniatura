class_name SkillFX
extends RefCounted
## Efectos visuales y pequeños nodos de las habilidades generales (2026-10-10):
## tambor de la Ruleta rusa, mecha de la Cadena de pólvora, orbes de curación, cable trampa,
## granada cegadora y nube de gas. Todo dibujado por código, con el mismo trazo oscuro del juego.

const INK := Color(0.08, 0.07, 0.06, 0.95)



# ================================================================ Ruleta rusa

## Tambor del revólver sobre la cabeza del soldado: 6 recámaras, la del turno se ilumina; una flecha
## dice a quién apunta (a él o al enemigo) y, en el turno del enemigo, una línea roja une a los dos.
class RouletteDrum extends Node2D:
	var shooter: Node2D = null
	var enemy: Node2D = null
	var step: int = -1          # recámara del turno actual (0..5)
	var aim_self: bool = true
	var fired: bool = false     # ha salido la bala
	var _t: float = 0.0
	var _spin: float = 0.0
	var _shake: float = 0.0

	func _ready() -> void:
		top_level = true
		z_index = 20

	func set_step(i: int, at_self: bool) -> void:
		step = i
		aim_self = at_self
		_spin = 1.0
		queue_redraw()

	func bang() -> void:
		fired = true
		_shake = 1.0
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		_spin = maxf(0.0, _spin - delta * 5.0)
		_shake = maxf(0.0, _shake - delta * 3.0)
		if shooter == null or not is_instance_valid(shooter):
			queue_free()
			return
		global_position = shooter.global_position + Vector2(0, -shooter.overlay_top() - 40.0)
		queue_redraw()

	func _draw() -> void:
		var off := Vector2(randf_range(-3, 3), randf_range(-3, 3)) * _shake
		# Línea de tiro hacia el enemigo en su turno
		if not aim_self and enemy != null and is_instance_valid(enemy):
			var to := to_local(enemy.global_position)
			var col := Color(1.0, 0.25, 0.2, 0.85 if fired else 0.35 + 0.25 * sin(_t * 30.0))
			draw_dashed_line(off, to, col, 2.0 if not fired else 4.0, 9.0)
		# Tambor
		var R := 15.0
		draw_circle(off, R + 3.0, INK)
		draw_circle(off, R + 1.0, Color(0.42, 0.44, 0.48))
		draw_circle(off, R - 4.0, Color(0.33, 0.35, 0.38))
		var rot := -PI * 0.5 - _spin * 1.05
		for i in 6:
			var a := rot + TAU * float(i - maxi(step, 0)) / 6.0
			var c := off + Vector2.RIGHT.rotated(a) * (R - 5.0)
			var cur := i == step
			var fill := Color(0.12, 0.12, 0.13)
			if cur:
				fill = Color(1.0, 0.85, 0.3) if not fired else Color(1.0, 0.3, 0.15)
			elif i < step:
				fill = Color(0.24, 0.25, 0.27)
			draw_circle(c, 4.4, INK)
			draw_circle(c, 3.3, fill)
		draw_circle(off, 2.5, INK)
		# A quién apunta: cara (él) o diana (enemigo), a la derecha del tambor
		var tag := off + Vector2(R + 13.0, 0)
		draw_circle(tag, 9.0, INK)
		if aim_self:
			draw_circle(tag, 7.5, Color(0.95, 0.8, 0.6))
			draw_circle(tag + Vector2(-2.5, -1.5), 1.2, INK)
			draw_circle(tag + Vector2(2.5, -1.5), 1.2, INK)
			draw_arc(tag + Vector2(0, 3.5), 2.5, PI, TAU, 8, INK, 1.2)
		else:
			draw_circle(tag, 7.5, Color(0.95, 0.95, 0.95))
			draw_circle(tag, 5.0, Color(0.9, 0.2, 0.15))
			draw_circle(tag, 2.5, Color(0.95, 0.95, 0.95))
		if fired:
			var k := 1.0 - _shake
			draw_arc(off, R + 6.0 + 18.0 * k, 0.0, TAU, 24, Color(1.0, 0.8, 0.3, 1.0 - k), 3.0)


# ================================================================ Cadena de pólvora

## Mecha encendida sobre un cuerpo: chisporrotea y late cada vez más rápido hasta explotar.
class Fuse extends Node2D:
	var life: float = 0.6
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 7

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / maxf(life, 0.01)
		var pulse := 0.5 + 0.5 * sin(_t * (14.0 + 40.0 * k))
		draw_circle(Vector2.ZERO, 10.0 + 10.0 * k, Color(1.0, 0.45, 0.1, 0.15 + 0.3 * pulse))
		draw_circle(Vector2.ZERO, 4.0 + 3.0 * pulse, Color(1.0, 0.85, 0.35, 0.9))
		for i in 4:
			var a := randf() * TAU
			var l := randf_range(5.0, 12.0)
			draw_line(Vector2.ZERO, Vector2.RIGHT.rotated(a) * l, Color(1.0, 0.9, 0.5, 0.9), 1.5)


static func fuse(parent: Node, pos: Vector2, life: float) -> void:
	if parent == null:
		return
	var f := Fuse.new()
	f.life = life
	parent.add_child(f)
	f.global_position = pos


# ================================================================ Te llevas parte de mí

## Orbe verde que vuela del caído al aliado y le cura al llegar.
class HealOrb extends Node2D:
	var target: Node2D = null
	var amount: float = 0.0
	var _from: Vector2
	var _t: float = 0.0
	var _dur: float = 0.55
	var _bend: float = 0.0

	func _ready() -> void:
		z_index = 9
		_from = global_position
		_bend = randf_range(-40.0, 40.0)

	func _process(delta: float) -> void:
		_t += delta
		if target == null or not is_instance_valid(target) or target.is_dead:
			queue_free()
			return
		var k := clampf(_t / _dur, 0.0, 1.0)
		var to := target.global_position
		var mid := (_from + to) * 0.5 + Vector2(0, -60.0) + Vector2(_bend, 0)
		global_position = _from.lerp(mid, k).lerp(mid.lerp(to, k), k)
		queue_redraw()
		if k >= 1.0:
			target.heal(amount)
			CombatFX.flash(get_parent(), to, Color(0.4, 1.0, 0.5, 0.5), 20.0, 0.3)
			queue_free()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 9.0, Color(0.4, 1.0, 0.5, 0.25))
		draw_circle(Vector2.ZERO, 5.0, INK)
		draw_circle(Vector2.ZERO, 3.8, Color(0.5, 1.0, 0.55))


static func heal_orb(parent: Node, from: Vector2, target: Node2D, amount: float) -> void:
	if parent == null:
		return
	var o := HealOrb.new()
	o.target = target
	o.amount = amount
	parent.add_child(o)
	o.global_position = from


# ================================================================ Cable trampa

## Cable tendido entre dos estacas, cruzando el carril. El primer enemigo que lo cruza cae al suelo.
class Tripwire extends Node2D:
	var team: int = 0
	var owner_troop: Node = null
	var a: Vector2 = Vector2(0, -40)
	var b: Vector2 = Vector2(0, 40)
	var stun: float = 1.5
	var downed: float = 4.0
	var lethal: float = 0.08
	var visible_to_player: bool = true
	var slow: float = 0.0      # rango III del Saboteador: además frena
	var slow_time: float = 2.0
	var _snapped: float = -1.0
	var _armed: float = 0.0

	func _ready() -> void:
		z_index = FxArt.GROUND_Z
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		visible = visible_to_player
		add_to_group("tripwires")

	func _physics_process(delta: float) -> void:
		if _snapped >= 0.0:
			_snapped += delta
			queue_redraw()
			if _snapped > 0.6:
				queue_free()
			return
		_armed += delta
		if _armed < 0.5:
			return
		for t in TroopRegistry.troops(get_tree()):
			if not is_instance_valid(t) or t.is_dead or not ("team" in t) or t.team == team or t.has_meta("summon"):
				continue
			var lp := to_local(t.global_position + Vector2(0, DeploymentGrid.FOOT_OFFSET))
			var q := Geometry2D.get_closest_point_to_segment(lp, a, b)
			if lp.distance_to(q) <= 9.0:
				_trip(t)
				return

	func _trip(t: Node) -> void:
		_snapped = 0.0
		visible = true
		t.knockdown(stun, downed, lethal)
		if slow > 0.0:
			t.add_buff("trampa_freno", "move_speed", -slow, slow_time)
		t.show_text("🧵 ¡Al suelo!", Color(1.0, 0.85, 0.5), 12, -4.0)
		CombatFX.flash(get_parent(), t.global_position + Vector2(0, DeploymentGrid.FOOT_OFFSET), Color(1, 0.9, 0.6, 0.6), 18.0, 0.25)

	func _draw() -> void:
		for p in [a, b]:
			FxArt.stamp(self, "estaca", p + Vector2(0, -3), 14.0)
		if _snapped < 0.0:
			draw_line(a + Vector2(0, -5), b + Vector2(0, -5), FxArt.INK, 2.2, true)
			draw_line(a + Vector2(0, -5), b + Vector2(0, -5), Color("eef4f8"), 0.9, true)
		else:
			var k := clampf(_snapped / 0.3, 0.0, 1.0)
			var m := (a + b) * 0.5
			draw_line(a + Vector2(0, -4), a.lerp(m, 1.0 - k) + Vector2(6, 6) * k, Color(0.85, 0.85, 0.8, 1.0 - k * 0.5), 1.5)
			draw_line(b + Vector2(0, -4), b.lerp(m, 1.0 - k) + Vector2(-6, 6) * k, Color(0.85, 0.85, 0.8, 1.0 - k * 0.5), 1.5)


# ================================================================ Granadas especiales

## Granada cegadora: destello blanco por delante de todos y una estrella que se encoge, sin fuego.
class Flashbang extends Node2D:
	const LIFE := 0.5
	var radius: float = 80.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 3
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _process(delta: float) -> void:
		_t += delta
		if _t > LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / LIFE
		var out := 1.0 - pow(1.0 - k, 3.0)
		var glow := pow(1.0 - k, 2.0)
		FxArt.stamp(self, "brillo", Vector2.ZERO, radius * (2.2 + 0.4 * out), Color(1.0, 1.0, 0.92, glow))
		FxArt.stamp(self, "brillo", Vector2.ZERO, radius * 1.3, Color(1.0, 1.0, 0.95, glow))
		var list := []
		for i in 6:
			var dir := Vector2.from_angle(TAU * i / 6.0 + 0.2)
			list.append([dir * radius * (0.25 + 0.6 * out), radius * (0.05 if i % 2 else 0.035) * (1.0 - k), Color("fffdf0")])
		FxArt.puffs(self, list, 1.2)
		var size := radius * 1.15 * (1.0 - smoothstep(0.05, 0.6, k))
		for i in 2:
			draw_set_transform(Vector2.ZERO, k * 0.5 + PI * 0.25 * (1 - i))
			FxArt.stamp(self, "chispa", Vector2.ZERO, size * (1.0 if i else 0.72))
		draw_set_transform(Vector2.ZERO)


## Nube de gas: una base difuminada que marca la zona y volutas que brotan, suben y se encogen.
class GasCloud extends Node2D:
	const EDGE := Color("4f7a2c")
	const GREENS := ["b5dc5e", "cfee7c", "93c44a"]
	var radius: float = 75.0
	var life: float = 3.0
	var _t: float = 0.0
	var _base: Array = []
	var _wisps: Array = []

	func _ready() -> void:
		z_index = -1
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var rng := RandomNumberGenerator.new() # azar propio: no altera el del combate
		rng.randomize()
		for i in 7:
			_base.append([Vector2.from_angle(TAU * i / 6.0) * radius * (0.0 if i == 6 else 0.5), rng.randf() * TAU])
		for i in 16:
			_wisps.append([Vector2.from_angle(TAU * i / 16.0 + rng.randf_range(-0.15, 0.15)) * radius * rng.randf_range(0.25, 0.85),
					rng.randf_range(0.09, 0.17) * radius, rng.randf(), Color(GREENS[i % 3])])

	func _process(delta: float) -> void:
		_t += delta
		if _t > life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var grow := 1.0 - pow(1.0 - clampf(_t / 0.4, 0.0, 1.0), 3.0)
		var fade := clampf((life - _t) / 0.8, 0.0, 1.0)
		for b in _base:
			var sway := Vector2(sin(_t * 1.3 + b[1]), cos(_t * 1.1 + b[1])) * 4.0
			FxArt.stamp(self, "brillo", (b[0] + sway) * grow, radius * 1.35 * grow, Color(0.55, 0.80, 0.16, 0.62 * fade))
		var list := []
		for w in _wisps:
			var u := fposmod(_t * 0.55 + w[2], 1.0)
			list.append([w[0] * grow + Vector2(3.0 * sin(u * 6.0 + w[2] * 9.0), 6.0 - 22.0 * u), w[1] * sin(PI * u) * grow * fade, w[3]])
		FxArt.puffs(self, list, 1.3, EDGE)


# ================================================================ Infiltrado

## Aviso en el suelo de por dónde va a aparecer: sombra que se abre y anillo de humo.
class EntryMark extends Node2D:
	var life := 0.5
	var _t := 0.0

	func _ready() -> void:
		z_index = FxArt.GROUND_Z
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _process(delta: float) -> void:
		_t += delta
		if _t > life + 0.15:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf(_t / life, 0.0, 1.0)
		var fade := 1.0 - clampf((_t - life) / 0.15, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 34.0 * k, Color(0.14, 0.09, 0.2, 0.5 * fade), true, -1.0, true)
		draw_arc(Vector2.ZERO, 40.0 - 6.0 * k, 0.0, TAU, 40, Color(FxArt.INK, 0.8 * fade), 7.0, true)
		draw_arc(Vector2.ZERO, 40.0 - 6.0 * k, 0.0, TAU, 40, Color(0.8, 0.6, 1.0, fade), 3.5, true)
		draw_set_transform(Vector2.ZERO)
		var list := []
		for i in 6:
			var u := fposmod(_t * 1.6 + i * 0.37, 1.0)
			list.append([Vector2(cos(TAU * i / 6.0) * 32.0, sin(TAU * i / 6.0) * 13.0 - 16.0 * u), 7.5 * sin(PI * u) * fade, Color("cbbfe0")])
		FxArt.puffs(self, list, 1.4)


## Bocanada de humo de dibujos que se abre y se deshace.
class Smoke extends Node2D:
	const LIFE := 0.55
	var radius := 28.0
	var _t := 0.0

	func _ready() -> void:
		z_index = 5
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _process(delta: float) -> void:
		_t += delta
		if _t > LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / LIFE
		var out := 1.0 - pow(1.0 - k, 3.0)
		var list := []
		for i in 7:
			var dir := Vector2.from_angle(TAU * i / 6.0 + 0.4) if i < 6 else Vector2.ZERO
			list.append([dir * radius * (0.25 + 0.65 * out) * Vector2(1.0, 0.7) - Vector2(0, 14.0 * k), radius * (0.42 if i % 2 else 0.5) * (1.0 - k * k), Color("e6dff0") if i % 2 else Color("c9c0d8")])
		FxArt.puffs(self, list, 1.6)


static func smoke(parent: Node, pos: Vector2, radius: float) -> void:
	if parent == null:
		return
	var s := Smoke.new()
	s.radius = radius
	parent.add_child(s)
	s.global_position = pos


static func blast(parent: Node, pos: Vector2, radius: float, style: String) -> void:
	if parent == null:
		return
	match style:
		"flash":
			var f := Flashbang.new()
			f.radius = radius
			parent.add_child(f)
			f.global_position = pos
		"gas":
			var g := GasCloud.new()
			g.radius = radius
			parent.add_child(g)
			g.global_position = pos
		_:
			CombatFX.explosion(parent, pos, radius)
