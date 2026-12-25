extends Node
class_name HouseSiege


signal collapsed_changed(is_collapsed: bool)
signal granny_hp_changed(hp: float, dead: bool)
signal attack_started

const MAX_HP := 300.0
const DRAIN_PER_SEC := 1.0
const GRACE_SECONDS := 10.0
const REGEN_PER_SEC := 0.5
const REOPEN_RATIO := 0.4
const COMBAT_RADIUS := 480.0
const COMBAT_CHECK_SECONDS := 1.0
const SYNC_SECONDS := 1.0
const GRANNY_MAX_HP := 100.0
const GRANNY_REGEN_DELAY := 5.0
const GRANNY_REGEN_PER_SEC := 1.5
const GRANNY_REGEN_STEP := 0.5
const GRANNY_POS_SECONDS := 0.12
const BESIEGE_BASE := 6
const BESIEGE_PER_PLAYER := 2
const BESIEGE_TOPUP_SECONDS := 6.0
const BESIEGE_SPAWN_PER_TICK := 4
const BESIEGE_WAKE_RADIUS := 600.0
const BESIEGE_SPAWN_RING := Vector2(260.0, 420.0)
const BESIEGE_WALL_GAP := Vector2(10.0, 36.0)
const BESIEGE_GOAL_SPEED := 0.6
const BESIEGE_HOLD := 420.0
const RAID_SHARE_PCT := 25
const RAID_BASE := 8
const RAID_PER_PLAYER := 3
const RAID_DPS := 1.0
const RAID_HIT_CAP := 4
const RAID_DOOR_SPREAD := 26.0
const RAID_FRONT_GAP := Vector2(8.0, 26.0)
const RAID_HIT_DIST := 28.0
const SHIELD_BASE := 400.0
const SHIELD_REGEN_PER_SEC := 1.0
const SHIELD_RESTORE := 60.0
const SHIELD_DAMAGE_REDUCTION := 0.85
const SHIELD_FEED_REDUCTION := 0.97
const SHIELD_FEED_HOLD := 0.5
const SHIELD_GIVE_BOOST_MAX := 5.0
const WARD_K := 0.5
const WARD_PAD := Vector2(40.0, 12.0)
const WARD_LIFT := 20.0
const WARD_ARC := Vector2(25.0, 155.0)
const WARD_GAP := Vector2(4.0, 14.0)
const WARD_BLOCK_PAD := 2.0
const WARD_MIN_ATTACK_GAP := 0.25
const PLAYER_FEET := 15.0 * 0.85
const SHIELD_TRANSFER_PER_SEC := 60.0
const SHIELD_TRANSFER_BONUS_STEP := 100.0
const SHIELD_TRANSFER_BONUS_PER_STEP := 0.10
const SHIELD_TRANSFER_MULT_MAX := 4.0
const SHIELD_SEND_SECONDS := 0.2
const SHIELD_SYNC_SECONDS := 0.2
const RAID_PULL_RADIUS := 180.0
const RAID_RECRUIT_RADIUS := 700.0
const RAID_HIT_GAP := 52.0
const RAID_TICK := 0.5
const RAID_RECRUIT_SECONDS := 1.5
const RAID_GOAL_SPEED := 1.0
const SNEAK_HP_SHARE := 0.5
const SNEAK_LEFT_META := &"sinsi_hak"
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")

const F_COLLAPSED := 1
const F_ATTACK := 2
const F_REGEN := 4
const F_RAID := 8
const F_WARD_DOWN := 16

signal ward_changed(up: bool)
signal ward_struck(at_world: Vector2, strength: float)

static var live: HouseSiege = null

var hp: float = MAX_HP
var collapsed: bool = false
var under_attack: bool = false
var regenerating: bool = false
var raided: bool = false
var shield: float = SHIELD_BASE
var _feed_left: float = 0.0
var ward_down: bool = false
var door_pos: Vector2 = Vector2.INF
var ward_rect: Rect2 = Rect2()
var granny_hp: float = GRANNY_MAX_HP
var granny_dead: bool = false
var _granny_calm: float = 0.0
var _granny_regen_acc: float = 0.0
var ending: bool = false

const SMITHY_INTERIOR_OFFSET: Vector2 = preload("res://scripts/weapon_shop.gd").INTERIOR_OFFSET
const SMITHY_INTERIOR_RADIUS: float = 3000.0

