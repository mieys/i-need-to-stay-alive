extends Node2D


const GroundSlotScript := preload("res://scripts/ground_slot.gd")
const WET_SHADER := preload("res://shaders/fok_islak.gdshader")
const TEX_E := preload("res://assets/fx/fok/dalga_e.png")
const TEX_SE := preload("res://assets/fx/fok/dalga_se.png")
const TEX_S := preload("res://assets/fx/fok/dalga_s.png")
const TEX_NE := preload("res://assets/fx/fok/dalga_ne.png")
const TEX_N := preload("res://assets/fx/fok/dalga_n.png")
const FOAM_E := preload("res://assets/fx/fok/kopuk_e.png")
const FOAM_SE := preload("res://assets/fx/fok/kopuk_se.png")
const FOAM_S := preload("res://assets/fx/fok/kopuk_s.png")
const TEX_SPLASH := preload("res://assets/fx/fok/sicrama.png")

const TEXEL := EntityScale.SIZE
const LENGTH := 192.0
const REACH := LENGTH * TEXEL
const RUN := 0.95
const FPS := 30.0
const FRAMES := 35
const COLS := 7
const LIFE := 2.15
const WAVE_ALPHA := 0.94
const TOP_Z := 3
const BLOCK_FADE := 0.16
const HIT_DEPTH := 13.0
const HIT_SIDE := 3.0
const SPLASH_ORIGIN := Vector2(-20, -12)
const SHEETS := [
	[TEX_E, Vector2(-26, -34), FOAM_E, Vector2(-11, -30), false],
	[TEX_SE, Vector2(-38, -35), FOAM_SE, Vector2(-33, -30), false],
	[TEX_S, Vector2(-38, -26), FOAM_S, Vector2(-36, -1), false],
	[TEX_SE, Vector2(-38, -35), FOAM_SE, Vector2(-33, -30), true],
	[TEX_E, Vector2(-26, -34), FOAM_E, Vector2(-11, -30), true],
	[TEX_NE, Vector2(-37, -27), null, Vector2.ZERO, true],
	[TEX_N, Vector2(-38, -26), null, Vector2.ZERO, false],
	[TEX_NE, Vector2(-37, -27), null, Vector2.ZERO, false],
]

var dir_index: int = 0
var reach: float = LENGTH
var on_step: Callable = Callable()
var t: float = 0.0
var alpha: float = 1.0

var _u: Vector2 = Vector2.RIGHT
var _wave: Sprite2D = null
var _foam: Sprite2D = null
var _splash: Sprite2D = null
var _wet_mat: ShaderMaterial = null
var _blocked_t: float = -1.0


static func dir_vector(index: int) -> Vector2:
	return Vector2.from_angle(float(index) * TAU / 8.0)


static func head_at(time: float) -> float:
	var k: float = clampf(time / (RUN + 0.15), 0.0, 1.0)
	return 10.0 + (LENGTH - 10.0) * (1.0 - pow(1.0 - k, 1.7))


static func half_at(s: float) -> float:
	return 10.0 + 28.0 * pow(clampf(s / LENGTH, 0.0, 1.0), 0.65)


static func spawn(tree: SceneTree, from: Vector2, index: int, reach_texels: float, a: float = 1.0) -> Node2D:
	var root: Node = tree.current_scene if tree != null else null
	if root == null:
		return null
	var w: Node2D = (load("res://scripts/fok_dalga_fx.gd") as GDScript).new()
	w.dir_index = posmod(index, 8)
	w.reach = clampf(reach_texels, 0.0, LENGTH)
	w.alpha = a
	root.add_child(w)
	w.global_position = from
	GroundSlotScript.move_after_map(w)
	return w


func _ready() -> void:
	add_to_group("fok_dalga")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * TEXEL
	modulate.a = alpha
	_u = dir_vector(dir_index)
	_wet_mat = ShaderMaterial.new()
	_wet_mat.shader = WET_SHADER
	_wet_mat.set_shader_parameter("yon", _u)
	_wet_mat.set_shader_parameter("boy", LENGTH)
	material = _wet_mat
	var row: Array = SHEETS[dir_index]
	_wave = _sheet(row[0], row[1], row[4], FRAMES, COLS)
	_wave.modulate.a = WAVE_ALPHA
	if row[2] != null:
		_foam = _sheet(row[2], row[3], row[4], FRAMES, COLS)
		_foam.z_index = TOP_Z
	_splash = _sheet(TEX_SPLASH, SPLASH_ORIGIN, false, 10, 5)
	_splash.position = (_u * 10.0).round()
	_splash.z_index = TOP_Z
	_show()


func _sheet(tex: Texture2D, origin: Vector2, flip: bool, frames: int, cols: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = cols
	s.vframes = ceili(float(frames) / float(cols))
	s.centered = false
	s.flip_h = flip
	s.offset = Vector2(-origin.x - float(tex.get_width()) / float(cols), origin.y) if flip else origin
	add_child(s)
	return s


func _draw() -> void:
	var a: Vector2 = Vector2.ZERO
	var b: Vector2 = _u * LENGTH
	draw_rect(Rect2(a.min(b) - Vector2(44, 44), (b - a).abs() + Vector2(88, 88)), Color.WHITE)


func _process(delta: float) -> void:
	t += delta
	if t >= LIFE:
		queue_free()
		return
	_show()
	if on_step.is_valid() and t < RUN and _blocked_t < 0.0:
		on_step.call(self)


func head() -> float:
	return minf(head_at(t), reach)


func _show() -> void:
	var s: float = head()
	if _blocked_t < 0.0 and head_at(t) > reach and t < RUN:
		_blocked_t = t
	var a: float = 1.0 if _blocked_t < 0.0 else clampf(1.0 - (t - _blocked_t) / BLOCK_FADE, 0.0, 1.0)
	var f: int = int(t * FPS)
	_wave.visible = f < FRAMES and a > 0.0
	if _wave.visible:
		_wave.frame = f
		_wave.position = (_u * s).round()
		_wave.modulate.a = WAVE_ALPHA * a
	if _foam != null:
		_foam.visible = _wave.visible
		if _foam.visible:
			_foam.frame = f
			_foam.position = _wave.position
			_foam.modulate.a = a
	_splash.visible = f < 10
	if _splash.visible:
		_splash.frame = f
	_wet_mat.set_shader_parameter("sure", t)
	_wet_mat.set_shader_parameter("bas", s - 6.0)


func touches(world_pos: Vector2, body: float = 0.0) -> bool:
	var d: Vector2 = (world_pos - global_position) / TEXEL
	var s: float = head()
	return absf(d.dot(_u) - s) < HIT_DEPTH and absf(d.dot(_u.orthogonal())) < half_at(s) + HIT_SIDE + body / TEXEL
