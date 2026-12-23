class_name Biome
extends CanvasLayer
## Escenario de combate visto en perspectiva, como la portada: cielo, fondo lejano, suelo y borde cercano.
## Cada mapa hereda de esta clase y solo aporta dibujo y movimiento; nunca toca las reglas.
##  - Se dibuja en coordenadas del campo (1152 × 648). En ventanas más anchas o altas se ve más
##    decorado: hay que pintar todo EXTENT.
##  - `back_svg()` es el fondo opaco (cielo y lejanías). `land_svg()` es el suelo y el decorado fijo, con
##    transparencia por encima del horizonte: entre los dos se mueve lo que añada `build()` en `far`.
##  - Lo que se mueve por delante del suelo (y siempre por detrás de las tropas) va en `near`.
##  - `rng` sale de la semilla de la operación: el mismo mapa cambia de una partida a otra. `turn` vale 0
##    en la primera ronda del mapa y 1 en la segunda: otra hora, otro tiempo, algo que ha cambiado.

const FIELD := Vector2(1152, 648)
const EXTENT := Rect2(-200, -110, 1552, 868)
const HORIZON := 180.0            ## Aquí empieza el suelo
const FLOOR := Rect2(16, 206, 1120, 368) ## Donde se despliega y se combate: sin bultos ni contrastes fuertes
const MAX_TEXTURE := 2560.0
const INK := "#271a20"
const PIECE_SHARP := 2.5          ## Píxeles por unidad de las piezas que se mueven: nítidas también en 1440p

## Los ocho mapas. Se barajan en cada operación y cambian cada ROUNDS_PER_MAP rondas.
const MAPS := ["pradera", "nieve", "desierto", "volcan", "bajamar", "laboratorio", "vacio", "neon"]
const ROUNDS_PER_MAP := 2

var rng := RandomNumberGenerator.new()
var turn := 0
var time := 0.0
var far := Node2D.new()           ## Movimiento por detrás del suelo y del decorado
var near := Node2D.new()          ## Movimiento por delante del suelo
var view := Rect2(Vector2.ZERO, FIELD) ## Parte visible, en coordenadas del campo

var _root := Node2D.new()
var _back := Sprite2D.new()
var _land := Sprite2D.new()
var _sources: Array[String] = []
var _baked := Vector3.ZERO
var _moving: Array[ShaderMaterial] = []


# ================================================================ qué mapa toca

## Identificador del mapa de una ronda. No repite hasta haber enseñado los ocho.
static func map_for(seed_value: int, stage: int) -> String:
	@warning_ignore("integer_division")
	var block := maxi(stage - 1, 0) / ROUNDS_PER_MAP
	@warning_ignore("integer_division")
	var lap := block / MAPS.size()
	var order := _lap_order(seed_value, lap)
	if lap > 0 and order[0] == _lap_order(seed_value, lap - 1)[-1]:
		order.insert(1, order.pop_front()) # el último de la vuelta no cambia
	return order[block % MAPS.size()]


static func _lap_order(seed_value: int, lap: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed_value, lap])
	var order := MAPS.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var kept = order[i]
		order[i] = order[j]
		order[j] = kept
	return order


static func create(id: String, seed_value: int, stage: int) -> Biome:
	var path := "res://Scripts/Battle/Biomes/%s.gd" % id
	var map: Biome = load(path if ResourceLoader.exists(path) else "res://Scripts/Battle/Biomes/pradera.gd").new()
	map.turn = maxi(stage - 1, 0) % ROUNDS_PER_MAP
	@warning_ignore("integer_division")
	map.rng.seed = hash([seed_value, id, maxi(stage - 1, 0) / ROUNDS_PER_MAP])
	return map


# ================================================================ lo que aporta cada mapa

func back_svg() -> String:
	return ""


func land_svg() -> String:
	return ""


## Crea los nodos que se mueven en `far` y `near`.
func build() -> void:
	pass


## Mueve lo creado en `build()`. `time` ya está al día.
func move(_delta: float) -> void:
	pass


## Color de la tiza de la cuadrícula: claro sobre suelos medios, oscuro sobre nieve.
func chalk() -> Color:
	return Color(1.0, 0.97, 0.84)


# ================================================================ montaje

func _ready() -> void:
	layer = -10
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Todo se mueve por fotograma: interpolado con la física, al cargar entraría volando desde la esquina.
	_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_root)
	for node: Node in [_back, far, _land, near]:
		_root.add_child(node)
	for s in [_back, _land]:
		s.centered = false
	_sources = [back_svg(), land_svg()]
	build()
	get_viewport().size_changed.connect(_fit)
	_fit()