var _inside_time: Dictionary = {}
var _sync_acc: float = 0.0
var _combat_acc: float = 0.0
var _in_combat: bool = false
var test_combat: int = -1
var granny_net_pos: Vector2 = Vector2.INF
var house_rect: Rect2 = Rect2()
var _besiegers: Array[Node2D] = []
var _besiege_tick: float = 0.0
var _besiege_topup: float = 0.0
var _besieged_once: bool = false
var _besiege_fill_tries: int = 0
var _besiege_awake: bool = true
var _gpos_acc: float = 0.0
var _raiders: Array[Node2D] = []
var _raid_tick: float = 0.0
var _raid_recruit: float = 0.0
var _raid_hitting: int = 0
var _shield_send_acc: float = 0.0
var _shield_pending: float = 0.0
var _shield_sync_acc: float = 0.0


func _enter_tree() -> void:
	live = self


func _exit_tree() -> void:
	if live == self:
		live = null


func _ready() -> void:
	name = "HouseSiege"
	if not NetworkManager.peer_needs_game_catchup.is_connected(_send_catchup):
		NetworkManager.peer_needs_game_catchup.connect(_send_catchup)


func ratio() -> float:
	return clampf(hp / MAX_HP, 0.0, 1.0)


func is_authority() -> bool:
	return not NetworkManager.net_active(self) or NetworkManager.is_host


func _process(delta: float) -> void:
	if ending:
		return
	if not is_authority():
		_flush_shield_give(delta)
		return
	if _shield_sync_acc > 0.0:
		_shield_sync_acc -= delta
		if _shield_sync_acc <= 0.0:
			_broadcast_state()
	_sync_granny_pos(delta)
	regen_granny(delta)
	_feed_left = maxf(0.0, _feed_left - delta)
	if GameManager.is_game_over or GameManager.invasion_pending:
		if under_attack or regenerating or raided:
			under_attack = false
			regenerating = false
			raided = false
			_broadcast_state()
		_inside_time.clear()
		return
	var outside: Array = _living_players(false)
	step(delta, _living_players(true), outside)
	regen_shield(delta)
	_tick_besiegers(delta, outside)
	_tick_raiders(delta, outside)


func step(delta: float, inside: Array, outside: Array) -> void:
	var live: Dictionary = {}
	var longest: float = 0.0
	for p: Node in inside:
		var id: int = p.get_instance_id()
		live[id] = true
		_inside_time[id] = float(_inside_time.get(id, 0.0)) + delta
		longest = maxf(longest, float(_inside_time[id]))
	for id in _inside_time.keys():
		if not live.has(id):
			_inside_time.erase(id)
	var was_attack: bool = under_attack
	var was_regen: bool = regenerating
	under_attack = not collapsed and longest >= GRACE_SECONDS
	regenerating = false
	if under_attack:
		damage_house(DRAIN_PER_SEC * delta)
		if collapsed:
			return
	elif inside.is_empty() and hp < MAX_HP and not raided:
		_combat_acc -= delta
		if _combat_acc <= 0.0:
			_combat_acc = COMBAT_CHECK_SECONDS
			_in_combat = _anyone_fighting(outside)
		if _in_combat:
			hp = minf(MAX_HP, hp + REGEN_PER_SEC * delta)
			regenerating = true
			if collapsed and hp >= MAX_HP * REOPEN_RATIO:
				_reopen_host()
				return
	if under_attack and not was_attack:
		attack_started.emit()
	_sync_acc += delta
	if was_attack != under_attack or was_regen != regenerating or _sync_acc >= SYNC_SECONDS:
		_broadcast_state()


func _living_players(want_inside: bool) -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	for p: Node2D in NpcActor.live_players(get_tree()):
		if p.get("is_downed") == true:
			continue
		if in_smithy(p):
			continue
		var inside: bool = bool(p.call("is_indoors_now")) if p.has_method("is_indoors_now") else p.get("is_indoors") == true
		if inside == want_inside:
			out.append(p)
	return out


static func in_smithy(p: Node) -> bool:
	return p is Node2D and (p as Node2D).global_position.distance_to(SMITHY_INTERIOR_OFFSET) < SMITHY_INTERIOR_RADIUS


static func in_house(p: Node) -> bool:
	if p == null or in_smithy(p):
		return false
	return bool(p.call("is_indoors_now")) if p.has_method("is_indoors_now") else p.get("is_indoors") == true


func _anyone_fighting(outside: Array) -> bool:
	if test_combat >= 0:
		return test_combat == 1
	if not is_inside_tree():
		return false
	for p: Node in outside:
		if not (p is Node2D):
			continue
		for e: Node in EnemyQueryScript.candidates(get_tree(), (p as Node2D).global_position, COMBAT_RADIUS):
			if is_instance_valid(e) and e.get("is_dead") != true:
				return true
	return false


