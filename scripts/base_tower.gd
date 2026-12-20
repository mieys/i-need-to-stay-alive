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
	"cannon": -57.0, "bar": -108.0,
}
const CASTLE_LOOK := {
	"body": preload("res://assets/kule/dusman_kale.png"), "front": preload("res://assets/kule/dusman_kale_on.png"),
	"cannon": -48.0, "bar": -126.0,
}
const CASTLE_TOWERS := 2
const CANNON_TEX: Texture2D = preload("res://assets/kule/top.png")
const MapColorGradeScript := preload("res://scripts/map_color_grade.gd")
const SmokeScene: PackedScene = preload("res://scenes/fx_korsan_puff_smoke.tscn")
const RangeRingScript := preload("res://scripts/kule_menzili.gd")
const AGGRESSOR_META := &"kale_saldirgan_msec"
const SOLDIER_GROUPS: Array[StringName] = [&"player_allies", &"ally_soldiers"]

const MISSION_ID := 900003
const GROUP := "base_towers"
const MAX_HEALTH := 400000.0
const RANGE := 240.0
const FIRE_GAP := 2.0
const DAMAGE_BASE := 75.0
const DAMAGE_PER_TIER := 25.0
const MAX_DAMAGE_TIER := 10
const RELEASE_DELAY := 0.1
const LEAD_SHARE := 0.7
const LEAD_MAX := 120.0
const DEATH_GOLD := 150
const MUZZLE_X := -16.0
const MUZZLE_LIFT := -3.0
const RECOIL := 3.0
const SMOKE_SCALE := 0.7
const HIT_TINT := Color(1.0, 0.85, 0.6)
const DEATH_TINT := Color(0.8, 0.82, 0.9)

var _tower: Sprite2D = null
var _cannon: Sprite2D = null
var _front: Sprite2D = null
var _cannon_at: Vector2 = Vector2(0.0, ROAD_LOOK["cannon"])
var _cd: float = 1.0
var _pending: float = -1.0
var _pending_dir: Vector2 = Vector2.ZERO
var _shot_damage: float = 0.0
var _ring: Node2D = null


static func spawn_for_map(tree: SceneTree, host: bool) -> Array:
	var out: Array = []
	if tree == null or tree.current_scene == null or not tree.get_nodes_in_group(GROUP).is_empty():
		return out
	var list: Array = preload("res://scripts/map_profiles.gd").current().get("kuleler", [])
	for i in list.size():
		var t: Node2D = (load("res://scripts/base_tower.gd") as GDScript).new()
		t.name = "UsKulesi_%d" % i
		tree.current_scene.add_child(t)
		t.global_position = list[i]
		t.call("setup", MISSION_ID, i, scaled_health(GameManager.difficulty), 0.0, host)
		out.append(t)
	return out


static func find(tree: SceneTree, idx: int) -> Node:
	for t: Node in tree.get_nodes_in_group(GROUP):
		if int(t.get("target_index")) == idx and t.get("is_dead") != true:
			return t
	return null


static func scaled_health(level: int) -> float:
	return MAX_HEALTH * DifficultyScript.hp_mult(level)


static func damage_for_tier(tier: int) -> float:
	return DAMAGE_BASE + DAMAGE_PER_TIER * float(maxi(1, tier) - 1)


static func muzzle_offset(dir: Vector2, cannon_y: float = ROAD_LOOK["cannon"]) -> Vector2:
	return Vector2(-MUZZLE_X if dir.x > 0.0 else MUZZLE_X, cannon_y + MUZZLE_LIFT)


static func look_for(idx: int) -> Dictionary:
	return CASTLE_LOOK if idx < CASTLE_TOWERS else ROAD_LOOK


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
	super.setup(mid, idx, p_max_health, p_max_shield, simulated)
	_cd = 1.0 + FIRE_GAP * 0.5 * float(idx)
	_apply_look()


func take_host_role() -> void:
	_is_host_simulated = true


func _build_visual() -> void:
	_tower = Sprite2D.new()
	_tower.material = MapColorGradeScript.stone_material()
	add_child(_tower)
	_cannon = Sprite2D.new()
	_cannon.texture = CANNON_TEX
	_cannon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_cannon)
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
	_cannon_at = Vector2(0.0, look["cannon"])
	_cannon.position = _cannon_at
	bar_offset = look["bar"]
	if _overhead_bar != null:
		_overhead_bar.call("set_offset", bar_offset)


func muzzle_point(dir: Vector2 = Vector2.LEFT) -> Vector2:
	return global_position + muzzle_offset(dir, _cannon_at.y)


func play_shot(dir: Vector2) -> void:
	if is_dead:
		return
	if _cannon != null:
		_cannon.flip_h = dir.x > 0.0
	_pending = RELEASE_DELAY
	_pending_dir = dir


