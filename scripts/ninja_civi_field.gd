extends Node2D


const CiviMath := preload("res://scripts/ninja_civi_math.gd")
const EnemyAbilities := preload("res://scripts/enemy_abilities.gd")
const EntangleScript := preload("res://scripts/fx_oakley_entangle.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const Sheet: Texture2D = preload("res://assets/weapons/civi/civi_sheet.png")
const LAND_SOUNDS := [preload("res://assets/audio/gun/casing_drop/tufek_1.wav"), preload("res://assets/audio/gun/casing_drop/tufek_2.wav"),
	preload("res://assets/audio/gun/casing_drop/tufek_3.wav"), preload("res://assets/audio/gun/casing_drop/tufek_4.wav")]
const LAND_DB := -13.0

const CELL := 20.0
const WORLD_PX := 0.65
const AIR_Z := 53
const KINDS := 3
const FLY_MIN := 0.34
const FLY_MAX := 0.48
const ARC_MIN := 18.0
const ARC_MAX := 42.0
const THROW_GAP := 0.004
const SPIN_FPS := 22.0
const HOP_TIME := 0.13
const HOP_HEIGHT := 3.0
const FADE_TIME := 0.8
const REST_ALPHA := 1.0
const STEP_TICK := 0.1
const STEP_QUERY := 48.0
const REACH_X := 32.0
const WAIT_BONUS_AFTER := 3.0
const STUCK_MAX := 24
const SHADOW := Color(0.05, 0.08, 0.05, 0.26)

enum { FLY, HOP, REST }


class Nail extends RefCounted:
	var from: Vector2
	var at: Vector2
	var state: int = 0
	var t: float = 0.0
	var carrier: Vector2 = Vector2.INF
	var fly: float = 0.4
	var arc: float = 28.0
	var kind: int = 0
	var turn: int = 0
	var age: float = 0.0
	var life: float = 12.0
	var uses: int = 1
	var hit_ids: Dictionary = {}
	var shot: Dictionary = {}


class Hurt extends RefCounted:
	var e: Node2D
	var spr: Sprite2D
	var base: Vector2
	var id: int = 0
	var until: int = 0
	var kind: int = 0
	var turn: int = 0
	var foot: float = 0.0
	var since: float = 0.0
	var walk: float = 0.0
	var moving: float = 0.0
	var side: float = 1.0
	var last: Vector2
	var lift: float = 0.0
	var limps: bool = false


const LIMP_META := &"civi_limp"

var player_node: Node2D = null
var puppet: bool = false
var nails: Array[Nail] = []
var steps: int = 0
var _stuck: Array[Hurt] = []
var _air: Node2D = null
var _stuck_layer: Node2D = null
var _bodies: Dictionary = {}
var _check_debt: float = 0.0
var _cursor: int = 0
var _ground_dirty: bool = true
var _had_air: bool = false
var _landing_seed: int = -1


static func field_for(tree: SceneTree, player: Node2D, is_puppet: bool) -> Node2D:
	if tree == null or tree.current_scene == null:
		return null
	var key: String = "NinjaCivi_%d" % (player.get_instance_id() if is_instance_valid(player) else 0)
	var existing: Node = tree.current_scene.get_node_or_null(NodePath(key))
	if existing != null and not existing.is_queued_for_deletion():
		return existing as Node2D
	var f: Node2D = (load("res://scripts/ninja_civi_field.gd") as GDScript).new()
	f.name = key
	f.set("player_node", player)
	f.set("puppet", is_puppet)
	tree.current_scene.add_child(f)
	f.global_position = Vector2.ZERO
	EnemyAbilities.place_on_ground(tree, f)
	return f


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stuck_layer = Node2D.new()
	_stuck_layer.name = "Stuck"
	_stuck_layer.draw.connect(_draw_stuck)
	add_child(_stuck_layer)
	_air = Node2D.new()
	_air.name = "Air"
	_air.z_index = AIR_Z
	_air.draw.connect(_draw_air)
	add_child(_air)


func throw_nails(from: Vector2, spots: PackedVector2Array, shot: Dictionary) -> void:
	modulate = shot.get("tint", Color.WHITE)
	var carrier: Vector2 = player_node.global_position if is_instance_valid(player_node) else Vector2.INF
	var rng := RandomNumberGenerator.new()
	rng.seed = int(shot.get("seed", 0)) + 1
	for i in spots.size():
		var at: Vector2 = _open_ground(spots[i], from)
		if at == Vector2.INF:
			continue
		var n := Nail.new()
		n.from = from
		n.at = at
		n.t = -float(shot.get("delay", 0.0)) - THROW_GAP * float(i)
		n.carrier = carrier
		n.fly = rng.randf_range(FLY_MIN, FLY_MAX)
		n.arc = rng.randf_range(ARC_MIN, ARC_MAX)
		n.kind = rng.randi() % KINDS
		n.turn = rng.randi() % 4
		n.life = float(shot.get("life", CiviMath.LIFE))
		n.uses = maxi(1, int(shot.get("uses", 1)))
		n.shot = shot
		nails.append(n)
	_trim()
	set_process(true)


func _open_ground(p: Vector2, from: Vector2) -> Vector2:
	if not GameManager.is_position_blocked_by_walls(p):
		return p
	var closer: Vector2 = p.lerp(from, 0.45)
	return closer if not GameManager.is_position_blocked_by_walls(closer) else Vector2.INF


func _trim() -> void:
	var kept: Array[Nail] = nails.filter(func(n: Nail) -> bool: return _left(n) > FADE_TIME)
	var extra: int = kept.size() - CiviMath.MAX_ON_GROUND
	if extra <= 0:
		return
	var center: Vector2 = player_node.global_position if is_instance_valid(player_node) else nails[nails.size() - 1].from
	var resting: Array[Nail] = kept.filter(func(n: Nail) -> bool: return n.state == REST)
	resting.sort_custom(func(a: Nail, b: Nail) -> bool:
		return a.at.distance_squared_to(center) > b.at.distance_squared_to(center))
	for i in mini(extra, resting.size()):
		resting[i].life = resting[i].age + FADE_TIME
	var hard: int = nails.size() - CiviMath.MAX_ON_GROUND * 2
	if hard > 0:
		nails = nails.slice(hard)


func _left(n: Nail) -> float:
	return n.life - n.age


func _process(delta: float) -> void:
	var has_air: bool = false
	var drop: bool = false
	for n: Nail in nails:
		n.t += delta
		match n.state:
			FLY:
				has_air = true
				if n.t >= 0.0 and n.carrier != Vector2.INF:
					if is_instance_valid(player_node):
						n.from += player_node.global_position - n.carrier
					n.carrier = Vector2.INF
				if n.t >= n.fly:
					n.state = HOP
					n.t = 0.0
					_ground_dirty = true
					_land_sound(n)
			HOP:
				_ground_dirty = true
				n.age += delta
				if n.t >= HOP_TIME:
					n.state = REST
			REST:
				n.age += delta
				var left: float = n.life - n.age
				if left <= FADE_TIME:
					_ground_dirty = true
					if left <= 0.0:
						drop = true
	if drop:
		nails = nails.filter(func(n: Nail) -> bool: return n.age < n.life)
	_check_debt = minf(_check_debt + float(nails.size()) * delta / STEP_TICK, float(nails.size()))
	if _check_debt >= 1.0 or not _stuck.is_empty():
		var due: int = int(_check_debt)
		_check_debt -= float(due)
		_step_check(due)
	if not _stuck.is_empty():
		for h: Hurt in _stuck:
			_limp(h, delta)
		_stuck_layer.queue_redraw()
	if has_air or _had_air:
		_air.queue_redraw()
	_had_air = has_air
	if _ground_dirty:
		queue_redraw()
		_ground_dirty = false
	if nails.is_empty() and _stuck.is_empty() and not has_air:
		set_process(false)


func _step_check(count: int) -> void:
	var now: int = Time.get_ticks_msec()
	if not _stuck.is_empty():
		_stuck = _stuck.filter(func(h: Hurt) -> bool:
			if is_instance_valid(h.e) and h.e.get("is_dead") != true and now < h.until:
				return true
			_stop_limp(h)
			return false)
		_stuck_layer.queue_redraw()
	if nails.is_empty() or _bodies.size() > 600:
		_bodies.clear()
	if nails.is_empty():
		return
	if count <= 0:
		return
	var tree: SceneTree = get_tree()
	var center: Vector2 = player_node.global_position if is_instance_valid(player_node) else Vector2.INF
	var spent: bool = false
	for i in mini(count, nails.size()):
		_cursor = (_cursor + 1) % nails.size()
		var n: Nail = nails[_cursor]
		if n.state == FLY or n.age >= n.life:
			continue
		if center != Vector2.INF and n.at.distance_squared_to(center) > CiviMath.FAR_DROP * CiviMath.FAR_DROP:
			n.age = n.life
			spent = true
			continue
		for e: Variant in Enemy.get_enemies_near(tree, n.at, STEP_QUERY):
			if not is_instance_valid(e):
				continue
			var ep: Vector2 = e.global_position
			if absf(ep.x - n.at.x) > REACH_X:
				continue
			var id: int = e.get_instance_id()
			if n.hit_ids.has(id):
				continue
			if not _bodies.has(id):
				_bodies[id] = Vector2(EntangleScript.feet_y(e) * absf(e.global_scale.y), float(e.get("_body_radius")))
			var b: Vector2 = _bodies[id]
			if not CiviMath.steps_on(n.at, Vector2(ep.x, ep.y + b.x), b.y) or e.get("is_dead") == true:
				continue
			n.hit_ids[id] = true
			_prick(n, e as Node2D, b.x, now)
			n.uses -= 1
			if n.uses <= 0:
				n.age = n.life
				spent = true
				break
	if spent:
		nails = nails.filter(func(n: Nail) -> bool: return n.age < n.life)
		_ground_dirty = true


func _prick(n: Nail, e: Node2D, foot: float, now: int) -> void:
	steps += 1
	_stick(n, e, foot, now)
	if puppet:
		return
	var shot: Dictionary = n.shot
	var amount: float = float(shot.get("damage", 0.0))
	if n.age >= WAIT_BONUS_AFTER:
		amount *= 1.0 + float(shot.get("wait_bonus", 0.0))
	if amount <= 0.0:
		return
	var slow: float = float(shot.get("slow", 0.0))
	if slow > 0.0 and e.has_method("apply_element"):
		e.call("apply_element", "slow", {"pct": slow, "dur": float(shot.get("slow_dur", 2.0))})
	BalanceLogScript.tag(&"w:civi")
	e.call("take_damage", amount, bool(shot.get("crit", false)), float(shot.get("pen", 0.0)), true)
	var w: Variant = shot.get("weapon")
	if not is_instance_valid(w) or not is_instance_valid(e):
		return
	var dir: Vector2 = (e.global_position - n.from).normalized()
	w.call("_apply_item_slow_on_hit", e)
	w.call("evo_on_projectile_hit", e, amount, dir)
	w.call("enchant_on_projectile_hit", null, e, amount, true)


func _stick(n: Nail, e: Node2D, foot: float, now: int) -> void:
	var until: int = now + int(float(n.shot.get("slow_dur", 2.0)) * 1000.0)
	for h: Hurt in _stuck:
		if h.id == e.get_instance_id():
			h.until = until
			if h.since >= CiviMath.FLINCH_REST:
				h.since = 0.0
			return
	if _stuck.size() >= STUCK_MAX:
		_stop_limp(_stuck.pop_front())
	var s := Hurt.new()
	s.e = e
	s.id = e.get_instance_id()
	s.until = until
	s.kind = n.kind
	s.turn = n.turn
	s.foot = foot
	s.last = e.global_position
	s.limps = _claim_limp(e)
	if s.limps:
		s.spr = e.get("frame_sprite")
		s.base = s.spr.position
	_stuck.append(s)


func _claim_limp(e: Node2D) -> bool:
	var spr: Sprite2D = e.get("frame_sprite") as Sprite2D
	if spr == null or e.get("is_boss") == true or e.has_meta(LIMP_META):
		return false
	e.set_meta(LIMP_META, spr.position)
	return true


func _limp(h: Hurt, delta: float) -> void:
	if not h.limps or not is_instance_valid(h.e) or delta <= 0.0:
		return
	h.since += delta
	var step: Vector2 = h.e.global_position - h.last
	h.last = h.e.global_position
	h.moving = move_toward(h.moving, 1.0 if step.length() / delta > 4.0 else 0.0, delta * 6.0)
	if absf(step.x) / delta > 4.0:
		h.side = signf(step.x)
	h.walk = fmod(h.walk + delta / CiviMath.LIMP_PERIOD, 1.0) if h.since >= CiviMath.FLINCH_TIME else 0.0
	var p: Vector2 = CiviMath.limp_pose(h.since, h.walk, h.moving)
	h.lift = p.x
	if not is_instance_valid(h.spr):
		return
	var sc: float = maxf(absf(h.e.global_scale.y), 0.01)
	var pivot := Vector2(0.0, h.foot / sc)
	var a: float = p.y * h.side
	h.spr.rotation = a
	h.spr.position = pivot + (h.base - pivot).rotated(a) - Vector2(0.0, p.x / sc)


func _stop_limp(h: Hurt) -> void:
	if not h.limps or not is_instance_valid(h.e) or not h.e.has_meta(LIMP_META):
		return
	var spr: Sprite2D = h.e.get("frame_sprite") as Sprite2D
	if spr != null:
		spr.position = h.e.get_meta(LIMP_META)
		spr.rotation = 0.0
	h.e.remove_meta(LIMP_META)
	h.limps = false


func _exit_tree() -> void:
	for h: Hurt in _stuck:
		_stop_limp(h)
	_stuck.clear()


func _land_sound(n: Nail) -> void:
	var id: int = int(n.shot.get("seed", 0))
	if id == _landing_seed or not is_inside_tree():
		return
	_landing_seed = id
	var s := AudioStreamPlayer2D.new()
	s.stream = LAND_SOUNDS[randi() % LAND_SOUNDS.size()]
	s.volume_db = LAND_DB - (5.0 if puppet else 0.0)
	s.pitch_scale = randf_range(1.05, 1.25)
	s.max_distance = 900.0
	add_child(s)
	s.global_position = n.at
	s.finished.connect(s.queue_free)
	s.play()


func _draw() -> void:
	for n: Nail in nails:
		if n.state == FLY:
			continue
		var a: float = clampf(ceilf((n.life - n.age) / FADE_TIME * 4.0) / 4.0, 0.0, 1.0)
		var lift: float = sin(clampf(n.t / HOP_TIME, 0.0, 1.0) * PI) * HOP_HEIGHT if n.state == HOP else 0.0
		_shadow(self, n.at, 4.5, a)
		_nail(self, n.kind, n.turn, n.at - Vector2(0.0, lift), a * REST_ALPHA)


func _draw_stuck() -> void:
	for h: Hurt in _stuck:
		if is_instance_valid(h.e) and h.e.is_visible_in_tree():
			_nail(_stuck_layer, h.kind, h.turn, h.e.global_position + Vector2(0.0, h.foot + 2.0 - h.lift), 1.0)


func _draw_air() -> void:
	for n: Nail in nails:
		if n.state != FLY or n.t < 0.0:
			continue
		var k: float = clampf(n.t / n.fly, 0.0, 1.0)
		var g: Vector2 = n.from.lerp(n.at, k)
		_shadow(_air, g, 3.0, 0.8)
		_nail(_air, n.kind, (n.turn + int(n.t * SPIN_FPS)) % 4, g - Vector2(0.0, sin(k * PI) * n.arc), 1.0)


func _shadow(ci: CanvasItem, at: Vector2, w: float, a: float) -> void:
	ci.draw_rect(Rect2(at + Vector2(-w * 0.5, 1.9), Vector2(w, WORLD_PX * 2.0)), Color(SHADOW, SHADOW.a * a))


func _nail(ci: CanvasItem, kind: int, turn: int, at: Vector2, a: float) -> void:
	var side: float = CELL * WORLD_PX
	ci.draw_texture_rect_region(Sheet, Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)),
		Rect2(float(turn) * CELL, float(kind) * CELL, CELL, CELL), Color(1.0, 1.0, 1.0, a))