const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")


func sealed() -> bool:
	return is_inside_tree() and preload("res://scripts/map_profiles.gd").castle_mode() \
			and bool(load("res://scripts/ally_tower.gd").call("base_sealed", get_tree()))


func _tick_besiegers(delta: float, outside: Array) -> void:
	if house_rect.size == Vector2.ZERO or not is_inside_tree() or preload("res://scripts/map_profiles.gd").castle_mode():
		return
	_besiege_tick -= delta
	_besiege_topup -= delta
	if _besiege_tick > 0.0:
		return
	_besiege_tick = 0.5
	var alive: Array[Node2D] = []
	for e: Node2D in _besiegers:
		if is_instance_valid(e) and e.get("is_dead") != true and not e.is_queued_for_deletion():
			alive.append(e)
	_besiegers = alive
	var center: Vector2 = house_rect.get_center()
	var awake: bool = false
	for p: Node in visible_to_creatures(outside):
		if p is Node2D and (p as Node2D).global_position.distance_to(center) <= BESIEGE_WAKE_RADIUS:
			awake = true
			break
	if (not _besieged_once or under_attack) and _besiege_topup <= 0.0:
		var want: int = BESIEGE_BASE + BESIEGE_PER_PLAYER * maxi(0, _player_count() - 1)
		var spawner: Node = get_tree().current_scene.get_node_or_null("EnemySpawner") if get_tree().current_scene != null else null
		if spawner != null and spawner.has_method("spawn_besieger"):
			var n: int = mini(want - _besiegers.size(), BESIEGE_SPAWN_PER_TICK)
			for i in n:
				var pos: Vector2 = besiege_spawn_point(center)
				if not pos.is_finite():
					continue
				var e: Node = spawner.call("spawn_besieger", pos)
				if e is Node2D:
					_besiegers.append(e)
			_besiege_fill_tries += 1
			_besieged_once = _besiegers.size() >= want or _besiege_fill_tries >= 6
			_besiege_topup = 0.5 if _besiegers.size() < want else BESIEGE_TOPUP_SECONDS
	var world: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if world == null:
		return
	for e: Node2D in _besiegers:
		var v: Variant = e.get("_ew_slot")
		var slot: int = int(v) if v != null else -1
		if slot < 0:
			continue
		if not holds_besieger(e.global_position):
			if e.has_meta("besiege_dormant"):
				world.call("set_goal", slot, 0.0, 0.0, 0.0)
				world.call("set_dormant", slot, false)
				e.remove_meta("besiege_dormant")
			continue
		var was_set: bool = e.has_meta("besiege_dormant")
		if awake:
			if not was_set or bool(e.get_meta("besiege_dormant")):
				world.call("set_goal", slot, 0.0, 0.0, 0.0)
				world.call("set_dormant", slot, false)
				e.set_meta("besiege_dormant", false)
			continue
		var t: float = float(e.get_meta("besiege_goal_t", 0.0)) - 0.5
		if not was_set or not bool(e.get_meta("besiege_dormant")) or t <= 0.0:
			world.call("set_dormant", slot, true)
			var g: Vector2 = wall_point()
			if g.is_finite():
				world.call("set_goal", slot, g.x, g.y, BESIEGE_GOAL_SPEED)
			e.set_meta("besiege_dormant", true)
			t = randf_range(3.0, 6.0)
		e.set_meta("besiege_goal_t", t)
	_besiege_awake = awake


func holds_besieger(pos: Vector2) -> bool:
	if not preload("res://scripts/map_profiles.gd").creatures_from_base():
		return true
	return house_rect.size != Vector2.ZERO and house_rect.grow(BESIEGE_HOLD).has_point(pos)


static func visible_to_creatures(players: Array) -> Array:
	return players.filter(func(p: Node) -> bool: return not HideBrushScript.is_hidden(p))


func _player_count() -> int:
	return maxi(1, NetworkManager.lobby_players.size()) if NetworkManager.net_active(self) else 1


func besiege_spawn_point(center: Vector2) -> Vector2:
	if preload("res://scripts/map_profiles.gd").creatures_from_outside():
		var spawner: Node = get_tree().current_scene.get_node_or_null("EnemySpawner") if get_tree().current_scene != null else null
		if spawner != null and spawner.has_method("outside_spawn_point"):
			return spawner.call("outside_spawn_point", center, BESIEGE_SPAWN_RING.x, BESIEGE_SPAWN_RING.y)
		return Vector2.INF
	for i in 16:
		var p: Vector2 = center + Vector2.from_angle(randf() * TAU) * randf_range(BESIEGE_SPAWN_RING.x, BESIEGE_SPAWN_RING.y)
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return Vector2.INF


