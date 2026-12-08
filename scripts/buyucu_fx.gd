class_name BuyucuFx
extends RefCounted

const DIR := "res://assets/fx/buyucu/"
const SHEETS := {
	"q_back_0": 21, "q_front_0": 21, "q_back_1": 21, "q_front_1": 21,
	"lanet_eye": 16, "lanet_el": 8, "lanet_cast": 3, "lanet_burst": 7, "lanet_brand": 12,
	"hortum_loop": 28, "hortum_in": 6, "hortum_out": 12, "hortum_hit": 4, "hortum_el": 12, "hortum_dogus": 8, "hortum_inis": 5,
	"buz_el": 10, "buz_salma": 7, "buz_avuc": 6,
	"surge_wave": 6, "surge_muzzle": 2, "surge_hit": 7,
	"r_hand_flame": 12, "r_hand_draw": 15, "r_hand_bolt": 8,
	"meteor_fall": 4, "meteor_warn": 7, "meteor_burst": 10, "meteor_ring": 4, "meteor_crater": 20,
	"patlama_front": 12, "patlama_ground": 12,
}
const PX := 0.903
const ARC: Array[Color] = [Color8(30, 12, 54), Color8(74, 34, 136), Color8(130, 80, 214), Color8(192, 152, 255), Color8(246, 234, 255)]
const HEX: Array[Color] = [Color8(46, 10, 50), Color8(112, 28, 124), Color8(182, 64, 200), Color8(236, 140, 240), Color8(255, 230, 250)]
const SURGE_TRAIL_LEN := 16.0
const SURGE_TRAIL_WIDTH := 3.0
const SURGE_FPS := 15.0
const CadiMathScript := preload("res://scripts/cadi_math.gd")
const ElaraFxScript := preload("res://scripts/elara_fx.gd")

static var _tex_cache: Dictionary = {}


static func tex(sheet: String) -> Texture2D:
	if not _tex_cache.has(sheet):
		_tex_cache[sheet] = load(DIR + sheet + ".png")
	return _tex_cache[sheet]


class Sheet extends Sprite2D:
	var fps := 15.0
	var _seq: Array = []
	var _loop := false
	var _frame := 0
	var _t := 0.0
	var _delay := 0.0

	func setup(seq: Array, p_fps: float, start_frame: int = 0, delay: float = 0.0) -> Sheet:
		fps = p_fps
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_seq = seq.duplicate()
		_delay = delay
		visible = delay <= 0.0
		_next()
		if _loop and start_frame > 0:
			_frame = start_frame % hframes
			frame = _frame
		return self

	func _next() -> bool:
		if _seq.is_empty():
			queue_free()
			return false
		var s: Array = _seq.pop_front()
		var n: String = str(s[0])
		_loop = bool(s[1])
		texture = BuyucuFx.tex(n)
		hframes = int(BuyucuFx.SHEETS[n])
		frame = 0
		_frame = 0
		return true

	func finish(out_sheet: String) -> void:
		_seq = [[out_sheet, false]]
		_next()

	func _process(delta: float) -> void:
		if _delay > 0.0:
			_delay -= delta
			if _delay > 0.0:
				return
			visible = true
			_t = 0.0
		_t += delta
		var step: float = 1.0 / fps
		while _t >= step:
			_t -= step
			_frame += 1
			if _frame >= hframes:
				if _loop:
					_frame = 0
				elif not _next():
					return
				else:
					continue
			frame = _frame


static func char_layer(host: Node2D, p: Node, sheet: String, z: int, fps: float, flip: bool = false, loop: bool = false) -> Sheet:
	var s := Sheet.new()
	s.z_index = z
	s.centered = true
	var anim: Node2D = p.get("anim") as Node2D if p != null else null
	if anim != null:
		s.position = anim.position
		if anim is AnimatedSprite2D:
			s.offset = (anim as AnimatedSprite2D).offset
		s.scale = _base_scale(p, anim)
	else:
		s.scale = Vector2.ONE * PX / 0.5
	s.flip_h = flip
	host.add_child(s)
	return s.setup([[sheet, loop]], fps)


const AddShader: Shader = preload("res://shaders/toplamali.gdshader")
static var _add_mat: ShaderMaterial = null


static func add_material() -> ShaderMaterial:
	if _add_mat == null:
		_add_mat = ShaderMaterial.new()
		_add_mat.shader = AddShader
	return _add_mat


static func spawn_world(tree: SceneTree, sheet: String, pos: Vector2, z: int, fps: float, size: float = 1.0) -> Sheet:
	if tree == null or tree.current_scene == null:
		return null
	var s := Sheet.new()
	s.z_index = z
	s.centered = true
	s.scale = Vector2.ONE * PX * size
	tree.current_scene.add_child(s)
	s.global_position = pos
	return s.setup([[sheet, false]], fps)


static func facing_left(p: Node) -> bool:
	return p != null and CadiMathScript.facing_of(p) == "left"


static func _base_scale(p: Node, anim: Node2D) -> Vector2:
	for key in ["char_base_anim_scale", "_base_anim_scale"]:
		var v: Variant = p.get(key)
		if v is Vector2:
			return (v as Vector2).abs()
	return anim.scale.abs()


static func style_surge_projectile(proj: Node2D) -> void:
	if proj == null or not proj.is_inside_tree():
		return
	spawn_world(proj.get_tree(), "surge_muzzle", proj.global_position, 5, SURGE_FPS)
	var tr := ElaraFxScript.Trail.new()
	tr.pal = ARC
	tr.len_px = SURGE_TRAIL_LEN
	tr.width_px = SURGE_TRAIL_WIDTH
	proj.add_child(tr)
	proj.set_meta("buyucu_surge", true)


static func surge_impact(proj: Node2D) -> void:
	if proj == null or not proj.has_meta("buyucu_surge"):
		return
	proj.remove_meta("buyucu_surge")
	spawn_world(proj.get_tree(), "surge_hit", proj.global_position, 46, SURGE_FPS)
