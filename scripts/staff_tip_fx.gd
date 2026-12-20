extends Node2D


const WeaponTipScript := preload("res://scripts/weapon_tip.gd")
const WeaponTierArtScript := preload("res://scripts/weapon_tier_art.gd")
const StaffGemFx := preload("res://scripts/staff_gem_fx.gd")
const TRAIL_SHADER := preload("res://shaders/particle_trail.gdshader")

const TEXEL := 0.903
const FRAMES := 8
const FX_META := &"staff_tip_fx"
const MAX_TIP_SPEED := 220.0
const MAX_PER_FRAME := 8
const JITTER := 1.2 * TEXEL
const Z := 1

const STYLES := {
	"arc": {"sheet": preload("res://assets/fx/staff_tip/mote_sheet.png"), "cell": 11, "rows": 4, "life": 0.51,
		"base": 10.0, "per_px": 0.33, "vx": Vector2(-5.0, 5.0), "vy": Vector2(-10.0, -3.0)},
	"elec": {"sheet": preload("res://assets/fx/staff_tip/spark_tip_sheet.png"), "cell": 21, "rows": 8, "life": 0.25,
		"base": 7.0, "per_px": 0.25, "vx": Vector2.ZERO, "vy": Vector2.ZERO, "crackle": true},
	"elec_hit": {"sheet": preload("res://assets/fx/staff_tip/spark_hit_sheet.png"), "cell": 29, "rows": 8, "life": 0.36,
		"base": 0.0, "per_px": 0.0, "vx": Vector2.ZERO, "vy": Vector2.ZERO},
	"rainbow": {"sheet": preload("res://assets/fx/staff_tip/prism_sheet.png"), "cell": 5, "rows": 18, "life": 0.5,
		"base": 10.0, "per_px": 0.33, "vx": Vector2(-6.0, 6.0), "vy": Vector2(-4.0, 8.0)},
	"poison": {"drip": true, "life": 0.0, "base": 1.6, "per_px": 0.012},
}
const KEY_STYLE := {"fire_staff": "fire", "buz_asasi": "ice", "arcane": "arc", "lightning_staff": "elec", "gokkusagi": "rainbow",
	"tuftuf": "poison", "yinyang": "kure"}
const PoisonDripFx := preload("res://scripts/poison_drip_fx.gd")
const ShellCasingFx := preload("res://scripts/shell_casing_fx.gd")
const RAINBOW_ROWS_PER_COLOR := 3
const CRACKLE_SHEET := preload("res://assets/fx/staff_tip/crackle_sheet.png")
const CRACKLE_CELL := 17
const CRACKLE_FRAMES := 8
const HIT_RATE := 10.0
const HIT_RX := 8.0
const HIT_RY := 5.5

var source: Sprite2D = null
var forward_deg: float = -45.0
var style: String = "arc"

var _cfg: Dictionary = {}
var _mm: MultiMesh = null
var _mat: ShaderMaterial = null
var _clock: float = 0.0
var _capacity: int = 0
var _next: int = 0
var _spawned: int = 0
var _acc: float = 0.0
var _last_tip: Vector2 = Vector2.ZERO
var _has_last: bool = false
var _last_emit_clock: float = -1.0e9
var _owned_source: bool = false
var _crackle: Sprite2D = null
var _crackle_t: float = 0.0
var _hit_acc: float = 0.0
var _pos := PackedVector2Array()
var _born := PackedFloat32Array()
var _row := PackedInt32Array()


static func detach(icon: Sprite2D) -> void:
	if icon == null or not icon.has_meta(FX_META):
		return
	var old: Object = instance_from_id(int(icon.get_meta(FX_META)))
	icon.remove_meta(FX_META)
	if old is Node2D:
		old.set("source", null)
		(old as Node2D).queue_free()