func wall_point() -> Vector2:
	var r: Rect2 = house_rect
	for i in 16:
		var gap: float = randf_range(BESIEGE_WALL_GAP.x, BESIEGE_WALL_GAP.y)
		var side: int = randi() % 4
		var p: Vector2
		match side:
			0: p = Vector2(randf_range(r.position.x, r.end.x), r.position.y - gap)
			1: p = Vector2(randf_range(r.position.x, r.end.x), r.end.y + gap)
			2: p = Vector2(r.position.x - gap, randf_range(r.position.y, r.end.y))
			_: p = Vector2(r.end.x + gap, randf_range(r.position.y, r.end.y))
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return Vector2.INF


func besieger_count() -> int:
	return _besiegers.size()


func ward_up() -> bool:
	return not collapsed and not ward_down and shield > 0.0


func ward_reduction() -> float:
	return SHIELD_FEED_REDUCTION if _feed_left > 0.0 else SHIELD_DAMAGE_REDUCTION


func damage_house(amount: float) -> void:
	if amount <= 0.0 or collapsed:
		return
	if ward_up():
		shield = maxf(0.0, shield - amount * (1.0 - ward_reduction()))
		if shield <= 0.0:
			_set_ward_down(true)
		return
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		_collapse_host()


func regen_shield(delta: float) -> void:
	if collapsed or shield >= SHIELD_BASE or delta <= 0.0:
		return
	shield = minf(SHIELD_BASE, shield + SHIELD_REGEN_PER_SEC * delta)
	_check_ward_restore()


func _check_ward_restore() -> void:
	if ward_down and not collapsed and shield >= SHIELD_RESTORE:
		_set_ward_down(false)


func _set_ward_down(down: bool) -> void:
	if down == ward_down:
		return
	ward_down = down
	if is_authority():
		_broadcast_state()
	ward_changed.emit(not down)


func shield_ratio() -> float:
	return clampf(shield / SHIELD_BASE, 0.0, 1.0)


func shield_room() -> float:
	return 0.0 if collapsed else INF


func add_shield(amount: float) -> float:
	if not is_authority() or collapsed or amount <= 0.0:
		return 0.0
	shield += amount
	_feed_left = SHIELD_FEED_HOLD
	_check_ward_restore()
	if _shield_sync_acc <= 0.0:
		_shield_sync_acc = SHIELD_SYNC_SECONDS
	return amount


static func shield_transfer_rate(shield_max: float) -> float:
	var steps: float = maxf(0.0, shield_max) / SHIELD_TRANSFER_BONUS_STEP
	return SHIELD_TRANSFER_PER_SEC * minf(SHIELD_TRANSFER_MULT_MAX, 1.0 + steps * SHIELD_TRANSFER_BONUS_PER_STEP)


func give_shield(amount: float) -> void:
	if amount <= 0.0:
		return
	if is_authority():
		add_shield(amount)
		return
	_shield_pending += amount


func _flush_shield_give(delta: float) -> void:
	_shield_send_acc -= delta
	if _shield_pending <= 0.0 or _shield_send_acc > 0.0:
		return
	_shield_send_acc = SHIELD_SEND_SECONDS
	var amt: float = _shield_pending
	_shield_pending = 0.0
	if NetworkManager.net_active(self):
		_rpc_give_shield.rpc_id(1, amt)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_give_shield(amount: float) -> void:
	if not is_authority():
		return
	add_shield(clampf(amount, 0.0, SHIELD_TRANSFER_PER_SEC * SHIELD_TRANSFER_MULT_MAX * SHIELD_SEND_SECONDS * 2.0 * SHIELD_GIVE_BOOST_MAX))


func ward_box() -> Rect2:
	return ward_rect if ward_rect.size != Vector2.ZERO else house_rect


func ward_center() -> Vector2:
	var b: Rect2 = ward_box()
	return Vector2(b.get_center().x, (maxf(b.end.y, house_rect.end.y) if house_rect.size != Vector2.ZERO else b.end.y) - WARD_LIFT)


func ward_radius() -> float:
	var b: Rect2 = ward_box()
	var c: Vector2 = ward_center()
	return maxf(b.size.x * 0.5 + WARD_PAD.x, c.y - b.position.y + WARD_PAD.y)


func ward_edge_dist(pos: Vector2) -> float:
	var d: Vector2 = pos - ward_center()
	if d.y < 0.0:
		return d.length() - ward_radius()
	return Vector2(d.x, d.y / WARD_K).length() - ward_radius()