func _process(delta: float) -> void:
	time += delta
	for mat in _moving:
		mat.set_shader_parameter("seconds", time)
	move(delta)


func _fit() -> void:
	var screen := get_viewport().get_visible_rect().size
	if screen.x < 2.0 or screen.y < 2.0:
		return
	_root.transform = DeploymentGrid.view_transform(screen) # el mismo encuadre que las tropas
	view = _root.transform.affine_inverse() * Rect2(Vector2.ZERO, screen)
	var zoom := minf(get_viewport().get_screen_transform().get_scale().x * _root.scale.x, MAX_TEXTURE / view.size.x)
	var key := Vector3(view.size.x, view.size.y, zoom)
	if key.is_equal_approx(_baked):
		return
	_baked = key
	for i in 2:
		var sprite: Sprite2D = [_back, _land][i]
		sprite.texture = raster(_sources[i], view, zoom)
		sprite.position = view.position
		sprite.scale = view.size / sprite.texture.get_size() if sprite.texture else Vector2.ONE


## Rasteriza un SVG escrito en coordenadas del campo. `region` es el trozo que se ve.
static func raster(body: String, region: Rect2, zoom: float) -> Texture2D:
	var px := (region.size * zoom).round()
	var img := Image.new()
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="%d" height="%d" viewBox="%.2f %.2f %.2f %.2f">%s</svg>' % [
			px.x, px.y, region.position.x, region.position.y, region.size.x, region.size.y, body]
	if img.load_svg_from_string(svg) != OK or img.is_empty():
		push_error("El paisaje no es un SVG válido")
		return null
	img.fix_alpha_edges()
	return ImageTexture.create_from_image(img)


# ================================================================ herramientas de dibujo

## Cuánto mide algo apoyado en el suelo a la altura `y`: 0,45 junto al horizonte y 1 en la fila más cercana.
static func depth(y: float) -> float:
	return lerpf(0.45, 1.0, clampf((y - HORIZON) / (FLOOR.end.y - HORIZON), 0.0, 1.35))


## `<use>` de un símbolo apoyado en (x, y) con el tamaño que le toca por distancia.
static func stand(id: String, x: float, y: float, k := 1.0, flip := false, extra := "") -> String:
	var s := depth(y) * k
	return '<use xlink:href="#%s" transform="translate(%.1f %.1f) scale(%.3f %.3f)" %s/>' % [id, x, y, -s if flip else s, s, extra]


## Reparte `count` marcas planas por el suelo entre `y0` e `y1`, más juntas y aplastadas a lo lejos.
func strew(ids: Array, count: int, y0 := 196.0, y1 := 640.0, k := 1.0, extra := "") -> String:
	var out := ""
	for i in count:
		var u := (i + rng.randf()) / count
		out += stand(ids[rng.randi() % ids.size()], rng.randf_range(EXTENT.position.x, EXTENT.end.x),
				lerpf(y0, y1, u * u * 0.65 + u * 0.35), k * rng.randf_range(0.8, 1.2), rng.randf() < 0.5, extra)
	return out


## Punto del suelo en perspectiva: `u` va de −1 a 1 (bordes del campo) y `v` de 0 (horizonte) a 1 (borde cercano).
## Para rodadas, vetas, juntas y franjas que fugan todas al mismo sitio.
static func ground(u: float, v: float) -> Vector2:
	var y := lerpf(HORIZON, EXTENT.end.y, v * (0.35 + 0.65 * v))
	return Vector2(FIELD.x * 0.5 + u * 760.0 * lerpf(0.62, 1.12, (y - HORIZON) / (EXTENT.end.y - HORIZON)), y)


## Sombra de apoyo: una elipse pegada a la base y otra más tenue hacia la derecha (la luz viene de arriba a la
## izquierda). Va antes que la pieza. `width` es el ancho de la base ya en el campo.
static func contact(x: float, y: float, width: float, tint := "#302333", alpha := 0.24) -> String:
	var rx := width * 0.5
	return '<g fill="%s" stroke="none"><ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill-opacity="%.2f"/><ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill-opacity="%.2f"/></g>' % [
			tint, x + rx * 0.22, y + 1.0, rx * 1.25, maxf(rx * 0.16, 2.0), alpha * 0.45, x, y, rx, maxf(rx * 0.11, 1.5), alpha]