static func attach(icon: Sprite2D, key: String) -> Node2D:
	if icon == null or not KEY_STYLE.has(key):
		return null
	detach(icon)
	var scene: Node = _scene_root(icon)
	if scene == null:
		return null
	if String(KEY_STYLE[key]) == "kure": ## Mavi Küre parıltısı, madde 1136
		var kure: Node2D = preload("res://scripts/yinyang_kure_fx.gd").create(icon)
		icon.set_meta(FX_META, kure.get_instance_id())
		scene.add_child.call_deferred(kure)
		return kure
	if StaffGemFx.STYLES.has(String(KEY_STYLE[key])):
		var gem: Node2D = StaffGemFx.create(icon, String(KEY_STYLE[key]))
		icon.set_meta(FX_META, gem.get_instance_id())
		scene.add_child.call_deferred(gem)
		return gem
	var fx := Node2D.new()
	fx.set_script(load("res://scripts/staff_tip_fx.gd"))
	fx.set("source", icon)
	fx.set("forward_deg", float(WeaponTierArtScript.FORWARD.get(key, -45.0)))
	fx.set("style", String(KEY_STYLE[key]))
	fx.set("_owned_source", true)
	icon.set_meta(FX_META, fx.get_instance_id())
	scene.add_child.call_deferred(fx)
	return fx


static func make_hit_emitter(near: Node) -> Node2D:
	var scene: Node = _scene_root(near)
	if scene == null:
		return null
	var fx := Node2D.new()
	fx.set_script(load("res://scripts/staff_tip_fx.gd"))
	fx.set("style", "elec_hit")
	scene.add_child.call_deferred(fx)
	return fx


static func _scene_root(n: Node) -> Node:
	var tree: SceneTree = n.get_tree() if n != null and n.is_inside_tree() else Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.current_scene if tree.current_scene != null else tree.root


static func _quad(half: float) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _ready() -> void:
	_cfg = STYLES.get(style, STYLES["arc"])
	top_level = true
	global_position = Vector2.ZERO
	z_index = preload("res://scripts/creature_depth.gd").ABOVE_CREATURES_Z + 1 if style == "elec_hit" else Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if bool(_cfg.get("drip", false)):
		return
	var life: float = float(_cfg["life"])
	var peak: float = float(_cfg["base"]) + float(_cfg["per_px"]) * MAX_TIP_SPEED
	if style == "elec_hit":
		peak = HIT_RATE * 2.0
	_capacity = int(ceil(peak * life * 1.3)) + 8
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_2D
	_mm.use_custom_data = true
	_mm.mesh = _quad(float(_cfg["cell"]) * TEXEL * 0.5)
	_mm.instance_count = _capacity
	_mm.visible_instance_count = 0
	_pos.resize(_capacity)
	_born.resize(_capacity)
	_born.fill(-1.0e9)
	_row.resize(_capacity)
	_mat = ShaderMaterial.new()
	_mat.shader = TRAIL_SHADER
	_mat.set_shader_parameter("life", life)
	_mat.set_shader_parameter("drift", Vector2.ZERO)
	_mat.set_shader_parameter("gravity", 0.0)
	_mat.set_shader_parameter("texel", TEXEL)
	_mat.set_shader_parameter("frames", float(FRAMES))
	_mat.set_shader_parameter("variants", float(_cfg["rows"]))
	var mmi := MultiMeshInstance2D.new()
	mmi.multimesh = _mm
	mmi.texture = _cfg["sheet"]
	mmi.material = _mat
	mmi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(mmi)
	if bool(_cfg.get("crackle", false)):
		_crackle = Sprite2D.new()
		_crackle.texture = CRACKLE_SHEET
		_crackle.hframes = CRACKLE_FRAMES
		_crackle.scale = Vector2.ONE * TEXEL
		_crackle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_crackle.visible = false
		add_child(_crackle)


func _emit(at: Vector2, age0: float, vel: Vector2, row: int) -> void:
	var i: int = _next
	_next = (_next + 1) % _capacity
	_mm.set_instance_transform_2d(i, Transform2D(0.0, at))
	_mm.set_instance_custom_data(i, Color(_clock - age0, float(row), vel.x, vel.y))
	_pos[i] = at
	_born[i] = _clock - age0
	_row[i] = row
	_spawned = mini(_spawned + 1, _capacity)
	_mm.visible_instance_count = _spawned
	_last_emit_clock = _clock