func ward_goal_point() -> Vector2:
	if house_rect.size == Vector2.ZERO:
		return Vector2.INF
	var c: Vector2 = ward_center()
	var r: float = ward_radius()
	for i in 16:
		var a: float = deg_to_rad(randf_range(WARD_ARC.x, WARD_ARC.y))
		var rr: float = r + randf_range(WARD_GAP.x, WARD_GAP.y)
		var p: Vector2 = c + Vector2(cos(a) * rr, sin(a) * rr * WARD_K)
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return door_goal_point()


func door_goal_point() -> Vector2:
	var r: Rect2 = house_rect
	if r.size == Vector2.ZERO:
		return Vector2.INF
	var dx: float = door_pos.x if door_pos.is_finite() else r.get_center().x
	for i in 16:
		var p := Vector2(dx + randf_range(-RAID_DOOR_SPREAD, RAID_DOOR_SPREAD), r.end.y + randf_range(RAID_FRONT_GAP.x, RAID_FRONT_GAP.y))
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return wall_point()


func raid_goal_point() -> Vector2:
	return ward_goal_point() if ward_up() else door_goal_point()


func raider_hitting(pos: Vector2) -> bool:
	if ward_up():
		return absf(ward_edge_dist(pos)) <= RAID_HIT_DIST
	return raid_hitting_wall(pos)


func raider_count() -> int:
	return _raiders.size()


func raider_cap() -> int:
	return RAID_BASE + RAID_PER_PLAYER * maxi(0, _player_count() - 1)


static func raid_share_ok(id: int) -> bool:
	return posmod(hash(id), 100) < RAID_SHARE_PCT


static func near_any(pos: Vector2, players: Array, radius: float) -> bool:
	for p: Node in players:
		if p is Node2D and (p as Node2D).global_position.distance_to(pos) <= radius:
			return true
	return false


func raid_hitting_wall(pos: Vector2) -> bool:
	return house_rect.size != Vector2.ZERO and house_rect.grow(RAID_HIT_GAP).has_point(pos)


func _raid_line_blocked(pos: Vector2) -> bool:
	if not preload("res://scripts/map_profiles.gd").creatures_from_base():
		return false
	var g: Vector2 = raid_goal_point()
	return g.is_finite() and preload("res://scripts/enemy_pathing.gd").line_blocked(pos, g)


func raid_eligible(e: Node) -> bool:
	if not (e is Node2D) or not is_instance_valid(e) or e.is_queued_for_deletion():
		return false
	if e.get("is_dead") == true or e.get("is_boss") == true or e.get("is_elite") == true or e.get("anchored") == true:
		return false
	if e.has_meta(&"raider") or e.has_meta(&"raid_done") or e.is_in_group(&"besiegers") or e.is_in_group(&"mission_copies"):
		return false
	var v: Variant = e.get("_ew_slot")
	if v == null or int(v) < 0:
		return false
	return raid_share_ok(e.get_instance_id())


static func creature_gap(e: Node) -> float:
	var gap: Variant = e.get("normal_attack_interval")
	return maxf(float(gap) if gap != null else 1.15, WARD_MIN_ATTACK_GAP)


static func creature_dps(e: Node) -> float:
	var dmg: Variant = e.get("contact_damage")
	if dmg == null:
		return 0.0
	return maxf(0.0, float(dmg)) / creature_gap(e)


func ward_reach(pos: Vector2) -> bool:
	return ward_up() and house_rect.size != Vector2.ZERO and absf(ward_edge_dist(pos)) <= RAID_HIT_DIST


func _strike(e: Node2D) -> void:
	if e.has_method("strike_ward"):
		e.call("strike_ward", ward_center())


func ward_blocks(pos: Vector2, margin: float = 0.0) -> bool:
	return ward_up() and house_rect.size != Vector2.ZERO and ward_edge_dist(pos) < margin


static func ward_catches(pos: Vector2, margin: float = 0.0) -> bool:
	return live != null and is_instance_valid(live) and live.is_inside_tree() and live.ward_blocks(pos, margin)


static func sheltered(p: Node) -> bool:
	return p is Node2D and is_instance_valid(p) and ward_catches((p as Node2D).global_position + Vector2(0.0, PLAYER_FEET))


static func muted(owner: Node, unit: Node = null) -> bool:
	return sheltered(owner) or (unit is Node2D and ward_catches((unit as Node2D).global_position))


static func guards(target: Node2D, attacker) -> bool:
	if target == null or not is_instance_valid(target) or not ward_catches(target.global_position + Vector2(0.0, PLAYER_FEET)):
		return false
	return not (is_instance_valid(attacker) and attacker is Node2D and ward_catches((attacker as Node2D).global_position))