## Tornillo ranurado (0), remache (1) o botón cosido (2), con su brillo. Para dar señas de juguete.
static func fastener(x: float, y: float, r: float, tint: String, kind := 0) -> String:
	var c := Color(tint)
	var out := '<g stroke-linecap="round"><circle cx="%.1f" cy="%.1f" r="%.1f" fill="#%s" stroke="#%s" stroke-width="%.1f"/><path fill="none" stroke="#%s" stroke-width="%.1f" d="M%.1f %.1fA%.1f %.1f 0 0 1 %.1f %.1f"/>' % [
			x, y, r, c.to_html(false), c.darkened(0.55).to_html(false), r * 0.3, c.lightened(0.45).to_html(false), r * 0.24,
			x - r * 0.62, y + r * 0.05, r * 0.62, r * 0.62, x + r * 0.05, y - r * 0.62]
	var ink := c.darkened(0.55).to_html(false)
	if kind == 0:
		out += '<path stroke="#%s" stroke-width="%.1f" d="M%.1f %.1fL%.1f %.1f"/>' % [ink, r * 0.32, x - r * 0.45, y + r * 0.4, x + r * 0.45, y - r * 0.4]
	elif kind == 2:
		for k in 4:
			out += '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#%s"/>' % [x + r * (0.3 if k % 2 else -0.3), y + r * (0.3 if k > 1 else -0.3), r * 0.16, ink]
	return out + '</g>'


## Tonos de una pieza a partir de su color: [base, sombra, luz]. Sombra fría y luz cálida, como en las figuras.
static func tones(base: String) -> Array[String]:
	var c := Color(base)
	return [base, "#" + c.darkened(0.26).lerp(Color("302345"), 0.12).to_html(false), "#" + c.lightened(0.2).lerp(Color("fff0c0"), 0.12).to_html(false)]


## Acto que se repite: 0 en reposo, sube a 1 en `rise` s, aguanta `hold`, baja en `fall` y descansa hasta completar
## `period`. `offset` retrasa el comienzo. Coordina miradas, sustos y mecanismos sin temporizadores.
func beat(period: float, offset: float, rise: float, hold: float, fall: float) -> float:
	var t := fposmod(time - offset, period)
	return smoothstep(0.0, rise, t) * (1.0 - smoothstep(rise + hold, rise + hold + fall, t))


## Pieza suelta para mover: un SVG con el contorno del juego, rasterizado una sola vez. El dibujo forma parte
## de la clave: dos mapas pueden llamar igual a piezas distintas (la bomba del volcán salía en el desierto).
static func piece(id: String, dims: Vector2, body: String, edge := 7.0) -> Texture2D:
	return FxArt.bake("bioma/%s/%x" % [id, hash([dims, body, edge])], dims, body, edge, minf(PIECE_SHARP, 1400.0 / maxf(dims.x, dims.y)))


static func sprite(tex: Texture2D, at: Vector2, width: float, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = at
	s.scale = Vector2.ONE * width / tex.get_width()
	parent.add_child(s)
	return s


## Muchas motas iguales con una sola llamada de dibujo. Ojo: la textura sale invertida en vertical. `body` es el cuerpo de `void vertex()`: recibe `i`
## (número de mota), `r1` y `r2` (azar 0..1), `seconds`, y debe dejar el centro en `at` y el tamaño en `size`.
func motes(tex: Texture2D, count: int, body: String, parent: Node, color := Color.WHITE) -> MultiMeshInstance2D:
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float seconds;
float rnd(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() {
	float i = float(INSTANCE_ID);
	float r1 = rnd(i + 1.7);
	float r2 = rnd(i * 1.31 + 9.2);
	vec2 at = vec2(0.0);
	float size = 1.0;
	float turn = 0.0;
	float alpha = 1.0;
""" + body + """
	float c = cos(turn);
	float s = sin(turn);
	VERTEX = mat2(vec2(c, s), vec2(-s, c)) * (VERTEX * size) + at;
	COLOR.a *= alpha;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_2D
	batch.mesh = quad
	batch.instance_count = count
	batch.custom_aabb = AABB(Vector3(EXTENT.position.x, EXTENT.position.y, -1), Vector3(EXTENT.size.x, EXTENT.size.y, 2))
	for i in count:
		batch.set_instance_transform_2d(i, Transform2D.IDENTITY)
	var node := MultiMeshInstance2D.new()
	node.multimesh = batch
	node.texture = tex
	node.material = mat
	node.modulate = color
	parent.add_child(node)
	_moving.append(mat)
	return node


## Superficie rectangular con un shader propio (agua, lava, niebla). Recibe el uniform `seconds`.
func surface(rect: Rect2, code: String, parent: Node) -> ColorRect:
	var r := ColorRect.new()
	r.position = rect.position
	r.size = rect.size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	r.material = mat
	parent.add_child(r)
	_moving.append(mat)
	return r
