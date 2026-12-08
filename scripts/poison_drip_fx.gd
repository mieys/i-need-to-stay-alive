extends Node2D


const EnemyAbilities := preload("res://scripts/enemy_abilities.gd")
const TEX := preload("res://assets/fx/poison/zehir_damla_a.png")
const NODE_NAME := "PoisonDripFx"
const WORLD_PX := 0.575
const CELL_W := 12
const REGIONS := [Rect2(0, 0, 2, 2), Rect2(12, 0, 2, 3), Rect2(24, 0, 3, 3), Rect2(36, 0, 7, 3), Rect2(48, 0, 11, 5)]
const K_DROP := 0
const K_FAST := 1
const K_BIG := 2
const K_PUDDLE := 3
const K_PUDDLE_BIG := 4
const FAST_VZ := -120.0
const GRAVITY := 300.0
const AIR_Z := 55
const MAX_DROPS := 160
const MAX_PUDDLES := 120
const PUDDLE_LIFE := 0.75
const PUDDLE_LIFE_BIG := 0.9
const FADE_FROM := 0.5
const TRAIL_RATE := 26.0
const TRAIL_BACK := 5.5
const H_START := 56.0
const H_END := 8.0
const H_BLEND := 150.0
const SPLASH_N := 6
const SPLASH_BODY := 10.0
const LEAP_BODY := preload("res://assets/weapons/mermi/kabarcik_govde.png")
const LEAP_BODY_FRAMES := 6
const LEAP_BODY_FPS := 18.0
const LEAP_WPX := 1.0
const HitScene := preload("res://scenes/fx_hit_kabarcik.tscn")
const CloudScene := preload("res://scenes/fx_zehir_bulut.tscn")
const PUFF_TEX := preload("res://assets/fx/poison/kabarcik_puf.png")
const PUFF_CELL := 10
const PUFF_CELLS := 6
const PUFF_RATE := 20.0
const PUFF_BACK := 4.0
const PUFF_LIFE := 0.35
const PUFF_ALPHA := 0.45
const PUFF_RISE := 6.0
const MAX_PUFFS := 160
const LEAP_ARC_K := 0.3
const LEAP_ARC_MIN := 10.0
const LEAP_ARC_MAX := 28.0
const MAX_LEAPS := 24

var _drops: Array = []
var _puddles: Array = []
var _leaps: Array = []
var _puffs: Array = []
var _ground: Node2D = null


class GroundLayer extends Node2D:
	var mgr: Node2D = null

	func _draw() -> void:
		if is_instance_valid(mgr):
			mgr.call("_draw_puddles", self)


static func trail_drop(tree: SceneTree, from: Vector2, dir: Vector2, traveled: float) -> void:
	var m := _mgr(tree)
	if m == null:
		return
	var gy: float = from.y + trail_height(traveled)
	var vy: float = dir.y * 40.0 + randf_range(0.0, 20.0)
	m.call("_add", Vector2(from.x + randf_range(-1.0, 1.0), gy), gy - from.y, -vy, dir.x * 40.0, K_DROP)


static func trail_puff(tree: SceneTree, at: Vector2) -> void:
	var m := _mgr(tree)
	if m == null:
		return
	m.call("_add_puff", at)


static func trail_height(traveled: float) -> float:
	return lerpf(H_START, H_END, clampf(traveled / H_BLEND, 0.0, 1.0))


static func tip_drop(tree: SceneTree, from: Vector2, ground_y: float) -> void:
	var m := _mgr(tree)
	if m == null:
		return
	var gy: float = maxf(ground_y, from.y + 4.0)
	m.call("_add", Vector2(from.x, gy), gy - from.y, -randf_range(5.0, 20.0), randf_range(-4.0, 4.0), K_BIG)


static func splash(tree: SceneTree, origin: Vector2, feet_y: float) -> void:
	var m := _mgr(tree)
	if m == null:
		return
	var o: Vector2 = origin
	if o.y > feet_y - SPLASH_BODY * 0.6:
		o.y = feet_y - SPLASH_BODY
	for i in SPLASH_N:
		var ang: float = -PI * 0.5 + (float(i) - (SPLASH_N - 1) * 0.5) * 0.42 + randf_range(-0.1, 0.1)
		var sp: float = randf_range(45.0, 75.0)
		var gy: float = feet_y + randf_range(-2.0, 3.0)
		m.call("_add", Vector2(o.x, gy), gy - o.y, -sin(ang) * sp, cos(ang) * sp, K_DROP)
	m.call("_add_puddle", Vector2(o.x, feet_y + 1.0), K_PUDDLE_BIG, PUDDLE_LIFE_BIG)