static func absorb_hit(from: Vector2, amount: float) -> bool:
	if live == null or not is_instance_valid(live) or not live.is_inside_tree() or not live.ward_up():
		return false
	live.ward_struck.emit(from, 1.0)
	if live.is_authority() and not live.sealed():
		live.damage_house(amount)
	return true


static func absorb_shot(pos: Vector2, amount: float, authoritative: bool = true) -> bool:
	if not ward_catches(pos):
		return false
	live.ward_struck.emit(pos, 1.0)
	if authoritative and live.is_authority() and not live.sealed():
		live.damage_house(amount)
	return true


func block_zone() -> Vector3:
	if not ward_up() or house_rect.size == Vector2.ZERO:
		return Vector3.ZERO
	var c: Vector2 = ward_center()
	return Vector3(c.x, c.y, ward_radius() + WARD_BLOCK_PAD)


static func is_sneak(e: Node) -> bool:
	var rules: GDScript = load("res://scripts/kale_saldiri.gd")
	return str(e.get_meta(rules.get("ROLE_META"), "")) == str(rules.get("SNEAK"))


func sneak_damage(amount: float) -> void:
	if amount <= 0.0 or collapsed:
		return
	if ward_up():
		shield = maxf(0.0, shield - amount)
		if shield <= 0.0:
			_set_ward_down(true)
		return
	hp = maxf(0.0, hp - amount * SNEAK_HP_SHARE)
	if hp <= 0.0:
		_collapse_host()


func _sneak_take(e: Node) -> float:
	var rules: GDScript = load("res://scripts/kale_saldiri.gd")
	var quota: float = float(rules.get("SNEAK_QUOTA"))
	var left: float = float(e.get_meta(SNEAK_LEFT_META, quota))
	var take: float = minf(left, quota / float(rules.get("SNEAK_SECONDS")) * RAID_TICK)
	e.set_meta(SNEAK_LEFT_META, left - take)
	return take


func _vanish_sneak(e: Node) -> void:
	var nid: int = int(e.get_meta(&"network_enemy_id", 0))
	if nid > 0 and NetworkManager.net_active(self) and NetworkManager.is_host:
		NetworkManager.broadcast_enemy_vfx.rpc(nid, "death_state", {"q": 1})
	e.call("dismiss_without_reward")


func apply_raid_damage(hitting: int, dt: float, shield_dps: float = 0.0, sneak: float = 0.0) -> void:
	if sealed():
		hitting = 0
	_raid_hitting = hitting
	var was: bool = raided
	raided = (hitting > 0 or sneak > 0.0) and not collapsed
	if raided:
		if hitting > 0:
			if ward_up():
				damage_house(shield_dps * dt)
			else:
				damage_house(float(mini(hitting, RAID_HIT_CAP)) * RAID_DPS * dt)
		sneak_damage(sneak)
		if collapsed:
			raided = false
			return
	if raided and not was:
		attack_started.emit()
	if raided != was:
		_broadcast_state()


func _tick_raiders(delta: float, outside: Array) -> void:
	if not is_inside_tree():
		return
	_raid_tick -= delta
	_raid_recruit -= delta
	if _raid_tick > 0.0:
		return
	_raid_tick = RAID_TICK
	var world: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if collapsed or house_rect.size == Vector2.ZERO:
		release_all_raiders(world)
		if raided:
			apply_raid_damage(0, RAID_TICK)
		return
	var closed: bool = sealed()
	var alive: Array[Node2D] = []
	for e: Node2D in _raiders:
		if is_instance_valid(e) and e.get("is_dead") != true and not e.is_queued_for_deletion():
			if closed and not is_sneak(e):
				_release_raider(e, world)
			else:
				alive.append(e)
	_raiders = alive
	if _raid_recruit <= 0.0 and not closed:
		_raid_recruit = RAID_RECRUIT_SECONDS
		_recruit_raiders(outside)
	var seen: Array = visible_to_creatures(outside)
	var hitting: int = 0
	var sneak: float = 0.0
	var spent: Array[Node2D] = []
	var keep: Array[Node2D] = []
	for e: Node2D in _raiders:
		var pos: Vector2 = e.global_position
		if (not closed and near_any(pos, seen, RAID_PULL_RADIUS)) or _raid_line_blocked(pos):
			_release_raider(e, world)
			continue
		keep.append(e)
		var mode: int = 0 if ward_up() else 1
		if world != null and int(e.get_meta(&"raid_mode", -1)) != mode:
			var slot: int = int(e.get("_ew_slot"))
			var g: Vector2 = raid_goal_point()
			if slot >= 0 and g.is_finite():
				world.call("set_dormant", slot, true)
				world.call("set_goal", slot, g.x, g.y, RAID_GOAL_SPEED)
				e.set_meta(&"raid_mode", mode)
		if raider_hitting(pos):
			if closed:
				sneak += _sneak_take(e)
				if float(e.get_meta(SNEAK_LEFT_META, 0.0)) <= 0.0:
					spent.append(e)
			else:
				hitting += 1
			if ward_up():
				_strike(e)
	_raiders = keep
	if ward_up() and not closed:
		for e: Node2D in ward_pressers(outside):
			hitting += 1
			_strike(e)
	for e: Node2D in spent:
		_raiders.erase(e)
		_vanish_sneak(e)
	apply_raid_damage(hitting, RAID_TICK, 0.0, sneak)


