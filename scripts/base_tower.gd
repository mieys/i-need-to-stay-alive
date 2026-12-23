extends "res://scripts/mission_target.gd"


const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const ProjectileScript := preload("res://scripts/enemy_projectile.gd")
const EnemyProjectileScene: PackedScene = preload("res://scenes/enemy_projectile.tscn")
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const DifficultyScript := preload("res://scripts/difficulty.gd")
const KillGoldScript := preload("res://scripts/kill_gold.gd")
const GoldDropScene: PackedScene = preload("res://scenes/gold_drop.tscn")
const LookScript := preload("res://scripts/kule_gorsel.gd")
const ROAD_LOOK := {
	"body": preload("res://assets/kule/dusman_yol.png"), "front": preload("res://assets/kule/dusman_yol_on.png"),
	"rail": -46.0, "bar": -108.0,
}
const CASTLE_LOOK := {
	"body": preload("res://assets/kule/dusman_kale.png"), "front": preload("res://assets/kule/dusman_kale_on.png"),
	"rail": -37.0, "bar": -126.0,
}
const CASTLE_TOWERS := 2
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const LichScript := preload("res://scripts/kule_lichi.gd")
const MapColorGradeScript := preload("res://scripts/map_color_grade.gd")
const RangeRingScript := preload("res://scripts/kule_menzili.gd")
const MarkScript := preload("res://scripts/kule_hedef_isareti.gd")
const SOLDIER_GROUPS: Array[StringName] = [&"player_allies", &"ally_soldiers"]
const UNTOUCHABLE_FLAGS: Array[String] = ["is_dead", "is_downed", "is_invisible", "is_indoors", "is_in_merchant_zone", "in_limbo"]
const UNTOUCHABLE_CHECKS: Array[String] = ["is_invisible_now", "is_leap_untargetable", "is_untouchable_now"]

const MISSION_ID := 900003
const GROUP := "base_towers"
const MAX_HEALTH := 400000.0
const ROAD_HEALTH: Array[float] = [24000.0, 72000.0, 200000.0]
const SHIELD_OF_HEALTH := 0.25
const BAR_DROP := 9.0
const SHIELD_SHARE := 0.7
const SHIELD_WAIT := 8.0
const SHIELD_REGEN := 0.02
const BarScript := preload("res://scripts/kule_bari.gd")
const LOCK_TINT := Color(0.62, 0.64, 0.74)
const LOCK_EVERY := 0.2
const RANGE := 240.0
const FIRE_GAP := 1.0
const SHOT_SHARE := 0.15
const CC_KINDS: Array[String] = ["stun", "freeze", "slow"]
const MARK_SECONDS := FIRE_GAP + 0.35
const RELEASE_DELAY := LichScript.CAST_SECONDS
const RESOLVE_REACH := 64.0
const DEATH_GOLD := 150
const HIT_TINT := Color(1.0, 0.85, 0.6)
const DEATH_TINT := Color(0.8, 0.82, 0.9)

var _tower: Sprite2D = null
var _lich: Sprite2D = null
var _front: Sprite2D = null
var _rail: float = ROAD_LOOK["rail"]
var _cd: float = 1.0
var _pending: float = -1.0
var _pending_at: Vector2 = Vector2.ZERO
var _pending_foe: Node2D = null
var _focus: Node2D = null
var _shot_damage: float = 0.0
var _ring: Node2D = null
var _mark: Node2D = null
var _lock_wait: float = 0.0
var _unhit: float = SHIELD_WAIT
var _seen_shield: float = 0.0


static func spawn_for_map(tree: SceneTree, host: bool) -> Array:
	var out: Array = []
	if tree == null or tree.current_scene == null or not tree.get_nodes_in_group(GROUP).is_empty():
		return out
	var list: Array = MapProfilesScript.current().get("kuleler", [])
	for i in list.size():
		var t: Node2D = (load("res://scripts/base_tower.gd") as GDScript).new()
		t.name = "UsKulesi_%d" % i
		tree.current_scene.add_child(t)
		t.global_position = list[i]
		var hp: float = health_for(i, GameManager.difficulty, crowd())
		t.call("setup", MISSION_ID, i, hp, hp * SHIELD_OF_HEALTH if MapProfilesScript.single_road() else 0.0, host)
		out.append(t)
	return out