func _process(delta: float) -> void:
	LookScript.animate(_tower, target_index)
	LookScript.animate(_front, target_index)
	if _pending < 0.0 or is_dead:
		return
	_pending -= delta
	if _pending >= 0.0:
		return
	_pending = -1.0
	_release(_pending_dir)


func _recoil(dir: Vector2) -> void:
	if _cannon == null:
		return
	var back: float = -RECOIL if dir.x > 0.0 else RECOIL
	_cannon.position = _cannon_at
	var tw := _cannon.create_tween()
	tw.tween_property(_cannon, "position", _cannon_at + Vector2(back, 0), 0.05)
	tw.tween_property(_cannon, "position", _cannon_at, 0.22)


func _smoke(at: Vector2) -> void:
	var fx: Node2D = SmokeScene.instantiate()
	get_tree().current_scene.add_child(fx)
	fx.global_position = at
	fx.scale *= SMOKE_SCALE


func _release(dir: Vector2) -> void:
	var root: Node = get_tree().current_scene if is_inside_tree() else null
	if root == null:
		return
	_recoil(dir)
	_smoke(muzzle_point(dir))
	var proj: Node2D = EnemyProjectileScene.instantiate()
	proj.set("direction", dir)
	proj.set("style", ProjectileScript.STYLE_CANNON)
	proj.set("damage", _shot_damage)
	proj.set("source", self)
	if not _is_host_simulated:
		proj.set_meta("network_spawned", true)
	root.add_child(proj)
	proj.global_position = muzzle_point(dir)


func _host_tick(delta: float) -> void:
	_cd -= delta
	if _cd > 0.0 or _pending >= 0.0:
		return
	var target: Node2D = pick_target()
	if target == null:
		_cd = 0.25
		return
	_cd = FIRE_GAP
	var origin: Vector2 = muzzle_point()
	var aim: Vector2 = lead_point(target, origin)
	var dir: Vector2 = (aim - origin).normalized()
	if dir == Vector2.ZERO:
		return
	_shot_damage = damage_for_tier(_current_tier())
	play_shot(dir)
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_tower_shot.rpc(target_index, dir)


func pick_target() -> Node2D:
	var bodies: Array = []
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p != null:
		bodies.append(local_p)
	bodies.append_array(get_tree().get_nodes_in_group("remote_players"))
	var aggressor: Node2D = null
	var near_player: Node2D = null
	var soldier: Node2D = null
	var now: int = Time.get_ticks_msec()
	for b: Node in bodies:
		if not _can_shoot(b):
			continue
		if now < int(b.get_meta(AGGRESSOR_META, 0)):
			aggressor = _nearer(aggressor, b as Node2D)
		near_player = _nearer(near_player, b as Node2D)
	if aggressor != null:
		return aggressor
	for g: StringName in SOLDIER_GROUPS:
		for a: Node in get_tree().get_nodes_in_group(g):
			if a.get("taunt_only") != true and _can_shoot(a):
				soldier = _nearer(soldier, a as Node2D)
	return soldier if soldier != null else near_player


func _can_shoot(b: Node) -> bool:
	if not (b is Node2D) or not is_instance_valid(b) or b.get("is_dead") == true or b.get("is_downed") == true:
		return false
	if HideBrushScript.is_hidden(b):
		return false
	return (b as Node2D).global_position.distance_to(global_position) <= RANGE


func _nearer(a: Node2D, b: Node2D) -> Node2D:
	if a == null or b.global_position.distance_to(global_position) < a.global_position.distance_to(global_position):
		return b
	return a


static func target_velocity(t: Node) -> Vector2:
	var v: Variant = t.get("_network_velocity")
	if v is Vector2:
		return v
	v = t.get("velocity")
	return v if v is Vector2 else Vector2.ZERO


static func lead_point(t: Node2D, origin: Vector2) -> Vector2:
	var p: Vector2 = t.global_position
	var flight: float = RELEASE_DELAY + p.distance_to(origin) / ProjectileScript.CANNON_SPEED
	var lead: Vector2 = target_velocity(t) * flight * LEAD_SHARE
	return p + lead.limit_length(LEAD_MAX)


func _current_tier() -> int:
	var spawner: Node = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner != null and spawner.has_method("_current_tier"):
		return clampi(int(spawner.call("_current_tier")), 1, MAX_DAMAGE_TIER)
	return 1


func _on_hit_host(_amount: float) -> void:
	pass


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
	var tree: SceneTree = get_tree()
	for i in range(4):
		var off := Vector2(randf_range(-30.0, 30.0), randf_range(-110.0, 0.0))
		spawn_burst(tree, global_position + off, DEATH_TINT, 1.6)
	CameraShakeScript.add(0.6)