func ward_pressers(players: Array) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var guarded: bool = false
	for p: Node in players:
		if p is Node2D and ward_edge_dist((p as Node2D).global_position + Vector2(0.0, PLAYER_FEET)) < 0.0:
			guarded = true
			break
	if not guarded or not is_inside_tree():
		return out
	for e: Node in EnemyQueryScript.candidates(get_tree(), ward_center(), ward_radius() * 1.2 + RAID_HIT_DIST):
		if not (e is Node2D) or not is_instance_valid(e) or e.get("is_dead") == true or e.has_meta(&"raider"):
			continue
		var d: float = ward_edge_dist((e as Node2D).global_position)
		if d >= 0.0 and d <= RAID_HIT_DIST:
			out.append(e as Node2D)
	return out


func _recruit_raiders(outside: Array) -> void:
	if get_tree().get_first_node_in_group(&"base_march") != null:
		return
	var cap: int = raider_cap()
	if _raiders.size() >= cap:
		return
	for p: Node in outside:
		if not (p is Node2D):
			continue
		for e: Node in EnemyQueryScript.candidates(get_tree(), (p as Node2D).global_position, RAID_RECRUIT_RADIUS):
			if _raiders.size() >= cap:
				return
			if not raid_eligible(e) or _raid_line_blocked((e as Node2D).global_position):
				continue
			if near_any((e as Node2D).global_position, visible_to_creatures(outside), RAID_PULL_RADIUS * 1.5):
				continue
			e.set_meta(&"raider", true)
			_raiders.append(e as Node2D)


func adopt_raider(e: Node2D) -> bool:
	if collapsed or house_rect.size == Vector2.ZERO or not is_instance_valid(e) or e.has_meta(&"raider") or (sealed() and not is_sneak(e)):
		return false
	if e.has_meta(&"raid_done"):
		e.remove_meta(&"raid_done")
	e.remove_meta(&"raid_mode")
	e.set_meta(&"raider", true)
	_raiders.append(e)
	return true


func _release_raider(e: Node2D, world: Object) -> void:
	if not is_instance_valid(e):
		return
	e.remove_meta(&"raider")
	e.remove_meta(&"raid_mode")
	e.set_meta(&"raid_done", true)
	var v: Variant = e.get("_ew_slot")
	if world != null and v != null and int(v) >= 0:
		world.call("set_dormant", int(v), false)


func release_all_raiders(world: Object = null) -> void:
	for e: Node2D in _raiders:
		_release_raider(e, world)
	_raiders.clear()


func _collapse_host() -> void:
	hp = 0.0
	shield = 0.0
	under_attack = false
	regenerating = false
	raided = false
	release_all_raiders(EnemyWorldBridgeScript.fog_world(get_tree()) if is_inside_tree() else null)
	_inside_time.clear()
	_apply_collapsed(true)


func repair(amount: float, full: bool) -> void:
	if not is_authority() or ending:
		return
	hp = MAX_HP if full else minf(MAX_HP, hp + amount)
	if collapsed and hp >= MAX_HP * REOPEN_RATIO:
		_reopen_host()
	_broadcast_state()


func _reopen_host() -> void:
	under_attack = false
	_apply_collapsed(false)


func _flags() -> int:
	return (F_COLLAPSED if collapsed else 0) | (F_ATTACK if under_attack else 0) | (F_REGEN if regenerating else 0) | (F_RAID if raided else 0) \
			| (F_WARD_DOWN if ward_down else 0)


func _broadcast_state() -> void:
	_sync_acc = 0.0
	if not NetworkManager.net_active(self) or not NetworkManager.is_host:
		return
	var f: int = _flags()
	for pid in NetworkManager.game_ready_peers():
		_rpc_state.rpc_id(int(pid), hp, f, shield)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_state(new_hp: float, flags: int, new_shield: float) -> void:
	if not NetworkManager._from_host():
		return
	apply_state(new_hp, flags, new_shield)


