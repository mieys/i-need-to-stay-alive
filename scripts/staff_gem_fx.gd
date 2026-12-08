extends Node2D


const HALO_SHADER := preload("res://shaders/staff_gem_halo.gdshader")
const CORE_SHADER := preload("res://shaders/staff_gem_core.gdshader")

const TEXEL := 0.903
const Z := 1
const MIN_ALPHA := 0.6
const HALO_RADIUS := 12.5
const FRONT_LIGHT := 0.3
const BASE_POWER := 0.32
const FLARE_POWER := 0.68
const FLARE_PER_MOTE := 0.42
const FLARE_DECAY := 4.2
const TAIL := 4
const TAIL_STEP := 0.035
const TAIL_ALPHA: Array[float] = [1.0, 0.8, 0.5, 0.25]
const MOTE_SQUASH := 0.9

const STYLES := {
	"fire": {"gem": Vector2(25.2, 7.4), "box_x": 19.0, "core": Color8(255, 233, 168), "edge": Color8(255, 138, 42),
		"every": Vector2(0.13, 0.26), "life": Vector2(0.6, 0.85), "swirl": Vector2(1.1, 1.8),
		"mote": [Color8(255, 251, 224), Color8(255, 214, 110), Color8(255, 154, 52), Color8(255, 154, 52)]},
	"ice": {"gem": Vector2(24.7, 7.6), "box_x": 17.0, "core": Color8(242, 255, 255), "edge": Color8(79, 208, 255),
		"every": Vector2(0.16, 0.3), "life": Vector2(0.75, 1.0), "swirl": Vector2(0.35, 0.35),
		"mote": [Color8(255, 255, 255), Color8(200, 246, 255), Color8(127, 220, 255), Color8(127, 220, 255)]},
}
const MOTE_RADIUS := Vector2(11.0, 14.5)

static var _materials: Dictionary = {}
static var _quad: ImageTexture = null

var source: Sprite2D = null
var style: String = "fire"

var _cfg: Dictionary = {}
var _back: Sprite2D = null
var _core: Sprite2D = null
var _front: Sprite2D = null
var _motes: Array[Dictionary] = []
var _next_in: float = 0.0
var _flare: float = 0.0
var _spoke: int = 0


static func create(icon: Sprite2D, new_style: String) -> Node2D:
	var fx: Node2D = (load("res://scripts/staff_gem_fx.gd") as GDScript).new()
	fx.set("source", icon)
	fx.set("style", new_style)
	return fx


static func icon_shown(icon: Sprite2D) -> bool:
	if not icon.is_visible_in_tree():
		return false
	var a: float = icon.self_modulate.a
	var n: Node = icon
	while n != null and n is CanvasItem:
		a *= (n as CanvasItem).modulate.a
		if a < MIN_ALPHA:
			return false
		n = n.get_parent()
	return true


static func _material(kind: String, st: String) -> ShaderMaterial:
	var key: String = kind + st
	if _materials.has(key):
		return _materials[key]
	var cfg: Dictionary = STYLES[st]
	var core: Color = cfg["core"]
	var edge: Color = cfg["edge"]
	var m := ShaderMaterial.new()
	m.shader = HALO_SHADER if kind == "halo" else CORE_SHADER
	m.set_shader_parameter("core_color", Vector3(core.r, core.g, core.b))
	m.set_shader_parameter("edge_color", Vector3(edge.r, edge.g, edge.b))
	if kind == "halo":
		m.set_shader_parameter("radius", HALO_RADIUS)
		m.set_shader_parameter("texel", TEXEL)
	else:
		m.set_shader_parameter("gem_px", cfg["gem"])
		m.set_shader_parameter("box_min", Vector2(float(cfg["box_x"]), 0.0))
		m.set_shader_parameter("ice", st == "ice")
	_materials[key] = m
	return m


static func _quad_texture() -> ImageTexture:
	if _quad == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_quad = ImageTexture.create_from_image(img)
	return _quad


func _ready() -> void:
	_cfg = STYLES[style]
	top_level = true
	global_position = Vector2.ZERO
	z_index = Z
	if not is_instance_valid(source):
		return
	_back = _make_halo("GemHaloBack")
	_back.show_behind_parent = true
	_core = Sprite2D.new()
	_core.name = "GemCore"
	_core.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_core.material = _material("core", style)
	source.add_child(_core)
	_front = _make_halo("GemHaloFront")
	_sync()


