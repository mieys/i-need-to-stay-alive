extends "res://scripts/mission_target.gd"


const KitScript := preload("res://scripts/kale_sampiyon_kit.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const AllyTowerScript := preload("res://scripts/ally_tower.gd")
const BaseTowerScript := preload("res://scripts/base_tower.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const EnemyPathingScript := preload("res://scripts/enemy_pathing.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const DifficultyScript := preload("res://scripts/difficulty.gd")
const KillGoldScript := preload("res://scripts/kill_gold.gd")
const GoldDropScene: PackedScene = preload("res://scenes/gold_drop.tscn")
const SCENES := {
	"kardes_kilic1": preload("res://scenes/creatures/enemy_kardes_kilic1.tscn"),
	"kardes_ok1": preload("res://scenes/creatures/enemy_kardes_ok1.tscn"),
	"kardes_buyu1": preload("res://scenes/creatures/enemy_kardes_buyu1.tscn"),
}

const GROUP := &"kale_sampiyonlari"
const MISSION_ID := 900005
const IDS := ["kardes_kilic1", "kardes_ok1", "kardes_buyu1"]
const ROLES := {"kardes_kilic1": "kardes_kilic", "kardes_ok1": "kardes_ok", "kardes_buyu1": "kardes_buyu"}
const NAMES := {"kardes_kilic1": "Kılıç Kardeş", "kardes_ok1": "Okçu Kardeş", "kardes_buyu1": "Büyücü Kardeş"}
const STATS := {
	"kardes_kilic1": {"hp": 1.25, "speed": 196.0, "reach": 46.0, "keep": 0.0, "hit": 7.0, "gap": 1.2, "shot": ""},
	"kardes_ok1": {"hp": 0.9, "speed": 188.0, "reach": 230.0, "keep": 165.0, "hit": 5.0, "gap": 1.3, "shot": "arrow"},
	"kardes_buyu1": {"hp": 0.85, "speed": 182.0, "reach": 205.0, "keep": 150.0, "hit": 6.0, "gap": 1.5, "shot": "ice"},
}

const HEALTH_BASE := 360.0
const HEALTH_GROWTH := 1.52
const HEALTH_LATE_GROWTH := 1.15
const HEALTH_LATE_TIER := 12
const SHIELD_RATIO := 0.25
const EXTRA_PLAYER_HEALTH := 0.5
const ABILITY_BASE := 0.06
const ABILITY_STEP := 0.045
const ABILITY_CAP := 1.5
const HIT_STEP := 0.35
const SIEGE_HIT := 60.0
const SIEGE_STEP := 0.15
const GOLD_BASE := 150
const GOLD_PER_TIER := 50
const RESPAWN_BASE := 20.0
const RESPAWN_PER_TIER := 10.0
const SPEED_START := 0.68
const SPEED_STEP := 0.04

const ENGAGE := 320.0
const CHASE := 430.0
const RETREAT_AT := 0.30
const RETURN_AT := 0.95
const RETREAT_SPEED := 0.97
const HEAL_RADIUS := 230.0
const BASE_HEAL := 0.12
const FIELD_REGEN := 0.01
const FIELD_REGEN_DELAY := 6.0
const TOWER_KEEP := 272.0
const FINISH_AT := 0.20
const TANKS := 2
const LANE_TOWER_DIST := 150.0
const LANE_STEP := 220.0
const CC_MULT := 0.5
const AGGRO_MSEC := 2500
const GRUDGE_MSEC := 4000
const THINK := 0.2
const REPATH := 0.6
const SHOT_SPEED := 520.0
const SPRITE_GROW := 1.3

var champion_id: String = "kardes_kilic1"
var tier: int = 1
var lane: int = 0
var power_bonus: float = 0.0
var engaged: bool = false
var ability_move_lock: float = 0.0
var state: String = "push"
var objective: Vector2 = Vector2.INF
var objective_left: float = 0.0
var kit: RefCounted = null

var _players: int = 1
var _target: Node2D = null
var _siege: Node2D = null
var _goal: Vector2 = Vector2.ZERO
var _path: PackedVector2Array = PackedVector2Array()
var _path_goal: Vector2 = Vector2.INF
var _repath: float = 0.0
var _think: float = 0.0
var _hit_cd: float = 1.0
var _hit_pending: float = -1.0
var _hurt_age: float = 99.0
var _grudges: Dictionary = {}

var _sprite: Sprite2D = null
var _textures: Dictionary = {}
var _cell: int = 64
var _fps: float = 12.0
var _row: int = 0
var _anim: String = "idle"
var _anim_time: float = 0.0
var _anim_length: float = 0.0
var _seen_pos: Vector2 = Vector2.INF
var _still: float = 0.0


static func max_health_for(id: String, at_tier: int, players: int, difficulty: int) -> float:
	var t: int = maxi(at_tier, 1)
	var early: int = mini(t, HEALTH_LATE_TIER) - 1
	var late: int = maxi(t - HEALTH_LATE_TIER, 0)
	var hp: float = HEALTH_BASE * pow(HEALTH_GROWTH, float(early)) * pow(HEALTH_LATE_GROWTH, float(late))
	return roundf(hp * float(STATS[id]["hp"]) * (1.0 + EXTRA_PLAYER_HEALTH * float(maxi(players, 1) - 1)) * DifficultyScript.hp_mult(difficulty))


static func ability_mult(at_tier: int) -> float:
	return minf(ABILITY_BASE + ABILITY_STEP * float(maxi(at_tier, 1) - 1), ABILITY_CAP)


static func hit_damage(id: String, at_tier: int) -> float:
	return float(STATS[id]["hit"]) * (1.0 + HIT_STEP * float(maxi(at_tier, 1) - 1))


static func move_speed(id: String, at_tier: int) -> float:
	return float(STATS[id]["speed"]) * minf(SPEED_START + SPEED_STEP * float(maxi(at_tier, 1) - 1), 1.0)


static func respawn_seconds(at_tier: int) -> float:
	return RESPAWN_BASE + RESPAWN_PER_TIER * float(maxi(at_tier, 1) - 1)


static func gold_for(at_tier: int) -> int:
	return GOLD_BASE + GOLD_PER_TIER * (maxi(at_tier, 1) - 1)


static func home_point() -> Vector2:
	return MapProfilesScript.creature_base_rect().get_center()


static func lane_points(index: int) -> Array:
	var lanes: Array = MapProfilesScript.creature_lanes()
	return [] if lanes.is_empty() else lanes[clampi(index, 0, lanes.size() - 1)]


static func lane_progress(points: Array, pos: Vector2) -> float:
	var best_d: float = INF
	var best_s: float = 0.0
	var walked: float = 0.0
	for i in range(1, points.size()):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(pos, a, b)
		var d: float = pos.distance_to(near)
		if d < best_d:
			best_d = d
			best_s = walked + a.distance_to(near)
		walked += a.distance_to(b)
	return best_s


static func lane_point(points: Array, s: float) -> Vector2:
	if points.is_empty():
		return home_point()
	var left: float = maxf(s, 0.0)
	for i in range(1, points.size()):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var seg: float = a.distance_to(b)
		if left <= seg:
			return a.lerp(b, left / maxf(seg, 0.001))
		left -= seg
	return points[points.size() - 1]


static func lane_length(points: Array) -> float:
	var out: float = 0.0
	for i in range(1, points.size()):
		out += (points[i - 1] as Vector2).distance_to(points[i])
	return out


func _init() -> void:
	_body_radius = 15.0
	block_radius = 0.0
	bar_offset = -58.0
	dmg_spawn_offset = Vector2(0, -40)


func _ready() -> void:
	add_to_group(GROUP)
	super._ready()
	_overhead_bar.set("health_color", _overhead_bar.HEALTH_COLOR_ENEMY)


func setup_champion(index: int, at_tier: int, players: int, simulated: bool, bonus: float = 0.0) -> void:
	tier = maxi(at_tier, 1)
	_players = maxi(players, 1)
	power_bonus = bonus
	var hp: float = max_health_for(champion_id, tier, _players, GameManager.difficulty) * (1.0 + power_bonus)
	setup(MISSION_ID, index, hp, roundf(hp * SHIELD_RATIO), simulated)
	_moving = not simulated
	_goal = global_position
	set_meta(&"boss_damage_mult", _damage_mult())


func set_power(at_tier: int, bonus: float) -> void:
	var hp_ratio: float = health / maxf(max_health, 1.0)
	var shield_ratio: float = shield / maxf(max_shield, 1.0)
	tier = maxi(at_tier, 1)
	power_bonus = bonus
	max_health = max_health_for(champion_id, tier, _players, GameManager.difficulty) * (1.0 + power_bonus)
	max_shield = roundf(max_health * SHIELD_RATIO)
	health = max_health * hp_ratio
	shield = max_shield * shield_ratio
	set_meta(&"boss_damage_mult", _damage_mult())
	_state_dirty = true
	_refresh_bar()


func set_values(p_max_health: float, p_health: float, p_shield: float) -> void:
	max_health = maxf(1.0, p_max_health)
	max_shield = roundf(max_health * SHIELD_RATIO)
	health = clampf(p_health, 0.0, max_health)
	shield = clampf(p_shield, 0.0, max_shield)
	_refresh_bar()


func _damage_mult() -> float:
	return ability_mult(tier) * DifficultyScript.dmg_mult(GameManager.difficulty) * (1.0 + power_bonus)


func take_host_role() -> void:
	_is_host_simulated = true
	_goal = global_position


func _build_visual() -> void:
	var probe: Node = (SCENES[champion_id] as PackedScene).instantiate()
	_cell = int(probe.get("cell_size"))
	_fps = float(probe.get("sprite_fps"))
	_textures = {"walk": probe.get("walk_texture"), "idle": probe.get("idle_texture"), "death": probe.get("death_texture")}
	for key: String in (probe.get("special_textures") as Dictionary):
		_textures[key] = (probe.get("special_textures") as Dictionary)[key]
	var base: Sprite2D = probe.get_node("Sprite2D")
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = base.scale * SPRITE_GROW
	_sprite.offset = base.offset
	probe.free()
	add_child(_sprite)
	_show_frame("idle", 0)


func _show_frame(anim: String, col: int) -> void:
	var tex: Texture2D = _textures.get(anim, _textures.get("walk"))
	if tex == null or _sprite == null:
		return
	var cols: int = maxi(tex.get_width() / _cell, 1)
	if _sprite.texture != tex:
		_sprite.frame = 0
		_sprite.texture = tex
		_sprite.hframes = cols
		_sprite.vframes = 4
	_sprite.frame = _row * cols + posmod(col, cols)


func _process(delta: float) -> void:
	if is_dead or _sprite == null:
		return
	var moved: Vector2 = global_position - _seen_pos if _seen_pos.is_finite() else Vector2.ZERO
	_seen_pos = global_position
	_still = 0.0 if moved.length() > 0.3 else _still + delta
	_anim_time += delta
	if _anim_length > 0.0:
		var tex: Texture2D = _textures.get(_anim, _textures.get("walk"))
		var cols: int = maxi(tex.get_width() / _cell, 1)
		_show_frame(_anim, mini(int(_anim_time / _anim_length * float(cols)), cols - 1))
		if _anim_time >= _anim_length:
			_anim_length = 0.0
		return
	if _still < 0.15:
		if moved.length() > 0.3:
			_update_facing(moved)
		_show_frame("walk", int(_anim_time * _fps))
	else:
		_show_frame("idle", int(_anim_time * _fps * 0.6))


func _update_facing(dir: Vector2) -> void:
	if dir.length() < 0.1:
		return
	if absf(dir.x) > absf(dir.y):
		_row = Enemy.ROW_RIGHT if dir.x > 0.0 else Enemy.ROW_LEFT
	else:
		_row = Enemy.ROW_DOWN if dir.y > 0.0 else Enemy.ROW_UP


func play_anim(anim: String, duration: float, row: int = -1) -> void:
	if not _textures.has(anim):
		return
	if row >= 0:
		_row = row
	_anim = anim
	_anim_time = 0.0
	_anim_length = maxf(duration, 0.1)


func _broadcast_anim(anim: String, duration: float) -> void:
	if not _is_host_simulated or not NetworkManager.net_active(self):
		return
	for t: int in NetworkManager.main_rpc_targets():
		NetworkManager._rpc_lane_war_anim.rpc_id(t, target_index, anim, duration, _row)


func emit_ability_vfx(kind: String, data: Dictionary) -> void:
	if kind != "boss_event" or str(data.get("k", "")) != "anim":
		return
	var anim: String = str(data.get("n", ""))
	var duration: float = float(data.get("d", 0.5))
	play_anim(anim, duration)
	_broadcast_anim(anim, duration)


func apply_element(kind: String, p: Dictionary) -> void:
	if kind == "stun" or kind == "freeze":
		var q: Dictionary = p.duplicate()
		q["dur"] = float(p.get("dur", 1.0)) * CC_MULT
		super(kind, q)
		return
	super(kind, p)


func take_damage(amount: float, is_crit: bool = false, shield_pen_percent: float = 0.0, is_area: bool = false) -> void:
	if not is_dead and is_inside_tree():
		_note_attacker(get_tree().get_first_node_in_group("player"))
	super(amount, is_crit, shield_pen_percent, is_area)


func take_damage_host(amount: float, is_crit: bool = false, shield_pen_percent: float = 0.0, attacker_id: int = 0) -> void:
	if attacker_id > 0:
		_note_attacker(_peer_body(attacker_id))
	super(amount, is_crit, shield_pen_percent, attacker_id)


func _on_remote_damage(mid: int, idx: int, amount: float) -> void:
	if _is_host_simulated and mid == mission_id and idx == target_index and multiplayer.has_multiplayer_peer():
		_note_attacker(_peer_body(multiplayer.get_remote_sender_id()))
	super(mid, idx, amount)


func _peer_body(peer_id: int) -> Node:
	if multiplayer.has_multiplayer_peer() and peer_id == multiplayer.get_unique_id():
		return get_tree().get_first_node_in_group("player")
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if int(rp.get("peer_id")) == peer_id:
			return rp
	return null


func _note_attacker(body: Node) -> void:
	if not (body is Node2D) or not _is_host_simulated:
		return
	var now: int = Time.get_ticks_msec()
	_grudges[body.get_instance_id()] = now + GRUDGE_MSEC
	for t: Node in get_tree().get_nodes_in_group(BaseTowerScript.GROUP):
		if t.get("is_dead") != true and global_position.distance_to((t as Node2D).global_position) <= BaseTowerScript.RANGE + 80.0:
			body.set_meta(BaseTowerScript.AGGRESSOR_META, now + AGGRO_MSEC)
			return


func _apply_hit(amount: float) -> void:
	_hurt_age = 0.0
	super(amount)


func visible_foe(p: Node) -> bool:
	if not (p is Node2D) or not is_instance_valid(p) or p.get("is_dead") == true or p.get("is_downed") == true:
		return false
	if p.get("is_indoors") == true or p.get("is_in_merchant_zone") == true or p.get("in_limbo") == true:
		return false
	if p.has_method("is_invisible_now") and bool(p.call("is_invisible_now")):
		return false
	return p.get("is_invisible") != true and not HideBrushScript.is_hidden(p)


func may_attack(p: Node2D) -> bool:
	if state == "retreat" or not visible_foe(p) or global_position.distance_to(p.global_position) > CHASE:
		return false
	var tower: Node2D = tower_over(p.global_position)
	return tower == null or (tanked(tower) and health_ratio_of(p) <= FINISH_AT)


static func health_ratio_of(p: Node) -> float:
	var hp: Variant = p.get("health")
	var top: Variant = p.get("max_health")
	if hp == null or top == null or float(top) <= 0.0:
		return 1.0
	return float(hp) / float(top)


func living_towers() -> Array:
	return get_tree().get_nodes_in_group(AllyTowerScript.GROUP).filter(func(t: Node) -> bool:
		return is_instance_valid(t) and t.get("is_dead") != true)


func tower_over(pos: Vector2) -> Node2D:
	for t: Node2D in living_towers():
		if pos.distance_to(t.global_position) <= AllyTowerScript.RANGE + 8.0:
			return t
	return null


func tanked(tower: Node2D) -> bool:
	var n: int = 0
	for e: Node in EnemyQueryScript.candidates(get_tree(), tower.global_position, AllyTowerScript.RANGE):
		if not is_instance_valid(e) or e.get("is_dead") == true or e.is_in_group("mission_copies"):
			continue
		if (e as Node2D).global_position.distance_to(tower.global_position) > AllyTowerScript.RANGE:
			continue
		n += 1
		if n >= TANKS:
			return true
	return false


func pick_foe() -> Node2D:
	var best: Node2D = null
	var best_score: float = INF
	var now: int = Time.get_ticks_msec()
	for p: Node in AbilitiesScript.damageable_players(get_tree()):
		var body: Node2D = p as Node2D
		var d: float = global_position.distance_to(body.global_position)
		var grudge: bool = now < int(_grudges.get(body.get_instance_id(), 0))
		if d > (CHASE if grudge else ENGAGE) or not may_attack(body):
			continue
		var score: float = d * (0.5 + 0.5 * health_ratio_of(body))
		if score < best_score:
			best_score = score
			best = body
	return best


func pick_soldier() -> Node2D:
	var best: Node2D = null
	var best_d: float = ENGAGE
	for g: StringName in BaseTowerScript.SOLDIER_GROUPS:
		for a: Node in get_tree().get_nodes_in_group(g):
			if not (a is Node2D) or a.get("is_dead") == true or a.get("taunt_only") == true:
				continue
			var at: Vector2 = (a as Node2D).global_position
			var d: float = global_position.distance_to(at)
			var tower: Node2D = tower_over(at)
			if d < best_d and (tower == null or tanked(tower)):
				best_d = d
				best = a as Node2D
	return best


func lane_tower(points: Array) -> Node2D:
	var best: Node2D = null
	var best_s: float = INF
	for t: Node2D in living_towers():
		var s: float = lane_progress(points, t.global_position)
		if t.global_position.distance_to(lane_point(points, s)) <= LANE_TOWER_DIST and s < best_s:
			best_s = s
			best = t
	return best


func wait_point(points: Array, tower: Node2D) -> Vector2:
	var s: float = lane_progress(points, tower.global_position) - TOWER_KEEP
	var at: Vector2 = lane_point(points, s)
	while s > 0.0 and at.distance_to(tower.global_position) < TOWER_KEEP:
		s -= 24.0
		at = lane_point(points, s)
	return at


func _along_lane(points: Array, goal: Vector2) -> Vector2:
	if points.is_empty():
		return goal
	var mine: float = lane_progress(points, global_position)
	var theirs: float = lane_progress(points, goal)
	if absf(theirs - mine) <= LANE_STEP:
		return goal
	return lane_point(points, mine + signf(theirs - mine) * LANE_STEP)


func think() -> void:
	var ratio: float = health / maxf(max_health, 1.0)
	var points: Array = lane_points(lane)
	if state != "retreat" and ratio < RETREAT_AT:
		state = "retreat"
		objective_left = 0.0
	if state == "retreat":
		engaged = false
		_target = null
		_siege = null
		var home: Vector2 = home_point()
		if ratio >= RETURN_AT and global_position.distance_to(home) <= HEAL_RADIUS:
			state = "push"
		else:
			_goal = home if global_position.distance_to(home) <= HEAL_RADIUS * 2.0 else _along_lane(points, home)
			return
	_siege = null
	var reach: float = float(STATS[champion_id]["reach"])
	var keep: float = float(STATS[champion_id]["keep"])
	var foe: Node2D = pick_foe()
	_target = foe
	engaged = foe != null
	if foe != null:
		state = "fight"
	else:
		_target = pick_soldier()
		state = "push"
	if _target != null:
		var d: float = global_position.distance_to(_target.global_position)
		if d > reach * 0.9:
			_goal = _target.global_position
		elif keep > 0.0 and d < keep:
			_goal = global_position + _target.global_position.direction_to(global_position) * 90.0
		else:
			_goal = global_position
		if tower_over(_target.global_position) != null and tower_over(_target.global_position).global_position.distance_to(_target.global_position) <= AllyTowerScript.RANGE:
			set_meta(BaseTowerScript.AGGRESSOR_META, Time.get_ticks_msec() + AGGRO_MSEC)
	elif objective_left > 0.0 and objective.is_finite():
		state = "objective"
		_goal = objective
	else:
		var tower: Node2D = lane_tower(points)
		if tower == null:
			_goal = _along_lane(points, lane_point(points, lane_length(points) - 120.0))
		elif tanked(tower):
			_siege = tower
			var away: Vector2 = tower.global_position.direction_to(global_position)
			_goal = tower.global_position + away * minf(reach * 0.85, 190.0)
		else:
			_goal = _along_lane(points, wait_point(points, tower))
	var danger: Node2D = tower_over(global_position)
	if danger != null and not tanked(danger) and (_target == null or health_ratio_of(_target) > FINISH_AT):
		_goal = wait_point(points, danger)


func _host_tick(delta: float) -> void:
	_hurt_age += delta
	objective_left = maxf(0.0, objective_left - delta)
	_recover(delta)
	if kit == null:
		kit = KitScript.new()
		kit.call("setup", self, ROLES[champion_id])
	if is_disabled_now():
		_moving = false
		return
	_think -= delta
	if _think <= 0.0:
		_think = THINK
		think()
	if _target != null and (not is_instance_valid(_target) or _target.get("is_dead") == true):
		_target = null
		engaged = false
	var before: Vector2 = global_position
	kit.call("process", delta, _target, global_position.distance_to(_target.global_position) if _target != null else INF)
	if is_dead:
		return
	ability_move_lock = maxf(0.0, ability_move_lock - delta)
	_hit_cd -= delta
	if not bool(kit.call("busy")) and ability_move_lock <= 0.0:
		_attack()
		_walk(delta)
	_tick_pending(delta)
	var moving: bool = global_position.distance_squared_to(before) > 0.01
	if moving != _moving:
		_state_dirty = true
	_moving = moving


func _recover(delta: float) -> void:
	var rate: float = 0.0
	if state == "retreat" and global_position.distance_to(home_point()) <= HEAL_RADIUS:
		rate = BASE_HEAL
	elif _hurt_age >= FIELD_REGEN_DELAY:
		rate = FIELD_REGEN
	if rate <= 0.0 or (health >= max_health and shield >= max_shield):
		return
	health = minf(max_health, health + max_health * rate * delta)
	shield = minf(max_shield, shield + max_shield * rate * delta)
	_state_dirty = true
	_refresh_bar()


func _attack() -> void:
	if _hit_cd > 0.0 or _hit_pending >= 0.0:
		return
	var victim: Node2D = _target if _target != null else _siege
	if victim == null or not is_instance_valid(victim) or victim.get("is_dead") == true:
		return
	var reach: float = float(STATS[champion_id]["reach"]) + (24.0 if victim == _siege else 0.0)
	if global_position.distance_to(victim.global_position) > reach:
		return
	_hit_cd = float(STATS[champion_id]["gap"])
	_update_facing(victim.global_position - global_position)
	play_anim("attack", 0.45)
	_broadcast_anim("attack", 0.45)
	_hit_pending = 0.22


func _tick_pending(delta: float) -> void:
	if _hit_pending < 0.0:
		return
	_hit_pending -= delta
	if _hit_pending >= 0.0:
		return
	_hit_pending = -1.0
	var victim: Node2D = _target if _target != null else _siege
	if victim == null or not is_instance_valid(victim) or victim.get("is_dead") == true:
		return
	strike(victim)


func strike(victim: Node2D) -> void:
	var damage: float = hit_damage(champion_id, tier) * DifficultyScript.dmg_mult(GameManager.difficulty) * (1.0 + power_bonus)
	var shot: String = str(STATS[champion_id]["shot"])
	var structure: bool = victim.has_method("take_siege_damage")
	var ally: bool = structure or victim.is_in_group("player_allies") or victim.is_in_group("ally_soldiers")
	if structure:
		victim.call("take_siege_damage", SIEGE_HIT * (1.0 + SIEGE_STEP * float(tier - 1)))
	elif shot == "":
		if global_position.distance_to(victim.global_position) <= float(STATS[champion_id]["reach"]) + 26.0:
			AbilitiesScript.deal_special_damage(victim, damage, self, "kardes_hit", true)
	elif ally:
		AbilitiesScript.deal_special_damage(victim, damage, self, "kardes_arrow")
	if shot == "":
		return
	var from: Vector2 = global_position + Vector2(0.0, -14.0)
	var dir: Vector2 = from.direction_to(victim.global_position)
	var data: Dictionary = {"style": shot, "dir": dir, "speed": SHOT_SPEED, "kind": "kardes_arrow"}
	AbilitiesScript.spawn_world_fx(get_tree(), "kardes_shot", from + dir * 14.0, data, true, self, 0.0 if ally else damage)
	AbilitiesScript._broadcast_world_fx("kardes_shot", from + dir * 14.0, data)


func _walk(delta: float) -> void:
	_repath -= delta
	var left: float = global_position.distance_to(_goal)
	if left <= 8.0:
		return
	var next: Vector2 = _goal
	if EnemyPathingScript.line_blocked(global_position, _goal):
		if (_repath <= 0.0 or _path_goal.distance_to(_goal) > 80.0) and EnemyPathingScript.can_request():
			_repath = REPATH
			_path_goal = _goal
			_path = EnemyPathingScript.find_path(global_position, _goal)
		while not _path.is_empty() and global_position.distance_to(_path[0]) <= 14.0:
			_path.remove_at(0)
		if not _path.is_empty():
			next = _path[0]
	var speed: float = move_speed(champion_id, tier) * slow_factor() * (RETREAT_SPEED if state == "retreat" else 1.0)
	var step: Vector2 = global_position.direction_to(next) * minf(speed * delta, global_position.distance_to(next))
	for cand: Vector2 in [step, Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		if cand.length() > 0.05 and not GameManager.is_position_blocked_by_walls(global_position + cand):
			global_position += cand
			_update_facing(cand)
			return


func _die() -> void:
	if is_dead:
		return
	if _is_host_simulated:
		_drop_gold()
		var war: Node = get_tree().get_first_node_in_group(&"koridor_savasi")
		if war != null:
			war.call("champion_died", target_index)
	super._die()


func _drop_gold() -> void:
	if GameManager.debug_no_drops:
		return
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var amount: int = KillGoldScript.scale_amount(gold_for(tier))
	var drop: Node2D = GoldDropScene.instantiate()
	drop.set("amount", amount)
	drop.global_position = global_position + Vector2(0, 10)
	if NetworkManager.net_active(self):
		var drop_id: int = NetworkManager._gen_drop_id()
		drop.set_meta("drop_network_id", drop_id)
		NetworkManager.broadcast_drop.rpc("gold", drop.global_position, amount, drop_id)
	root.call_deferred("add_child", drop)


func _on_death_fx() -> void:
	var tree: SceneTree = get_tree()
	var tex: Texture2D = _textures.get("death")
	if tex == null or tree.current_scene == null:
		return
	var cols: int = maxi(tex.get_width() / _cell, 1)
	var corpse := Sprite2D.new()
	corpse.texture = tex
	corpse.hframes = cols
	corpse.vframes = 4
	corpse.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	corpse.scale = _sprite.scale
	corpse.offset = _sprite.offset
	corpse.position = global_position
	corpse.frame = _row * cols
	tree.current_scene.add_child(corpse)
	var tw := corpse.create_tween()
	tw.tween_property(corpse, "frame", _row * cols + cols - 1, float(cols) / maxf(_fps, 1.0))
	tw.tween_interval(1.5)
	tw.tween_property(corpse, "modulate:a", 0.0, 0.6)
	tw.tween_callback(corpse.queue_free)