func freeze_for_ending(break_ward: bool) -> void:
	ending = true
	under_attack = false
	regenerating = false
	raided = false
	if break_ward and not ward_down:
		ward_down = true
		ward_changed.emit(false)


func apply_state(new_hp: float, flags: int, new_shield: float = -1.0) -> void:
	if ending:
		return
	hp = clampf(new_hp, 0.0, MAX_HP)
	if new_shield >= 0.0:
		shield = maxf(0.0, new_shield)
	var was_attack: bool = under_attack
	var was_raid: bool = raided
	under_attack = (flags & F_ATTACK) != 0
	regenerating = (flags & F_REGEN) != 0
	raided = (flags & F_RAID) != 0
	var wd: bool = (flags & F_WARD_DOWN) != 0
	if wd != ward_down:
		_set_ward_down(wd)
	if (under_attack and not was_attack) or (raided and not was_raid):
		attack_started.emit()
	var c: bool = (flags & F_COLLAPSED) != 0
	if c != collapsed:
		_apply_collapsed(c)


func _apply_collapsed(c: bool) -> void:
	if c == collapsed:
		return
	collapsed = c
	if c:
		hp = 0.0
		shield = 0.0
		if not ward_down:
			ward_down = true
			ward_changed.emit(false)
	if is_authority():
		_broadcast_state()
	collapsed_changed.emit(c)


func granny_damage(amount: float) -> void:
	if not is_authority() or granny_dead or amount <= 0.0:
		return
	_granny_calm = 0.0
	_granny_regen_acc = 0.0
	_set_granny(maxf(0.0, granny_hp - amount), granny_hp - amount <= 0.0)
	_broadcast_granny()


func granny_heal(amount: float) -> void:
	if granny_dead or amount <= 0.0:
		return
	if not is_authority():
		_rpc_heal_granny.rpc_id(1, amount)
		return
	if granny_hp >= GRANNY_MAX_HP:
		return
	_set_granny(granny_hp + amount, false)
	_broadcast_granny()


func regen_granny(delta: float) -> void:
	if granny_dead or granny_hp >= GRANNY_MAX_HP or GameManager.is_game_over:
		_granny_regen_acc = 0.0
		return
	_granny_calm += delta
	if _granny_calm < GRANNY_REGEN_DELAY:
		return
	_granny_regen_acc += delta
	if _granny_regen_acc < GRANNY_REGEN_STEP:
		return
	granny_heal(GRANNY_REGEN_PER_SEC * _granny_regen_acc)
	_granny_regen_acc = 0.0


func _broadcast_granny() -> void:
	if NetworkManager.net_active(self):
		for pid in NetworkManager.game_ready_peers():
			_rpc_granny.rpc_id(int(pid), granny_hp, granny_dead)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_heal_granny(amount: float) -> void:
	if not is_authority():
		return
	granny_heal(clampf(amount, 0.0, GRANNY_MAX_HP))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_granny(new_hp: float, dead: bool) -> void:
	if not NetworkManager._from_host():
		return
	_set_granny(new_hp, dead)


func _set_granny(new_hp: float, dead: bool) -> void:
	if granny_dead:
		return
	granny_hp = clampf(new_hp, 0.0, GRANNY_MAX_HP)
	if dead:
		granny_dead = true
		granny_hp = 0.0
		GameManager.babaanne_dead = true
	granny_hp_changed.emit(granny_hp, granny_dead)


func _sync_granny_pos(delta: float) -> void:
	if not NetworkManager.net_active(self) or not NetworkManager.is_host:
		return
	var g: Node2D = GameManager.babaanne_target
	if not is_instance_valid(g) or not g.has_method("feet_world"):
		return
	_gpos_acc += delta
	if _gpos_acc < GRANNY_POS_SECONDS:
		return
	_gpos_acc = 0.0
	var p: Vector2 = g.call("feet_world")
	for pid in NetworkManager.game_ready_peers():
		_rpc_granny_pos.rpc_id(int(pid), p)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_granny_pos(p: Vector2) -> void:
	if not NetworkManager._from_host():
		return
	granny_net_pos = p


func _send_catchup(peer_id: int) -> void:
	if not is_inside_tree() or not NetworkManager.is_host:
		return
	_rpc_state.rpc_id(peer_id, hp, _flags(), shield)
	_rpc_granny.rpc_id(peer_id, granny_hp, granny_dead)
