extends "res://Scripts/Troops/troop.gd"
## Torreta de juguete del Mecánico (rangos 0–II) y su mini tanque (III–IV). Solo la despliega el jugador.
## Hereda de la tropa para que apuntar, disparar y recibir daño sean los de siempre, y está en el grupo
## "troops" para que el enemigo pueda atacarla. Lleva la marca `summon`: no cuenta como baja ni decide el
## combate, y se esconde al ganar. Se apaga cuando cae su dueño. La marca `machine` la deja fuera de las
## curas. No se envenena, no se suprime ni cae en cepos.

const GROUND := SPRITE_HEIGHT * 0.448  # del centro del cuerpo a los pies, como cualquier tropa
const REPAIR_WAIT := 1.5               # s sin recibir daño antes de repararse
const SMOKE_AT := 0.5                  # humea por debajo de esta parte de la vida
const TURN := 7.0
## Por nivel (0 = base): vida (parte de la del dueño), daño, disparos/s, alcance, reparación por segundo,
## armadura y daño al explotar. Es `static var` solo para que balance_sim pueda probar otras cifras.
static var LEVELS := [
	{"health": 0.30, "damage": 2.6, "rate": 1.4, "range": 215.0, "repair": 0.0, "armor": 0.0, "blast": 0.0},
	{"health": 0.40, "damage": 2.6, "rate": 1.4, "range": 215.0, "repair": 0.03, "armor": 0.0, "blast": 0.0},
	{"health": 0.40, "damage": 2.6, "rate": 1.4, "range": 215.0, "repair": 0.03, "armor": 20.0, "blast": 22.0},
	{"health": 0.30, "damage": 2.6, "rate": 1.4, "range": 215.0, "repair": 0.03, "armor": 20.0, "blast": 22.0},
]
const BLAST_RADIUS := 65.0

## Piezas: [tamaño, dibujo]. Miran a la derecha; el cañón gira sobre su extremo izquierdo.
const ART := {
	"tor_base": [Vector2(170, 96), '<path fill="#5b6b3c" d="M58 40L20 82H46L78 52ZM112 40L150 82H124L92 52Z"/><path fill="#7a4a34" d="M10 76H56V90H10ZM114 76H160V90H114Z"/><path fill="#3d4456" d="M70 34H100V84H70Z"/><path stroke="none" fill="#76809c" d="M76 40H84V78H76Z"/><path fill="#6f8f45" d="M42 14H128L120 44H50Z"/><path stroke="none" fill="#a9c96b" d="M50 19H120L118 26H52Z"/><circle cx="85" cy="66" r="7" fill="#ffc440" stroke-width="5"/>'],
	"tor_cupula": [Vector2(120, 100), '<g transform="translate(0 8)"><path fill="#6f8f45" d="M10 78Q8 14 60 12Q112 14 110 78Z"/><path stroke="none" fill="#a9c96b" d="M22 60Q22 26 56 21Q36 34 34 64Z"/><path stroke="none" fill="#4d6733" d="M104 72Q104 40 86 27Q93 48 88 72Z"/><path fill="#ffc440" stroke-width="5" d="M56 36L61 47L73 48L64 56L67 68L56 61L45 68L48 56L39 48L51 47Z"/><path fill="#3d4456" d="M4 74H116V86H4Z"/><path stroke-width="5" d="M60 12V3"/><circle cx="60" cy="1" r="5.5" fill="#f0523d" stroke-width="4"/></g>'],
	"tor_placas": [Vector2(170, 70), '<path fill="#98a5bd" d="M10 14L52 8L62 20V52L48 62L14 58ZM160 14L118 8L108 20V52L122 62L156 58Z"/><path stroke="none" fill="#dce7ee" d="M16 19L50 14L56 22L18 27ZM154 19L120 14L114 22L152 27Z"/><path stroke-width="5" d="M24 36V38M44 34V36M26 50V51M46 50V51M146 36V38M126 34V36M144 50V51M124 50V51"/>'],
	"tor_canon": [Vector2(140, 44), '<path fill="#76809c" d="M8 10H96V34H8Z"/><path stroke="none" fill="#b9c4dc" d="M14 14H92V20H14Z"/><path fill="#3d4456" d="M94 5H132V39H94Z"/><path stroke="none" fill="#76809c" d="M100 10H126V16H100Z"/><path fill="#ffc440" stroke-width="5" d="M36 8H48V36H36Z"/>'],
	"tan_casco": [Vector2(230, 84), '<path fill="#6f8f45" d="M20 34L44 12H176L218 40L208 76H18Z"/><path stroke="none" fill="#a9c96b" d="M50 18H172L186 27H42Z"/><path stroke="none" fill="#4d6733" d="M20 58H212L208 72H20Z"/><path fill="#ffc440" stroke-width="5" d="M186 42H204V54H186Z"/><path stroke-width="5" d="M70 36V56M96 36V56"/><path fill="#f0523d" stroke-width="5" d="M24 40H36V52H24Z"/>'],
	"tan_oruga": [Vector2(236, 78), '<path fill="#3d4456" d="M38 8H198Q230 10 230 39Q230 68 198 70H38Q6 68 6 39Q6 10 38 8Z"/><path stroke-width="5" fill="#595f78" d="M42 19H194Q216 21 216 39Q216 57 194 59H42Q20 57 20 39Q20 21 42 19Z"/>'],
	"tan_rueda": [Vector2(60, 60), '<circle cx="30" cy="30" r="24" fill="#8b9a55"/><path stroke-width="6" d="M30 12V48M12 30H48"/><circle cx="30" cy="30" r="8" fill="#ffc440" stroke-width="5"/>'],
}