func _rand_vel() -> Vector2:
	var vx: Vector2 = _cfg["vx"]
	var vy: Vector2 = _cfg["vy"]
	return Vector2(randf_range(vx.x, vx.y), randf_range(vy.x, vy.y))


func _process(delta: float) -> void:
	_clock += delta
	if _mat != null:
		_mat.set_shader_parameter("clock", _clock)
	if not _owned_source:
		if _hit_acc < 0.0 and _clock - _last_emit_clock > float(_cfg["life"]) + 0.1:
			queue_free()
		return
	if source == null or not is_instance_valid(source) or source.is_queued_for_deletion():
		_set_crackle(false)
		if _clock - _last_emit_clock > float(_cfg["life"]) + 0.1:
			queue_free()
		return
	var tip: Vector2 = WeaponTipScript.tip_global(source, forward_deg)
	if not StaffGemFx.icon_shown(source):
		_has_last = false
		_acc = 0.0
		_set_crackle(false)
		return
	var speed: float = 0.0
	if _has_last and delta > 0.0:
		speed = minf(MAX_TIP_SPEED, tip.distance_to(_last_tip) / delta)
	_acc += (float(_cfg["base"]) + float(_cfg["per_px"]) * speed) * delta
	var n: int = mini(int(_acc), MAX_PER_FRAME)
	if n > 0 and _mm == null:
		_acc -= float(int(_acc))
		var gy: float = ShellCasingFx.ground_y(_owner_body())
		for k in range(n):
			PoisonDripFx.tip_drop(get_tree(), tip + Vector2(randf_range(-0.6, 0.6), 1.0), gy if gy != 0.0 else tip.y + 60.0)
		_last_emit_clock = _clock
		n = 0
	if n > 0:
		_acc -= float(int(_acc))
		var rows: int = int(_cfg["rows"])
		for k in range(n):
			var f: float = float(k + 1) / float(n)
			var at: Vector2 = (_last_tip.lerp(tip, f) if _has_last else tip) + Vector2(randf_range(-JITTER, JITTER), randf_range(-JITTER, JITTER))
			_emit(at, float(n - 1 - k) / float(n) * delta, _rand_vel(), randi() % rows)
	_last_tip = tip
	_has_last = true
	if _crackle != null:
		_crackle.global_position = tip
		_crackle_t -= delta
		if _crackle_t <= 0.0:
			_crackle_t = randf_range(0.04, 0.08)
			_set_crackle(randf() >= 0.25)
			_crackle.frame = randi() % CRACKLE_FRAMES
			_crackle.flip_h = randf() < 0.5
			_crackle.flip_v = randf() < 0.5


var _owner_cache: Node2D = null


func _owner_body() -> Node2D:
	if is_instance_valid(_owner_cache):
		return _owner_cache
	var n: Node = source
	while n != null:
		if n is CharacterBody2D:
			_owner_cache = n as Node2D
			return _owner_cache
		n = n.get_parent()
	return null


func _set_crackle(on: bool) -> void:
	if _crackle != null:
		_crackle.visible = on


func emit_hit(center: Vector2, delta: float) -> void:
	if _mm == null or _hit_acc < 0.0:
		return
	_hit_acc += HIT_RATE * delta
	while _hit_acc >= 1.0:
		_hit_acc -= 1.0
		var a: float = randf() * TAU
		var at: Vector2 = center + Vector2(cos(a) * HIT_RX, sin(a) * HIT_RY)
		var row: int = int(round(a / (PI / 4.0))) % 8
		_emit(at, 0.0, Vector2.ZERO, row)


func alive_positions() -> PackedVector2Array:
	var out := PackedVector2Array()
	var life: float = float(_cfg.get("life", 0.0))
	for i in _born.size():
		if _clock - _born[i] < life:
			out.append(_pos[i])
	return out


func alive_rows() -> PackedInt32Array:
	var out := PackedInt32Array()
	var life: float = float(_cfg.get("life", 0.0))
	for i in _born.size():
		if _clock - _born[i] < life:
			out.append(_row[i])
	return out


func release() -> void:
	_hit_acc = -1.0