static func leap(tree: SceneTree, from: Vector2, to: Vector2, dur: float) -> void:
	var m := _mgr(tree)
	if m == null:
		return
	m.call("_add_leap", from, to, maxf(0.05, dur))


static func leap_point(a: Vector2, b: Vector2, arc: float, u: float) -> Vector2:
	var g: Vector2 = a.lerp(b, u)
	return Vector2(g.x, g.y - SPLASH_BODY - arc * 4.0 * u * (1.0 - u))


static func leap_arc(a: Vector2, b: Vector2) -> float:
	return clampf(a.distance_to(b) * LEAP_ARC_K, LEAP_ARC_MIN, LEAP_ARC_MAX)


static func _mgr(tree: SceneTree) -> Node2D:
	if tree == null or tree.current_scene == null:
		return null
	var root: Node = tree.current_scene
	var m: Node = root.get_node_or_null(NODE_NAME)
	if m != null:
		return m as Node2D
	var node: Node2D = (load("res://scripts/poison_drip_fx.gd") as GDScript).new()
	node.name = NODE_NAME
	root.add_child(node)
	node.call("_setup")
	return node


func _setup() -> void:
	z_index = AIR_Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground = GroundLayer.new()
	_ground.name = "PoisonDripGround"
	_ground.mgr = self
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_parent().add_child(_ground)
	EnemyAbilities.place_on_ground(get_tree(), _ground)
	set_process(false)


func _exit_tree() -> void:
	if is_instance_valid(_ground):
		_ground.queue_free()


func _add(g: Vector2, z: float, vz: float, vx: float, k: int) -> void:
	if _drops.size() >= MAX_DROPS:
		_drops.pop_front()
	_drops.append({"g": g, "z": maxf(0.0, z), "vz": vz, "vx": vx, "k": k})
	set_process(true)


func _add_puddle(p: Vector2, k: int, life: float) -> void:
	if _puddles.size() >= MAX_PUDDLES:
		_puddles.pop_front()
	_puddles.append({"p": (p * 2.0).round() * 0.5, "t": 0.0, "life": life, "k": k})
	set_process(true)


func _add_leap(a: Vector2, b: Vector2, dur: float) -> void:
	if _leaps.size() >= MAX_LEAPS:
		_leaps.pop_front()
	_leaps.append({"a": a, "b": b, "t": 0.0, "dur": dur, "arc": leap_arc(a, b), "acc": 0.0})
	_spawn_scene(CloudScene, Vector2(a.x, a.y - SPLASH_BODY))
	set_process(true)


func _add_puff(g: Vector2) -> void:
	if _puffs.size() >= MAX_PUFFS:
		_puffs.pop_front()
	_puffs.append({"g": g, "t": 0.0})
	set_process(true)


func _spawn_scene(ps: PackedScene, at: Vector2) -> void:
	var parent: Node = get_parent()
	if parent == null or ps == null:
		return
	var fx: Node2D = ps.instantiate() as Node2D
	parent.add_child(fx)
	fx.global_position = at