var keeper: Node2D = null              # el Mecánico
var grade := 0
var _specs: Dictionary = LEVELS[0]
var _bullet_slow := 0.0
var _angle := 0.0
var _side := 1.0
var _recoil := 0.0
var _roll := 0.0                       # px recorridos: giran ruedas y eslabones
var _smoke_t := 0.0
var _quiet := false


## Su dibujo tiene medidas propias.
func _fit_depth() -> void:
	pass


## Antes de añadirla al árbol.
func prepare(owner_troop: Node2D, level: int, health_share: float, bullet_slow: float) -> void:
	keeper = owner_troop
	grade = clampi(level, 0, LEVELS.size() - 1)
	_specs = LEVELS[grade]
	_bullet_slow = bullet_slow
	team = owner_troop.team
	set_meta("summon", true)
	set_meta("machine", true)
	set_meta("no_snap", true)
	collision_layer = 0 # nadie se atasca contra ella
	collision_mask = 0
	var w := WeaponData.new()
	w.id = "torreta"
	w.display_name = "Cañoncito"
	w.family = WeaponData.Family.AUTOMATICA
	w.damage = _specs.damage
	w.fire_rate = _specs.rate
	w.attack_range = _specs.range
	w.optimal_range = _specs.range * 0.8
	w.accuracy = 0.8
	w.magazine = 0
	w.fire_on_move = true
	w.move_speed_mult = 0.55
	card = TroopCard.new()
	card.unit_name = "Mini tanque" if is_tank() else "Torreta"
	card.is_enemy = owner_troop.card.is_enemy
	card.look_id = owner_troop.card.appearance_id() + 1
	card.base_health = owner_troop.get_max_health() * float(_specs.health) * health_share
	card.base_damage = float(owner_troop.stats.get("damage_mult", 1.0))
	card.weapons.assign([w])
	_side = -owner_troop.back_dir()


func is_tank() -> bool:
	return grade >= 3


func _compute_weapon_stats() -> void:
	super()
	for i in _weapon_stats:
		_weapon_stats[i]["armor"] = float(_specs.armor) / TroopStats.PTS


# ---------------------------------------------------------------- comportamiento

func _physics_process(delta: float) -> void:
	super(delta)
	if is_dead or not is_inside_tree():
		return
	if not is_instance_valid(keeper) or keeper.is_dead:
		_quiet = true
		show_text("🔧 Apagada", Color(0.8, 0.85, 0.95), 11, -4.0)
		die()
		return
	if _specs.repair > 0.0 and since_hit > REPAIR_WAIT and health < get_max_health():
		heal(get_max_health() * float(_specs.repair) * delta, false)
	var aim := 0.0
	if _is_valid_target(target):
		var to: Vector2 = target.global_position - global_position
		if absf(to.x) > 12.0:
			_side = signf(to.x)
		aim = clampf(atan2(to.y, absf(to.x)), -1.0, 0.9)
	_angle = lerp_angle(_angle, aim, minf(1.0, delta * TURN))
	_recoil = maxf(0.0, _recoil - delta * 5.0)
	_roll += velocity.x * _side * delta if absf(velocity.x) > absf(velocity.y) else velocity.length() * delta
	_smoke_t += delta
	queue_redraw()


func _move(vel: Vector2, delta: float) -> void:
	if is_tank():
		super(vel, delta)
		return
	is_moving = false
	velocity = Vector2.ZERO
	still_time += delta


func attack() -> void:
	var before := shots_fired
	super()
	if shots_fired > before:
		_recoil = 1.0
		if _can_play_combat_sfx():
			Audio.sfx_at(&"shot_subfusil", global_position, -7.0)


func _muzzle(_dir: Vector2) -> Vector2:
	return global_position + _pivot() * Vector2(_side, 1.0) + Vector2(_barrel_length() * cos(_angle) * _side, _barrel_length() * sin(_angle))


func on_hit_landed(victim: Node, info: Dictionary, killed: bool) -> void:
	super(victim, info, killed)
	if _bullet_slow > 0.0 and not killed and is_instance_valid(victim) and not info.get("friendly_fire", false):
		victim.add_buff("torreta_freno", "move_speed", -_bullet_slow, 1.0)