func _exit_tree() -> void:
	for s: Sprite2D in [_back, _core, _front]:
		if is_instance_valid(s):
			s.queue_free()


func _make_halo(n: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = n
	s.texture = _quad_texture()
	s.material = _material("halo", style)
	source.add_child(s)
	return s


func gem_in_icon() -> Vector2:
	var p: Vector2 = _cfg["gem"]
	if source.texture != null and source.centered:
		p -= source.texture.get_size() * 0.5
	p += source.offset
	if source.flip_h:
		p.x = -p.x
	if source.flip_v:
		p.y = -p.y
	return p


func gem_global() -> Vector2:
	return source.global_transform * gem_in_icon()


func power() -> float:
	return BASE_POWER + FLARE_POWER * _flare


func mote_count() -> int:
	return _motes.size()


func mote_offset(m: Dictionary, age: float) -> Vector2:
	var u: float = age / float(m["life"])
	var r: float = float(m["r"]) * (1.0 - u * u)
	var a: float = float(m["a"]) + float(m["w"]) * u
	return Vector2(cos(a) * r, sin(a) * r * MOTE_SQUASH)


func _sync() -> void:
	var at: Vector2 = gem_in_icon()
	var gs: float = maxf(0.02, source.global_transform.get_scale().abs().x)
	var quad_scale: Vector2 = Vector2.ONE * (HALO_RADIUS + TEXEL) / gs
	for s: Sprite2D in [_back, _front]:
		s.position = at
		s.scale = quad_scale
	_core.texture = source.texture
	_core.centered = source.centered
	_core.offset = source.offset
	_core.flip_h = source.flip_h
	_core.flip_v = source.flip_v
	var p: float = power() * modulate.a
	_back.self_modulate.a = p
	_core.self_modulate.a = p
	_front.self_modulate.a = p * FRONT_LIGHT


func _spawn() -> void:
	var every: Vector2 = _cfg["every"]
	var life: Vector2 = _cfg["life"]
	var swirl: Vector2 = _cfg["swirl"]
	_next_in = randf_range(every.x, every.y)
	var a: float = randf() * TAU
	var w: float = randf_range(swirl.x, swirl.y)
	if style == "ice":
		_spoke = (_spoke + 5) % 12
		a = float(_spoke) * PI / 6.0 + randf_range(-0.1, 0.1)
	elif randf() < 0.5:
		w = -w
	_motes.append({"a": a, "r": randf_range(MOTE_RADIUS.x, MOTE_RADIUS.y), "t": 0.0, "life": randf_range(life.x, life.y), "w": w})


func _process(delta: float) -> void:
	if not is_instance_valid(source) or source.is_queued_for_deletion():
		queue_free()
		return
	if _core == null or not is_instance_valid(_core):
		return
	if not icon_shown(source):
		if not _motes.is_empty():
			_motes.clear()
			queue_redraw()
		_flare = 0.0
		return
	_flare *= exp(-delta * FLARE_DECAY)
	for i in range(_motes.size() - 1, -1, -1):
		var m: Dictionary = _motes[i]
		m["t"] = float(m["t"]) + delta
		if float(m["t"]) >= float(m["life"]):
			_motes.remove_at(i)
			_flare = minf(1.0, _flare + FLARE_PER_MOTE)
	_next_in -= delta
	if _next_in <= 0.0:
		_spawn()
	_sync()
	queue_redraw()


func _draw() -> void:
	if _motes.is_empty() or not is_instance_valid(source):
		return
	var center: Vector2 = gem_global()
	var cols: Array = _cfg["mote"]
	var px := Vector2(TEXEL, TEXEL)
	for m: Dictionary in _motes:
		for j in range(TAIL - 1, -1, -1):
			var age: float = float(m["t"]) - float(j) * TAIL_STEP
			if age < 0.0:
				continue
			var c: Color = cols[j]
			c.a = minf(1.0, age / float(m["life"]) * 5.0) * TAIL_ALPHA[j]
			draw_rect(Rect2(((center + mote_offset(m, age)) / TEXEL).floor() * TEXEL, px), c)
