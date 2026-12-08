extends Node2D


const HaloShader := preload("res://shaders/oakley_yaprak_halkasi.gdshader")

const FOOT_Y := 20.0
const R: Array[float] = [10.0, 14.0, 19.0]
const POOL: Array[float] = [10.0, 14.0, 19.0]
const H: Array[float] = [6.0, 9.0, 12.0]
const N_LEAF: Array[int] = [2, 4, 6]
const MAX_LEAVES := 6
const SPEED: Array[float] = [1.3, 1.5, 1.7]
const TRANS := 0.6
const FLING := 8.0
const BIRTH := 0.45
const LEAF_PAL := {"o": Color8(26, 59, 41), "1": Color8(64, 112, 48), "2": Color8(122, 162, 61), "3": Color8(168, 204, 92)}
const LEAF_ROWS: Array[String] = [
	"....ooo",
	"..oo33o",
	".o3332o",
	"o22221o",
	"o2211o.",
	"o11oo..",
	".oo....",
]
const QUAD_ORIGIN := Vector2(-32.0, -24.0)
const QUAD_SIZE := Vector2(64.0, 56.0)
enum { LAYER_GROUND, LAYER_BACK, LAYER_FRONT }
const LAYER_NAMES: Array[String] = ["FxGround", "FxBack", "FxFront"]
const GROUND_HALF_W := 22.0
const GROUND_HEIGHT := 22.0
const GROUND_FOOT := FOOT_Y - 1.0 + 10.0 + 1.0

static var _leaf_tex: Texture2D = null
static var _layer_tex: Array[Texture2D] = []

var flower: Node2D = null


static func state(t: float, phase: float, s_from: int, s_to: int, grow_age: float) -> Array:
	return [t, phase, s_from, s_to, clampf(grow_age / TRANS, 0.0, 1.0), _ease_out(t / BIRTH)]


static func _ease_out(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 3.0)


static func _ease_back(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	var c: float = 1.9
	return 1.0 + (c + 1.0) * pow(k - 1.0, 3.0) + c * pow(k - 1.0, 2.0)


static func _lerp_stage(vals: Array[float], s_from: int, s_to: int, f: float) -> float:
	return vals[s_from] + (vals[s_to] - vals[s_from]) * f


static func _band(a: float) -> float:
	return clampf(floorf(a * 5.0 + 0.5) / 5.0, 0.0, 1.0)


static func orbit_radius(st: Array) -> float:
	var k: float = st[4]
	var r: float = _lerp_stage(R, st[2], st[3], _ease_back(k))
	if k < 1.0:
		r += sin(k * PI) * FLING
	return r


static func orbit_height(st: Array) -> float:
	return _lerp_stage(H, st[2], st[3], _ease_out(st[4]))


static func _slot_angle(idx: int, s_from: int, s_to: int, k: float) -> float:
	var n_to: int = N_LEAF[s_to]
	var n_from: int = N_LEAF[s_from]
	var a_to: float = TAU * float(idx) / float(n_to)
	if idx >= n_from or n_from == n_to:
		return a_to
	return lerpf(TAU * float(idx) / float(n_from), a_to, _ease_out(k))


static func leaf_pos(st: Array, idx: int, r: float = -1.0, h: float = -1.0) -> Vector4:
	if r < 0.0:
		r = orbit_radius(st)
	if h < 0.0:
		h = orbit_height(st)
	var ang: float = float(st[1]) + _slot_angle(idx, st[2], st[3], st[4])
	var bob: float = sin(float(st[0]) * 2.4 + float(idx)) * 1.2
	var gy: float = FOOT_Y - 1.0 + sin(ang) * r * 0.45
	return Vector4(cos(ang) * r, gy, gy - h + bob, ang)


static func leaf_alpha(st: Array, idx: int) -> float:
	var a: float = st[5]
	if idx >= N_LEAF[st[2]] and st[4] < 1.0:
		a *= _ease_out(float(st[4]) * 1.5)
	return a


static func leaf_texture() -> Texture2D:
	if _leaf_tex == null:
		var w: int = 0
		for row in LEAF_ROWS:
			w = maxi(w, row.length())
		var img := Image.create(w, LEAF_ROWS.size(), false, Image.FORMAT_RGBA8)
		for y in LEAF_ROWS.size():
			var row: String = LEAF_ROWS[y]
			for x in row.length():
				if LEAF_PAL.has(row[x]):
					img.set_pixel(x, y, LEAF_PAL[row[x]])
		_leaf_tex = ImageTexture.create_from_image(img)
	return _leaf_tex


static func _layer_texture(layer: int) -> Texture2D:
	if _layer_tex.is_empty():
		for l in 3:
			var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			img.set_pixel(0, 0, Color(float(l) * 0.5, 0.0, 0.0, 1.0))
			_layer_tex.append(ImageTexture.create_from_image(img))
	return _layer_tex[layer]


static func make_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HaloShader
	m.set_shader_parameter("leaf_tex", leaf_texture())
	m.set_shader_parameter("origin", QUAD_ORIGIN)
	m.set_shader_parameter("size", QUAD_SIZE)
	return m


static func make_quad(mat: ShaderMaterial, layer: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = LAYER_NAMES[layer]
	s.texture = _layer_texture(layer)
	s.centered = false
	s.position = QUAD_ORIGIN
	s.scale = QUAD_SIZE
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.material = mat
	return s


static func update_material(mat: ShaderMaterial, st: Array) -> void:
	var r: float = orbit_radius(st)
	var h: float = orbit_height(st)
	var n: int = N_LEAF[st[3]]
	var leaf_a := PackedVector4Array()
	var leaf_b := PackedVector4Array()
	leaf_a.resize(MAX_LEAVES)
	leaf_b.resize(MAX_LEAVES)
	for idx in n:
		var p: Vector4 = leaf_pos(st, idx, r, h)
		leaf_a[idx] = Vector4(p.x, p.z, p.w, leaf_alpha(st, idx))
		leaf_b[idx] = Vector4(p.y, p.z - sin(p.w) * r * 0.45, 0.0, 0.0)
	var k: float = st[4]
	var pool: float = round(_lerp_stage(POOL, st[2], st[3], _ease_back(k)) * 2.0) * 0.5
	var spark: float = _band((1.0 - k * 2.0) * float(st[5])) if k < 0.5 else 0.0
	mat.set_shader_parameter("leaf_a", leaf_a)
	mat.set_shader_parameter("leaf_b", leaf_b)
	mat.set_shader_parameter("p0", Vector4(r, pool, st[5], 0.0))
	mat.set_shader_parameter("p1", Vector4(float(n), float(N_LEAF[st[2]]), spark, 0.0))