func die() -> void:
	if is_dead:
		return
	var parent := _fx_parent()
	var at := global_position + Vector2(0, GROUND * 0.5)
	super()
	SkillFX.smoke(parent, at, 24.0)
	if _quiet or _specs.blast <= 0.0:
		return
	CombatFX.explosion(parent, at, BLAST_RADIUS)
	var hit := float(_specs.blast) * card.base_damage
	for e in CombatFX.enemies_in_radius(get_tree(), global_position, BLAST_RADIUS, team):
		CombatFX.apply_hit(e, {"damage": hit, "lethal": false, "attacker": keeper if is_instance_valid(keeper) and not keeper.is_dead else null})


# Lo que no le afecta a una máquina.
func apply_poison(_amount: float, _duration: float, _nonlethal: bool = false) -> void:
	pass


func apply_suppression(_duration: float, _weaken: float = 0.0) -> bool:
	return false


func root(_t: float) -> void:
	pass


func knockdown(_stun: float, _downed: float, _lethal: float) -> void:
	pass


# ---------------------------------------------------------------- dibujo

func overlay_top() -> float:
	return 30.0


func _apply_sprite() -> void:
	_sprite_height = 44.0 if is_tank() else 36.0 # solo coloca las barras: la figura es más baja que un soldado
	var sprite: Sprite2D = get_node_or_null("Sprite2D")
	if sprite:
		sprite.visible = false
	_layout_overlays()


func _pivot() -> Vector2:
	return Vector2(9.0, GROUND - (48.0 if is_tank() else 39.0))


func _barrel_length() -> float:
	return 40.0 if is_tank() else 35.0


static func _piece(id: String) -> Texture2D:
	return FxArt.bake(id, ART[id][0], ART[id][1])


## Pieza centrada en `at` con `width` de ancho.
func _put(id: String, at: Vector2, width: float) -> void:
	var t := _piece(id)
	var dims := t.get_size() * (width / t.get_width())
	draw_texture_rect(t, Rect2(at - dims * 0.5, dims), false)


func _draw() -> void:
	if is_dead:
		return
	var tank := is_tank()
	GroundShadow.paint(self, Vector2(0, GROUND), Vector2(48.0 if tank else 36.0, 9.0), 0.43)
	var hurt := 1.0 - clampf(health / maxf(1.0, get_max_health()), 0.0, 1.0)
	var shake := Vector2(-2.5 * _recoil, 0.0)
	if tank and is_moving:
		shake.y = sin(_roll * 0.55) * 0.7
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_side, 1.0))
	if tank:
		_tracks()
		_put("tan_casco", Vector2(0, GROUND - 25.0) + shake, 82.0)
	else:
		_put("tor_base", Vector2(0, GROUND - 15.0), 58.0)
	var pivot := _pivot() + shake
	draw_set_transform(Vector2(pivot.x * _side, pivot.y), _angle * _side, Vector2(_side, 1.0))
	var length := _barrel_length()
	_put("tor_canon", Vector2(length * 0.5 - 6.0 * _recoil, 0.0), length)
	if _recoil > 0.72:
		FxArt.stamp(self, "chispa", Vector2(length + 5.0, 0.0), 24.0 * _recoil)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_side, 1.0))
	_put("tor_cupula", pivot + Vector2(-9.0, -3.5), 44.0 if tank else 42.0)
	draw_set_transform(Vector2.ZERO)
	if grade >= 2 and not tank: # placas de blindaje remachadas
		_put("tor_placas", Vector2(0, GROUND - 18.0), 62.0)
	if hurt > SMOKE_AT:
		var list := []
		for i in 4:
			var u := fposmod(_smoke_t * 0.9 + i * 0.25, 1.0)
			list.append([Vector2(-8.0 * _side + 7.0 * sin(u * 5.0 + i), pivot.y - 12.0 - 30.0 * u), (4.0 + 6.0 * u) * sin(PI * minf(1.0, u + 0.15)), Color("6b6474").lerp(Color("a8a1b2"), u)])
		FxArt.puffs(self, list, 1.3)
	_draw_skill_marks(Vector2(0, GROUND))


## Oruga con ruedas que giran y eslabones que corren por arriba y por abajo.
func _tracks() -> void:
	var c := Vector2(0, GROUND - 11.0)
	_put("tan_oruga", c, 84.0)
	for i in 8:
		var x := fposmod(_roll + i * 8.0, 64.0) - 32.0
		draw_line(c + Vector2(-x, -11.5), c + Vector2(-x, -8.5), FxArt.INK, 2.0)
		draw_line(c + Vector2(x, 8.5), c + Vector2(x, 11.5), FxArt.INK, 2.0)
	for x: float in [-26.0, 0.0, 26.0]:
		draw_set_transform(Vector2((c.x + x) * _side, c.y), _roll / 7.0 * _side, Vector2(_side, 1.0))
		_put("tan_rueda", Vector2.ZERO, 17.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_side, 1.0))
