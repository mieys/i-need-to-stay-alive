extends Node2D


const NM := preload("res://scripts/ninja_math.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const STAR: Texture2D = preload("res://assets/fx/ninja/shuriken.png")
const TRAIL: Texture2D = preload("res://assets/fx/ninja/iz.png")

const Z := 5
const LIFT := Vector2(0.0, -10.0)
const FOOT := Vector2(0.0, 8.0)
const SCALE := 0.74
const FLY_SPIN := 25.0
const HANG_SPIN := 9.6
const TAIL := 4
const STEP := 12.0
const NET_TIMEOUT := 12.0
const FADE := 0.25

enum { OUT, HANG, BACK, GONE }

var host: Node2D = null
var authoritative: bool = false
var orbit: bool = false
var on_hit := Callable()
var phase: int = OUT
var count: int = NM.R_COUNT

var _center := Vector2.ZERO
var _t: float = 0.0
var _back_len: float = NM.R_BACK_TIME
var _turn: float = 0.0
var _stars: Array[Dictionary] = []
var _extra: int = 0
var _contact: Dictionary = {}


static func spawn(caster: Node2D, at: Vector2, is_authoritative: bool, n: int, spins: bool) -> Node2D:
	var scene: Node = caster.get_tree().current_scene if caster != null and caster.is_inside_tree() else null
	if scene == null:
		return null
	var r: Node2D = (load("res://scripts/ninja_ring.gd") as GDScript).new()
	r.set("host", caster)
	r.set("authoritative", is_authoritative)
	r.set("count", clampi(n, 1, NM.NET_MAX_COUNT))
	r.set("orbit", spins)
	scene.add_child(r)
	r.call("_open", at)
	return r


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = Z


func _open(at: Vector2) -> void:
	_center = at + LIFT
	for i in count:
		_stars.append(_star(NM.slot_offset(i, count), i, _center, 0.0))


func _star(to: Vector2, i: int, at: Vector2, delay: float) -> Dictionary:
	return {"to": to, "p": at, "last": at, "from": at, "t": -delay, "rot": float(i) * 0.7, "hit": {}, "mv": Vector2.ZERO, "i": i}


func hovering() -> bool:
	return phase == OUT or phase == HANG


func star_count() -> int:
	return _stars.size()


func add_stray(from: Vector2) -> bool:
	if not hovering() or _stars.size() >= NM.NET_MAX_COUNT * 2:
		return false
	_stars.append(_star(NM.gap_offset(_extra, count), _stars.size(), from + LIFT, 0.0))
	_extra += 1
	return true


func recall() -> void:
	if not hovering():
		return
	phase = BACK
	_t = 0.0
	var home: Vector2 = _home()
	_back_len = 0.0
	for s: Dictionary in _stars:
		s["from"] = s["p"]
		s["hit"] = {}
		_back_len = maxf(_back_len, NM.back_time((s["p"] as Vector2).distance_to(home)))


func cancel() -> void:
	if phase == GONE:
		return
	phase = GONE
	_t = 0.0


func _home() -> Vector2:
	return host.global_position + LIFT if host != null and is_instance_valid(host) else _center


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_t += dt
	match phase:
		OUT:
			if _t >= NM.R_OUT_TIME:
				phase = HANG
				_t = 0.0
		HANG:
			if orbit:
				_turn += NM.EVO_RF_SPIN * dt
			if not authoritative and _t > NET_TIMEOUT:
				cancel()
		BACK:
			if _t >= _back_len or host == null or not is_instance_valid(host):
				queue_free()
				return
		GONE:
			modulate.a = 1.0 - _t / FADE
			if _t >= FADE:
				queue_free()
				return
	var home: Vector2 = _home()
	for s: Dictionary in _stars:
		s["t"] = float(s["t"]) + dt
		var was: Vector2 = s["p"]
		var spot: Vector2 = _center + (s["to"] as Vector2).rotated(_turn)
		var still: bool = false
		match phase:
			OUT, HANG:
				var k: float = NM.out_ratio(float(s["t"]))
				s["p"] = (s["from"] as Vector2).lerp(spot, k)
				still = k >= 1.0
				if still and not orbit:
					s["p"] += Vector2(0.0, sin(float(s["t"]) * 7.2 + float(s["i"])) * 1.5)
			BACK:
				var u: float = clampf(_t / _back_len, 0.0, 1.0)
				s["p"] = (s["from"] as Vector2).lerp(home, u * u)
			GONE:
				still = true
		s["mv"] = Vector2.ZERO if still else ((s["p"] as Vector2) - was) / maxf(dt, 0.001)
		s["rot"] = float(s["rot"]) + (HANG_SPIN if still else FLY_SPIN) * dt
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if not authoritative or phase == GONE or not on_hit.is_valid():
		return
	var tree: SceneTree = get_tree()
	for s: Dictionary in _stars:
		var a: Vector2 = s["last"]
		var b: Vector2 = s["p"]
		s["last"] = b
		if (s["mv"] as Vector2).length() < 20.0:
			if orbit and phase == HANG:
				_touch(tree, b)
			continue
		var seen: Dictionary = s["hit"]
		var n: int = maxi(1, ceili(a.distance_to(b) / STEP))
		for i in range(1, n + 1):
			for e in _near(tree, a.lerp(b, float(i) / float(n)) + FOOT):
				var id: int = (e as Node).get_instance_id()
				if seen.has(id):
					continue
				seen[id] = true
				on_hit.call(e, NM.R_AP)


func _touch(tree: SceneTree, at: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	for e in _near(tree, at + FOOT):
		var id: int = (e as Node).get_instance_id()
		if now < int(_contact.get(id, 0)):
			continue
		_contact[id] = now + int(NM.EVO_RF_GAP * 1000.0)
		on_hit.call(e, NM.EVO_RF_AP)


static func _near(tree: SceneTree, at: Vector2) -> Array:
	var out: Array = []
	for e in EnemyQueryScript.candidates(tree, at, NM.R_HIT_RADIUS + 40.0):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var body: float = minf(float(e.get("_body_radius")) if "_body_radius" in e else 20.0, 40.0) * 0.5
		if (e as Node2D).global_position.distance_to(at) <= NM.R_HIT_RADIUS + body:
			out.append(e)
	return out


static func paint_star(ci: CanvasItem, at: Vector2, rot: float, mv: Vector2) -> void:
	var speed: float = mv.length()
	if speed > 95.0:
		var dir: Vector2 = mv / speed
		for i in TAIL:
			ci.draw_set_transform(at - dir * (13.0 + minf(speed / 60.0, 12.0) * i), mv.angle(), Vector2.ONE * NM.PX)
			ci.draw_texture(TRAIL, -TRAIL.get_size() * 0.5, Color(1.0, 1.0, 1.0, 0.4 - 0.08 * i))
	ci.draw_set_transform(at, rot, Vector2.ONE * SCALE)
	ci.draw_texture(STAR, -STAR.get_size() * 0.5)


func _draw() -> void:
	for s: Dictionary in _stars:
		paint_star(self, s["p"], float(s["rot"]), s["mv"])
	draw_set_transform(Vector2.ZERO)