static func find(tree: SceneTree, idx: int) -> Node:
	for t: Node in tree.get_nodes_in_group(GROUP):
		if int(t.get("target_index")) == idx and t.get("is_dead") != true:
			return t
	return null


static func scaled_health(level: int) -> float:
	return MAX_HEALTH * DifficultyScript.hp_mult(level)


static func health_for(idx: int, level: int, players: int) -> float:
	if not MapProfilesScript.single_road():
		return scaled_health(level)
	return ROAD_HEALTH[clampi(idx, 0, ROAD_HEALTH.size() - 1)] * DifficultyScript.hp_mult(level) * crowd_mult(players)


static func front_index(tree: SceneTree) -> int:
	var best: int = -1
	for t: Node in tree.get_nodes_in_group(GROUP):
		if t.get("is_dead") != true and not t.is_queued_for_deletion() and (best < 0 or int(t.get("target_index")) < best):
			best = int(t.get("target_index"))
	return best


func refresh_lock() -> void:
	set_locked(MapProfilesScript.single_road() and front_index(get_tree()) < target_index)


func set_locked(on: bool) -> void:
	super.set_locked(on)
	for s: Sprite2D in [_tower, _lich, _front]:
		if s != null:
			s.modulate = LOCK_TINT if locked else Color.WHITE


func fall_silently() -> void:
	is_dead = true
	queue_free()


static func shot_damage(target_max_health: float, level: int) -> float:
	return maxf(1.0, target_max_health * SHOT_SHARE * DifficultyScript.dmg_mult(level))


static func muzzle_offset(dir: Vector2, rail: float = ROAD_LOOK["rail"]) -> Vector2:
	return LichScript.tip_for(dir) + Vector2(0.0, rail)


static func look_for(idx: int) -> Dictionary:
	return CASTLE_LOOK if idx < CASTLE_TOWERS and not MapProfilesScript.single_road() else ROAD_LOOK


func _init() -> void:
	_body_radius = 24.0
	block_radius = 22.0
	bar_offset = ROAD_LOOK["bar"]
	dmg_spawn_offset = Vector2(0, -70)


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	call_deferred("_build_range_ring")


func _build_range_ring() -> void:
	if is_dead or not is_inside_tree() or get_tree().current_scene == null:
		return
	_ring = RangeRingScript.new()
	_ring.set("radius", RANGE)
	var ground: Node = get_tree().current_scene.get_node_or_null("Harita/Yer")
	(ground if ground != null else get_tree().current_scene).add_child(_ring)
	_ring.global_position = global_position
	tree_exiting.connect(_drop_range_ring)


func _drop_range_ring() -> void:
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null


func setup(mid: int, idx: int, p_max_health: float, p_max_shield: float, simulated: bool) -> void:
	hit_cap_share = STRUCTURE_HIT_SHARE if MapProfilesScript.single_road() else 0.0
	super.setup(mid, idx, p_max_health, p_max_shield, simulated)
	_cd = 1.0 + FIRE_GAP * 0.5 * float(idx)
	_apply_look()


func _make_bar() -> CanvasItem:
	var bar: Control = BarScript.new()
	bar.set("bar_w", BarScript.FOE_W)
	return bar


func _place_bar() -> void:
	_overhead_bar.call("place_above", bar_offset + BAR_DROP)


func _shield_share() -> float:
	return SHIELD_SHARE


func _refresh_bar() -> void:
	super._refresh_bar()
	if shield < _seen_shield and _overhead_bar != null:
		_overhead_bar.call("pulse")
	_seen_shield = shield


