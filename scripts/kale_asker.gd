extends Node2D


const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const EnemyPathingScript := preload("res://scripts/enemy_pathing.gd")
const BaseTowerScript := preload("res://scripts/base_tower.gd")
const AllyTowerScript := preload("res://scripts/ally_tower.gd")
const SaldiriScript := preload("res://scripts/kale_saldiri.gd")
const CHAMPION_GROUP := &"kale_sampiyonlari"
const SHEETS := {
	"idle": [preload("res://assets/npc/mantar_asker/idle.png"), 4, 6.0, true],
	"walk": [preload("res://assets/npc/mantar_asker/walk.png"), 4, 8.0, true],
	"attack": [preload("res://assets/npc/mantar_asker/attack.png"), 7, 12.0, false],
	"hit": [preload("res://assets/npc/mantar_asker/hit.png"), 2, 10.0, false],
	"death": [preload("res://assets/npc/mantar_asker/death.png"), 5, 8.0, false],
	"show_up": [preload("res://assets/npc/mantar_asker/show_up.png"), 3, 6.0, false],
}
const DIRS: Array[String] = ["down", "left", "right", "up"]
const FRAME := 64
const FEET := Vector2(32, 48)
const ART_SCALE := 0.903

const BASE_HEALTH := 320.0
const TIER_STEP := 0.25
const LEVEL_STEP := 0.25
const HIT_CAP := 0.25
const SPEED := 75.0
const SEEK := 150.0
const TOWER_SEEK := 220.0
const LEASH := 210.0
const REACH := 22.0
const SWING_GAP := 1.0
const SWING_HIT_AT := 0.34
const SHARE := 0.14
const SHARE_ELITE := 0.025
const SHARE_BOSS := 0.004
const SHARE_CHAMPION := 0.015
const TOWER_HIT := 250.0
const ROAD_TOWER_HIT := 15.0
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const CONTACT_RANGE := 40.0
const CONTACT_GAP := 1.0
const CONTACT_MAX := 3
const SCAN_GAP := 0.3
const POINT_REACH := 36.0
const LOOK_AHEAD := 48.0
const LANE_SIDE := 10.0
const BYPASS_FLAT := 44.0
const BYPASS_EASE := 56.0
const BYPASS_SIDE := 52.0
const TOWER_CLEAR := 36.0
const SPREAD := 14.0
const SPAWN_SECONDS := 0.5
const DEATH_SECONDS := 1.0

enum State { SPAWN, IDLE, WALK, ATTACK, DEAD }

var soldier_id: int = 0
var lane: int = 0
var health: float = BASE_HEALTH
var max_health: float = BASE_HEALTH
var is_dead: bool = false
var taunt_only: bool = false
var state: int = State.SPAWN
var facing: int = 0
var swing: int = 0
var tier: int = 1
var boost: float = 1.0
var level: int = 0
var route: PackedVector2Array = PackedVector2Array()
var net_target: Vector2 = Vector2.INF
var gone: float = 0.0

var _sprite: AnimatedSprite2D = null
var _target: Node2D = null
var _scan: float = 0.0
var _swing_cd: float = 0.0
var _pending: float = -1.0
var _contact: float = CONTACT_GAP
var _spawn_left: float = SPAWN_SECONDS
var _flash: float = 0.0
var _path: PackedVector2Array = PackedVector2Array()
var _repath: float = 0.0

static var _frames: SpriteFrames = null


static func frames() -> SpriteFrames:
	if _frames != null:
		return _frames
	_frames = SpriteFrames.new()
	_frames.remove_animation(&"default")
	for clip: String in SHEETS:
		var row: Array = SHEETS[clip]
		for d in DIRS.size():
			var anim: StringName = StringName("%s_%s" % [clip, DIRS[d]])
			_frames.add_animation(anim)
			_frames.set_animation_speed(anim, float(row[2]))
			_frames.set_animation_loop(anim, bool(row[3]))
			for f in int(row[1]):
				var tex := AtlasTexture.new()
				tex.atlas = row[0]
				tex.region = Rect2(f * FRAME, d * FRAME, FRAME, FRAME)
				_frames.add_frame(anim, tex)
	return _frames