func _process(delta: float) -> void:
	var i: int = 0
	while i < _drops.size():
		var d: Dictionary = _drops[i]
		var vz: float = float(d["vz"]) - GRAVITY * delta
		var z: float = float(d["z"]) + vz * delta
		var g: Vector2 = d["g"]
		g.x += float(d["vx"]) * delta
		if z <= 0.0:
			_drops.remove_at(i)
			_add_puddle(g, K_PUDDLE, PUDDLE_LIFE)
			continue
		d["vz"] = vz
		d["z"] = z
		d["g"] = g
		i += 1
	i = 0
	while i < _leaps.size():
		var l: Dictionary = _leaps[i]
		l["t"] = float(l["t"]) + delta
		if float(l["t"]) >= float(l["dur"]):
			_leaps.remove_at(i)
			var b: Vector2 = l["b"]
			_spawn_scene(HitScene, Vector2(b.x, b.y - SPLASH_BODY))
			continue
		l["acc"] = float(l["acc"]) + PUFF_RATE * delta
		if float(l["acc"]) >= 1.0:
			l["acc"] = float(l["acc"]) - 1.0
			var u: float = clampf(float(l["t"]) / float(l["dur"]), 0.0, 1.0)
			_add_puff(leap_point(l["a"], l["b"], float(l["arc"]), u))
		i += 1
	i = 0
	while i < _puffs.size():
		var pf: Dictionary = _puffs[i]
		pf["t"] = float(pf["t"]) + delta
		if float(pf["t"]) >= PUFF_LIFE:
			_puffs.remove_at(i)
			continue
		i += 1
	i = 0
	while i < _puddles.size():
		var p: Dictionary = _puddles[i]
		p["t"] = float(p["t"]) + delta
		if float(p["t"]) >= float(p["life"]):
			_puddles.remove_at(i)
			continue
		i += 1
	queue_redraw()
	if is_instance_valid(_ground):
		_ground.queue_redraw()
	if _drops.is_empty() and _puddles.is_empty() and _leaps.is_empty() and _puffs.is_empty():
		set_process(false)


func _draw() -> void:
	for d in _drops:
		var k: int = int(d["k"])
		if k == K_DROP and float(d["vz"]) < FAST_VZ:
			k = K_FAST
		var g: Vector2 = d["g"]
		_blit(self, Vector2(g.x, g.y - float(d["z"])), k, 1.0)
	for pf in _puffs:
		var f: float = float(pf["t"]) / PUFF_LIFE
		var a: float = ceilf(PUFF_ALPHA * (1.0 - f) * 12.0 - 0.0001) / 12.0
		if a <= 0.0:
			continue
		var cell: int = clampi(int(f * PUFF_CELLS), 0, PUFF_CELLS - 1)
		var g2: Vector2 = pf["g"]
		var csz: Vector2 = Vector2(PUFF_CELL, PUFF_CELL) * LEAP_WPX
		var tl: Vector2 = ((Vector2(g2.x, g2.y - PUFF_RISE * float(pf["t"])) - csz * 0.5) * 2.0).round() * 0.5
		draw_texture_rect_region(PUFF_TEX, Rect2(tl, csz), Rect2(cell * PUFF_CELL, 0, PUFF_CELL, PUFF_CELL), Color(1, 1, 1, a))
	if _leaps.is_empty():
		return
	var fw: float = LEAP_BODY.get_width() / float(LEAP_BODY_FRAMES)
	var fh: float = LEAP_BODY.get_height()
	var sz: Vector2 = Vector2(fw, fh) * LEAP_WPX
	for l in _leaps:
		var u: float = clampf(float(l["t"]) / float(l["dur"]), 0.0, 1.0)
		var at: Vector2 = leap_point(l["a"], l["b"], float(l["arc"]), u)
		var fi: int = int(float(l["t"]) * LEAP_BODY_FPS) % LEAP_BODY_FRAMES
		draw_texture_rect_region(LEAP_BODY, Rect2(((at - sz * 0.5) * 2.0).round() * 0.5, sz), Rect2(fi * fw, 0, fw, fh))


func _draw_puddles(layer: CanvasItem) -> void:
	for p in _puddles:
		var f: float = float(p["t"]) / float(p["life"])
		var a: float = 1.0
		if f > FADE_FROM:
			a = ceilf((1.0 - (f - FADE_FROM) / (1.0 - FADE_FROM)) * 4.0 - 0.0001) / 4.0
		if a > 0.0:
			_blit(layer, p["p"], int(p["k"]), a)


static func _blit(ci: CanvasItem, at: Vector2, k: int, a: float) -> void:
	var r: Rect2 = REGIONS[k]
	var sz: Vector2 = r.size * WORLD_PX
	var tl: Vector2 = ((at - sz * 0.5) * 2.0).round() * 0.5
	ci.draw_texture_rect_region(TEX, Rect2(tl, sz), r, Color(1, 1, 1, a))


func drop_count() -> int:
	return _drops.size()


func puddle_count() -> int:
	return _puddles.size()


func leap_count() -> int:
	return _leaps.size()


func puff_count() -> int:
	return _puffs.size()