func _regen_shield(delta: float) -> void:
	_unhit += delta
	if _unhit < SHIELD_WAIT or shield >= max_shield:
		return
	shield = minf(max_shield, shield + max_shield * SHIELD_REGEN * delta)
	_state_dirty = true
	_refresh_bar()


func set_shield_ratio(ratio: float) -> void:
	shield = max_shield * clampf(ratio, 0.0, 1.0)
	_state_dirty = true
	_refresh_bar()


func take_host_role() -> void:
	_is_host_simulated = true


func _build_visual() -> void:
	_tower = Sprite2D.new()
	_tower.material = MapColorGradeScript.stone_material()
	add_child(_tower)
	_lich = LichScript.new()
	add_child(_lich)
	_front = Sprite2D.new()
	_front.material = _tower.material
	add_child(_front)
	_apply_look()


func _apply_look() -> void:
	if _tower == null:
		return
	var look: Dictionary = look_for(target_index)
	LookScript.dress(_tower, look["body"])
	LookScript.dress(_front, look["front"])
	_rail = look["rail"]
	_lich.position = Vector2(0.0, _rail)
	_lich.call("setup", target_index)
	bar_offset = look["bar"]
	if _overhead_bar != null:
		_place_bar()


func muzzle_point(dir: Vector2 = Vector2.LEFT) -> Vector2:
	return global_position + muzzle_offset(dir, _rail)


func play_shot(at: Vector2, foe: Node2D = null) -> void:
	if is_dead:
		return
	if _lich != null:
		_lich.call("cast", _shot_dir(at))
	_pending = RELEASE_DELAY
	_pending_at = at
	_pending_foe = foe
	_mark_target(foe)


func _mark_target(foe: Node2D) -> void:
	if foe == null or not (foe.is_in_group("player") or foe.is_in_group("remote_players")):
		if _mark != null:
			_mark.call("clear")
		return
	if _mark == null:
		var root: Node = get_tree().current_scene if is_inside_tree() else null
		if root == null:
			return
		_mark = MarkScript.new()
		_mark.set("tower", self)
		root.add_child(_mark)
		tree_exiting.connect(_mark.queue_free)
	_mark.call("aim", foe, MARK_SECONDS)


func _shot_dir(at: Vector2) -> Vector2:
	return (at - muzzle_point(at - global_position)).normalized()


func _process(delta: float) -> void:
	LookScript.animate(_tower, target_index)
	LookScript.animate(_front, target_index)
	_lock_wait -= delta
	if _lock_wait <= 0.0 and not is_dead:
		_lock_wait = LOCK_EVERY
		refresh_lock()
	if _pending < 0.0 or is_dead:
		return
	_pending -= delta
	if _pending >= 0.0:
		return
	_pending = -1.0
	_release()


func _release() -> void:
	var root: Node = get_tree().current_scene if is_inside_tree() else null
	if root == null:
		return
	var proj: Node2D = EnemyProjectileScene.instantiate()
	var foe: Node2D = null
	if is_instance_valid(_pending_foe) and _pending_foe.get("is_dead") != true:
		foe = _pending_foe
		_pending_at = ProjectileScript.aim_point(foe)
	var dir: Vector2 = _shot_dir(_pending_at)
	proj.set("direction", dir)
	proj.set("single", true)
	proj.set("lock", foe)
	proj.set("lock_at", _pending_at)
	proj.set("style", ProjectileScript.STYLE_CRIMSON)
	proj.set("damage", _shot_damage)
	proj.set("source", self)
	if not _is_host_simulated:
		proj.set_meta("network_spawned", true)
	root.add_child(proj)
	proj.global_position = muzzle_point(dir)


func _host_tick(delta: float) -> void:
	_regen_shield(delta)
	if not is_instance_valid(_focus) or not _can_shoot(_focus):
		_focus = null
	_cd -= delta
	if _cd > 0.0 or _pending >= 0.0:
		return
	var target: Node2D = pick_target()
	if target == null:
		_cd = 0.25
		return
	_cd = FIRE_GAP
	_shot_damage = shot_damage(_max_health_of(target), GameManager.difficulty)
	var at: Vector2 = ProjectileScript.aim_point(target)
	play_shot(at, target)
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_tower_shot.rpc(target_index, _peer_of(target), at)