static func max_health_for(at_tier: int) -> float:
	return BASE_HEALTH * (1.0 + TIER_STEP * float(maxi(1, at_tier) - 1))


static func is_authority() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


static func dir_of(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return 1 if v.x < 0.0 else 2
	return 3 if v.y < 0.0 else 0


func setup(id: int, on_lane: int, at_tier: int, at_level: int = 0) -> void:
	soldier_id = id
	lane = on_lane
	tier = maxi(1, at_tier)
	level = maxi(at_level, 0)
	boost = 1.0 + LEVEL_STEP * float(level)
	max_health = max_health_for(tier) * boost
	health = max_health
	name = "Asker_%d" % id


func _ready() -> void:
	add_to_group("player_allies")
	add_to_group("ally_soldiers")
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "AnimatedSprite2D"
	_sprite.sprite_frames = frames()
	_sprite.centered = false
	_sprite.offset = -FEET
	_sprite.scale = Vector2.ONE * ART_SCALE
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_play("show_up")


func _play(clip: String, restart: bool = false) -> void:
	if _sprite == null:
		return
	var anim: StringName = StringName("%s_%s" % [clip, DIRS[facing]])
	if restart:
		_sprite.stop()
	if _sprite.animation != anim or restart or (not _sprite.is_playing() and _sprite.sprite_frames.get_animation_loop(anim)):
		_sprite.play(anim)


func is_untouchable_now() -> bool:
	return state == State.SPAWN


func take_damage(amount: float, _source: Node2D = null) -> void:
	if is_dead or amount <= 0.0 or state == State.SPAWN or not is_authority():
		return
	set_health(health - minf(amount, max_health * HIT_CAP))


func set_health(value: float) -> void:
	if is_dead:
		return
	var hurt: bool = value < health - 0.5
	health = clampf(value, 0.0, max_health)
	if hurt:
		_flash = 0.12
		if _sprite != null:
			_sprite.modulate = Color(1.0, 0.6, 0.6)
	if health <= 0.0:
		die()


func die() -> void:
	if is_dead:
		return
	is_dead = true
	health = 0.0
	state = State.DEAD
	gone = 0.0
	_target = null
	remove_from_group("player_allies")
	remove_from_group("ally_soldiers")
	if _sprite != null:
		_sprite.modulate = Color.WHITE
	_play("death", true)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0 and _sprite != null:
			_sprite.modulate = Color.WHITE
	if is_dead:
		gone += delta
		return
	if not is_authority() and net_target != Vector2.INF:
		global_position = global_position.lerp(net_target, clampf(delta * 12.0, 0.0, 1.0))


func apply_net(at: Vector2, ratio: float, new_state: int, new_facing: int, new_swing: int) -> void:
	net_target = at
	if is_dead:
		return
	if new_state == State.DEAD:
		die()
		return
	facing = clampi(new_facing, 0, DIRS.size() - 1)
	state = new_state
	set_health(maxf(1.0, ratio * max_health))
	match new_state:
		State.ATTACK:
			if new_swing != swing:
				_play("attack", true)
		State.WALK:
			_play("walk")
		State.IDLE:
			_play("idle")
	swing = new_swing


func tick(delta: float) -> void:
	if is_dead:
		return
	if _spawn_left > 0.0:
		_spawn_left -= delta
		if _spawn_left <= 0.0:
			state = State.IDLE
		return
	_take_contact(delta)
	if is_dead:
		return
	_swing_cd -= delta
	if _pending >= 0.0:
		_pending -= delta
		if _pending < 0.0:
			strike()
	_scan -= delta
	if _scan <= 0.0 or not valid_target(_target):
		_scan = SCAN_GAP
		_target = pick_target()
	if _target != null:
		var to: Vector2 = _target.global_position - global_position
		if to.length() <= reach_to(_target):
			facing = dir_of(to)
			_move(_spread() * SPEED * delta * 0.6)
			if _swing_cd <= 0.0:
				_swing_cd = SWING_GAP
				_pending = SWING_HIT_AT
				swing += 1
				state = State.ATTACK
				_play("attack", true)
			elif _swing_cd < SWING_GAP - 0.6:
				state = State.IDLE
				_play("idle")
			return
		_walk_to(_target.global_position, delta)
		return
	var goal: Vector2 = next_point()
	if goal == Vector2.INF:
		state = State.IDLE
		_play("idle")
		return
	_walk_to(goal, delta)


func lane_side() -> float:
	return -LANE_SIDE if soldier_id % 2 == 0 else LANE_SIDE


func next_point() -> Vector2:
	if route.size() < 2:
		return Vector2.INF
	var at: float = route_progress(route, global_position)
	var ahead: float = at + LOOK_AHEAD
	var walked: float = 0.0
	for k in range(1, route.size()):
		var leg: float = route[k - 1].distance_to(route[k])
		if leg <= 0.0:
			continue
		if walked + leg >= ahead or k == route.size() - 1:
			if k == route.size() - 1 and at >= walked + leg - POINT_REACH:
				return Vector2.INF
			var dir: Vector2 = route[k - 1].direction_to(route[k])
			var side: Vector2 = dir.orthogonal()
			if side.y < 0.0:
				side = -side
			return bypass_towers(route[k - 1] + dir * minf(ahead - walked, leg) + side * lane_side(), side)
		walked += leg
	return Vector2.INF


func bypass_towers(goal: Vector2, side: Vector2) -> Vector2:
	for t: Node in get_tree().get_nodes_in_group(AllyTowerScript.GROUP):
		if t.get("is_dead") == true:
			continue
		var off: Vector2 = goal - (t as Node2D).global_position
		var weight: float = clampf((BYPASS_FLAT + BYPASS_EASE - absf(off.dot(side.orthogonal()))) / BYPASS_EASE, 0.0, 1.0)
		var need: float = BYPASS_SIDE + lane_side() - off.dot(side)
		if weight > 0.0 and need > 0.0:
			goal += side * need * weight
	return goal


static func route_progress(path: PackedVector2Array, pos: Vector2) -> float:
	var best_d: float = INF
	var best_s: float = 0.0
	var walked: float = 0.0
	for k in range(1, path.size()):
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(pos, path[k - 1], path[k])
		var d: float = pos.distance_to(near)
		if d < best_d:
			best_d = d
			best_s = walked + path[k - 1].distance_to(near)
		walked += path[k - 1].distance_to(path[k])
	return best_s


func route_distance(pos: Vector2) -> float:
	var best: float = INF
	for k in range(1, route.size()):
		best = minf(best, pos.distance_to(Geometry2D.get_closest_point_to_segment(pos, route[k - 1], route[k])))
	return best


func valid_target(e: Variant) -> bool:
	if not is_instance_valid(e) or not (e is Node2D) or not (e as Node).is_inside_tree():
		return false
	if e.get("locked") == true or e.get("is_dead") == true or e.get("is_ability_invisible") == true or not e.has_method("take_damage_host"):
		return false
	if e.is_in_group("pvp_targets") or e.is_in_group("castle_core"):
		return false
	if e.is_in_group(BaseTowerScript.GROUP) or e.is_in_group(CHAMPION_GROUP):
		return true
	return not e.is_in_group("mission_copies")


func pick_target() -> Node2D:
	var best: Node2D = null
	var best_d: float = INF
	for e: Node in EnemyQueryScript.candidates(get_tree(), global_position, SEEK):
		if not valid_target(e) or e.is_in_group(BaseTowerScript.GROUP):
			continue
		var at: Vector2 = (e as Node2D).global_position
		var d: float = at.distance_to(global_position)
		if d > SEEK or d >= best_d or (not route.is_empty() and route_distance(at) > LEASH):
			continue
		best = e as Node2D
		best_d = d
	if best != null:
		return best
	for t: Node in get_tree().get_nodes_in_group(BaseTowerScript.GROUP):
		if not valid_target(t):
			continue
		var d: float = (t as Node2D).global_position.distance_to(global_position)
		if d <= TOWER_SEEK and d < best_d:
			best = t as Node2D
			best_d = d
	return best


static func reach_to(e: Node) -> float:
	var body: Variant = e.get("_body_radius")
	return REACH + (float(body) if body != null else 8.0)


func damage_to(e: Node) -> float:
	if e.is_in_group(BaseTowerScript.GROUP):
		return (ROAD_TOWER_HIT if MapProfilesScript.single_road() else TOWER_HIT) * (1.0 + TIER_STEP * float(tier - 1)) * boost
	var share: float = SHARE
	if e.is_in_group(CHAMPION_GROUP):
		share = SHARE_CHAMPION
	elif e.get("is_boss") == true or e.is_in_group("boss") or e.is_in_group("forest_boss"):
		share = SHARE_BOSS
	elif e.get("is_elite") == true:
		share = SHARE_ELITE
	var by_share: float = float(e.get("max_health")) * share * boost
	if MapProfilesScript.single_road() and not e.is_in_group(CHAMPION_GROUP):
		return SaldiriScript.soldier_hit(e, level, by_share if share == SHARE_BOSS else float(e.get("max_health")) * share)
	return by_share


func strike() -> void:
	if not valid_target(_target) or global_position.distance_to(_target.global_position) > reach_to(_target) + 12.0:
		return
	Enemy.ally_hit_next = true
	_target.call("take_damage_host", damage_to(_target), false, 0.0)
	Enemy.ally_hit_next = false


func _take_contact(delta: float) -> void:
	_contact -= delta
	if _contact > 0.0:
		return
	_contact = CONTACT_GAP
	var hits: int = 0
	for e: Node in EnemyQueryScript.candidates(get_tree(), global_position, CONTACT_RANGE + 24.0):
		if not valid_target(e) or e.is_in_group("mission_copies") or e.get("is_frozen") == true or e.get("is_feared") == true:
			continue
		if global_position.distance_to((e as Node2D).global_position) <= CONTACT_RANGE and e.get("contact_damage") != null:
			take_damage(float(e.get("contact_damage")) * Enemy.damage_mult_of(e), e as Node2D)
			hits += 1
			if is_dead or hits >= CONTACT_MAX:
				return


func _walk_to(goal: Vector2, delta: float) -> void:
	_repath -= delta
	var next: Vector2 = goal
	if EnemyPathingScript.line_blocked(global_position, goal):
		if (_repath <= 0.0 or _path.is_empty()) and EnemyPathingScript.can_request():
			_repath = 0.8
			_path = EnemyPathingScript.find_path(global_position, goal)
		while not _path.is_empty() and global_position.distance_to(_path[0]) <= 14.0:
			_path.remove_at(0)
		if not _path.is_empty():
			next = _path[0]
	var step: Vector2 = global_position.direction_to(next) * minf(SPEED * delta, global_position.distance_to(next))
	step = _around_towers(step)
	step += _spread() * SPEED * delta * 0.6
	var moved: Vector2 = _move(step)
	if moved == Vector2.ZERO:
		state = State.IDLE
		_play("idle")
		return
	facing = dir_of(moved)
	state = State.WALK
	_play("walk")


func _move(step: Vector2) -> Vector2:
	for cand: Vector2 in [step, Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		if cand.length() > 0.05 and not GameManager.is_position_blocked_by_walls(global_position + cand):
			global_position += cand
			return cand
	return Vector2.ZERO


func _around_towers(step: Vector2) -> Vector2:
	for t: Node in get_tree().get_nodes_in_group(AllyTowerScript.GROUP):
		if t.get("is_dead") == true:
			continue
		var off: Vector2 = global_position - (t as Node2D).global_position
		if off.length() >= TOWER_CLEAR or step.dot(off) >= 0.0:
			continue
		var side: Vector2 = off.orthogonal()
		if side.dot(step) < 0.0:
			side = -side
		return side.normalized() * step.length()
	return step


func _spread() -> Vector2:
	var push := Vector2.ZERO
	for other: Node in get_tree().get_nodes_in_group("ally_soldiers"):
		if other == self or not (other is Node2D):
			continue
		var off: Vector2 = global_position - (other as Node2D).global_position
		var d: float = off.length()
		if d > 0.01 and d < SPREAD:
			push += off / d * (1.0 - d / SPREAD)
	return push
