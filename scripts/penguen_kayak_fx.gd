extends Node2D


const GroundSlotScript := preload("res://scripts/ground_slot.gd")
const SHADER := preload("res://scripts/penguen_kayak.gdshader")
const RENK_YER := preload("res://assets/fx/penguen/renk_yer.png")
const RENK_KAR := preload("res://assets/fx/penguen/renk_kar.png")
const HALKA := preload("res://assets/fx/penguen/halka.png")
const E := [preload("res://assets/fx/penguen/yer_e.png"), 4, Vector2(-13, -28), preload("res://assets/fx/penguen/kar_e.png"), 4, Vector2(4, -33)]
const SE := [preload("res://assets/fx/penguen/yer_se.png"), 8, Vector2(-29, -19), preload("res://assets/fx/penguen/kar_se.png"), 7, Vector2(-1, -13)]
const S := [preload("res://assets/fx/penguen/yer_s.png"), 14, Vector2(-34, -10), preload("res://assets/fx/penguen/kar_s.png"), 15, Vector2(-19, 1)]
const NE := [preload("res://assets/fx/penguen/yer_ne.png"), 8, Vector2(-23, -141), preload("res://assets/fx/penguen/kar_ne.png"), 8, Vector2(-1, -147)]
const N := [preload("res://assets/fx/penguen/yer_n.png"), 14, Vector2(-32, -194), preload("res://assets/fx/penguen/kar_n.png"), 16, Vector2(-19, -190)]
const SHEETS := [E, SE, S, SE, E, NE, N, NE]
const MIRROR := [false, false, false, true, true, true, false, false]

const TEXEL := EntityScale.SIZE
const LENGTH := 192.0
const REACH := LENGTH * TEXEL
const HOP := 0.36
const SLIDE := 0.72
const HOP_PART := 0.1
const FPS := 30.0
const GROUND_FRAMES := 61
const SNOW_FRAMES := 53
const RING_FRAMES := 18
const RING_COLS := 4
const RING_ORIGIN := Vector2(-17, -19)
const MAX_RINGS := 14
const LIFE := 2.04
const TOP_Z := 3
const HEAD_COVER := 5.0
const OPEN := 10000.0

var dir_index: int = 0
var reach: float = LENGTH
var alpha: float = 1.0
var t: float = 0.0

var _ground: Sprite2D = null
var _snow: Sprite2D = null
var _rings: Array = []


static func dir_vector(index: int) -> Vector2:
	return Vector2.from_angle(float(index) * TAU / 8.0)


static func travelled(at: float) -> float:
	if at <= HOP:
		return LENGTH * HOP_PART * pow(clampf(at / HOP, 0.0, 1.0), 1.5)
	var k: float = clampf((at - HOP) / (SLIDE + 0.12), 0.0, 1.0)
	return LENGTH * (HOP_PART + (1.0 - HOP_PART) * (1.0 - pow(1.0 - k, 1.9)))


static func spawn(tree: SceneTree, from: Vector2, index: int, reach_texels: float, a: float = 1.0) -> Node2D:
	var root: Node = tree.current_scene if tree != null else null
	if root == null:
		return null
	var w: Node2D = (load("res://scripts/penguen_kayak_fx.gd") as GDScript).new()
	w.dir_index = posmod(index, 8)
	w.reach = clampf(reach_texels, 0.0, LENGTH)
	w.alpha = a
	root.add_child(w)
	w.global_position = from
	GroundSlotScript.move_after_map(w)
	return w


func _ready() -> void:
	add_to_group("penguen_kayak")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * TEXEL
	var row: Array = SHEETS[dir_index]
	_ground = _sheet(row[0], row[1], GROUND_FRAMES, row[2], RENK_YER)
	_snow = _sheet(row[3], row[4], SNOW_FRAMES, row[5], RENK_KAR)
	_snow.z_index = TOP_Z
	_show()


func _sheet(tex: Texture2D, cols: int, frames: int, origin: Vector2, colors: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = cols
	s.vframes = ceili(float(frames) / float(cols))
	s.centered = false
	s.flip_h = MIRROR[dir_index]
	s.offset = Vector2(-origin.x - float(tex.get_width()) / float(cols), origin.y) if s.flip_h else origin
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("renk", colors)
	m.set_shader_parameter("yon", dir_vector(dir_index))
	m.set_shader_parameter("guc", alpha)
	s.material = m
	add_child(s)
	return s


func ring(world_pos: Vector2) -> void:
	if _rings.size() >= MAX_RINGS:
		return
	var s := Sprite2D.new()
	s.texture = HALKA
	s.hframes = RING_COLS
	s.vframes = ceili(float(RING_FRAMES) / float(RING_COLS))
	s.centered = false
	s.offset = RING_ORIGIN
	s.flip_h = _rings.size() % 2 == 1
	s.position = ((world_pos - global_position) / TEXEL).round()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("renk", RENK_YER)
	m.set_shader_parameter("guc", alpha)
	s.material = m
	add_child(s)
	_rings.append([s, t])


func _process(delta: float) -> void:
	t += delta
	if t >= LIFE:
		queue_free()
		return
	_show()


func _show() -> void:
	var f: int = maxi(0, ceili(t * FPS - 0.001) - 1)
	var cut: float = OPEN if t >= HOP + SLIDE else travelled(t) + HEAD_COVER
	if reach < LENGTH:
		cut = minf(cut, reach + HEAD_COVER)
	_ground.visible = f < GROUND_FRAMES
	if _ground.visible:
		_ground.frame = f
		(_ground.material as ShaderMaterial).set_shader_parameter("kesim", cut)
	_snow.visible = f < SNOW_FRAMES
	if _snow.visible:
		_snow.frame = f
		(_snow.material as ShaderMaterial).set_shader_parameter("kesim", OPEN if reach >= LENGTH else reach + HEAD_COVER)
	for r: Array in _rings:
		var g: int = int((t - float(r[1])) * FPS)
		(r[0] as Sprite2D).visible = g < RING_FRAMES
		if g < RING_FRAMES:
			(r[0] as Sprite2D).frame = g