static func _max_health_of(body: Node) -> float:
	var v: Variant = body.get("max_health")
	return float(v) if v != null else 100.0


func pick_target() -> Node2D:
	if is_instance_valid(_focus) and _can_shoot(_focus):
		return _focus
	_focus = null
	var home: Vector2 = MapProfilesScript.current().get("dogus", global_position + Vector2.LEFT)
	var toward: Vector2 = (global_position - home).normalized()
	var best: float = -INF
	for b: Node in _bodies():
		if not _can_shoot(b):
			continue
		var ahead: float = ((b as Node2D).global_position - global_position).dot(toward)
		if ahead > best:
			best = ahead
			_focus = b as Node2D
	return _focus


func _bodies() -> Array:
	var out: Array = []
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p != null:
		out.append(local_p)
	out.append_array(get_tree().get_nodes_in_group("remote_players"))
	for g: StringName in SOLDIER_GROUPS:
		for a: Node in get_tree().get_nodes_in_group(g):
			if a.get("taunt_only") != true:
				out.append(a)
	return out


func _can_shoot(b: Node) -> bool:
	if not (b is Node2D) or not is_instance_valid(b):
		return false
	for flag: String in UNTOUCHABLE_FLAGS:
		if b.get(flag) == true:
			return false
	for check: String in UNTOUCHABLE_CHECKS:
		if b.has_method(check) and bool(b.call(check)):
			return false
	if HideBrushScript.is_hidden(b):
		return false
	return (b as Node2D).global_position.distance_to(global_position) <= RANGE


func _peer_of(t: Node) -> int:
	if t.is_in_group("remote_players"):
		return int(t.get("peer_id"))
	return multiplayer.get_unique_id() if t.is_in_group("player") else 0


func resolve_target(peer: int, at: Vector2) -> Node2D:
	if peer > 0:
		if multiplayer.has_multiplayer_peer() and peer == multiplayer.get_unique_id():
			return get_tree().get_first_node_in_group("player") as Node2D
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			if int(rp.get("peer_id")) == peer:
				return rp as Node2D
		return null
	var best: Node2D = null
	var best_d: float = RESOLVE_REACH
	for g: StringName in SOLDIER_GROUPS:
		for a: Node in get_tree().get_nodes_in_group(g):
			if not (a is Node2D) or a.get("is_dead") == true:
				continue
			var d: float = at.distance_to(ProjectileScript.aim_point(a as Node2D))
			if d < best_d:
				best_d = d
				best = a as Node2D
	return best


func apply_element(kind: String, p: Dictionary) -> void:
	if kind not in CC_KINDS:
		super(kind, p)


func _on_hit_host(_amount: float) -> void:
	_unhit = 0.0


func _die() -> void:
	if is_dead:
		return
	if _is_host_simulated:
		_drop_gold()
	super._die()


func _drop_gold() -> void:
	if GameManager.debug_no_drops:
		return
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var amount: int = KillGoldScript.scale_amount(DEATH_GOLD)
	var drop: Node2D = GoldDropScene.instantiate()
	drop.set("amount", amount)
	drop.global_position = global_position + Vector2(0, 10)
	if NetworkManager.net_active(self):
		var drop_id: int = NetworkManager._gen_drop_id()
		drop.set_meta("drop_network_id", drop_id)
		NetworkManager.broadcast_drop.rpc("gold", drop.global_position, amount, drop_id)
	root.call_deferred("add_child", drop)


func _on_death_fx() -> void:
	BalanceLogScript.note_structure("tower", target_index)
	var tree: SceneTree = get_tree()
	for i in range(4):
		var off := Vector2(randf_range(-30.0, 30.0), randf_range(-110.0, 0.0))
		spawn_burst(tree, global_position + off, DEATH_TINT, 1.6)
	CameraShakeScript.add(0.6)
