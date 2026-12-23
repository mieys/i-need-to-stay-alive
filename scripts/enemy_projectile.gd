extends Node2D

const EnemyTime := preload("res://scripts/enemy_time.gd")
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const PembeWall := preload("res://scripts/pembe_wall.gd")
const KalkanGuard := preload("res://scripts/kalkan_guard.gd")
const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const ShieldBubbleHit := preload("res://scripts/shield_bubble_hit.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")


const HIT_RADIUS := 8.0
const TARGET_LAYER_MASK := 2
const ProjectileRangeScript := preload("res://scripts/projectile_range.gd")
const LIFETIME := 3.0
const ImpactScript: GDScript = preload("res://scripts/fx_enemy_bolt_impact.gd")
const LichFlame := preload("res://scripts/lich_soul_flame.gd")
const LichImpactScript: GDScript = preload("res://scripts/fx_lich_flame_impact.gd")
const LichEmberLayerScript: GDScript = preload("res://scripts/lich_ember_layer.gd")
const EMBER_EVERY := 13.0
const EMBER_EVERY_SMALL := 30.0
const WALL_IGNORE_TIME := 0.08
const STYLE_CRIMSON := 3
const AIM_LIFT := 14.0
const LOCK_BOOST_AFTER := 0.6
const LOCK_BOOST := 2.0
const CRIMSON_SPEED := 300.0
static var _forest_layer: TileMapLayer = null
static var _forest_inv: Transform2D = Transform2D.IDENTITY

@export var speed: float = 208.0
var direction: Vector2 = Vector2.RIGHT
var damage: float = 10.0
var source: Node2D = null
var tint: Color = Color(1.0, 0.55, 0.15, 1.0)
var homing: bool = false
var single: bool = false
var lock: Node2D = null
var lock_at: Vector2 = Vector2.ZERO
var style: int = 0
var _life: float = 0.0
var _flame: Sprite2D = null
var _ember_acc: float = 0.0
var _ember_every: float = EMBER_EVERY
static var _ember_layer: Node2D = null

@onready var visual = $Visual

static var _cache_frame: int = -1
static var _targets: Array = []
static var _dome_owners: Array = []
static var _ward_owners: Array = []
static var _guard_owners: Array = []
static var _bubble_owners: Array = []
const WARD_BLOCK_SCENE_PATH := "res://scenes/fx_evo_talon_block.tscn"
static var _ward_block_scene: PackedScene = null


func _ready() -> void:
	PhysicsInterp.opt_in(self)
	add_to_group("enemy_projectiles")
	add_to_group(KalkanGuard.GROUP)
	if style == STYLE_CRIMSON:
		speed = CRIMSON_SPEED
	if style != LichFlame.STYLE_ORB:
		if visual:
			remove_child(visual)
			visual.free()
			visual = null
		_flame = LichFlame.new()
		add_child(_flame)
		_flame.setup(direction, style == LichFlame.STYLE_SMALL, style == STYLE_CRIMSON)
		_ember_every = (EMBER_EVERY_SMALL if style == LichFlame.STYLE_SMALL else EMBER_EVERY) * randf_range(0.6, 1.4)
	elif visual:
		visual.glow_color = tint
		visual.direction = direction
		visual.queue_redraw()


static func _refresh_cache(tree: SceneTree) -> void:
	var frame: int = Engine.get_physics_frames()
	if frame == _cache_frame:
		return
	_cache_frame = frame
	_forest_layer = GameManager.get_forest_layer()
	if _forest_layer != null:
		_forest_inv = _forest_layer.global_transform.affine_inverse()
	_targets.clear()
	_dome_owners.clear()
	_ward_owners.clear()
	_guard_owners.clear()
	_bubble_owners.clear()
	var bodies: Array = []
	var local_p: Node = tree.get_first_node_in_group("player")
	if local_p:
		bodies.append(local_p)
	bodies.append_array(tree.get_nodes_in_group("remote_players"))
	bodies.append_array(tree.get_nodes_in_group("player_allies"))
	var granny: Node2D = GameManager.babaanne_target
	if is_instance_valid(granny) and granny.is_inside_tree() and granny.get("is_dead") != true:
		_targets.append([granny, granny.global_position, 10.0])
	for b in bodies:
		if not is_instance_valid(b):
			continue
		if "paladin_zone_active" in b and b.get("paladin_zone_active") == true:
			_dome_owners.append(b)
		if b.has_method("get_talon_ward_radius"):
			var ward_r: float = float(b.call("get_talon_ward_radius"))
			if ward_r > 0.0:
				_ward_owners.append([b, ward_r])
		if KalkanGuard.guard_dir(b) != Vector2.ZERO:
			_guard_owners.append(b)
		if not b.is_in_group("player_allies"):
			var bubble_r: float = ShieldBubbleHit.radius_of(b)
			if bubble_r > 0.0:
				_bubble_owners.append([b, ShieldBubbleHit.center_of(b as Node2D), bubble_r])
		if b.is_in_group(&"player_decoys"):
			if b.get("is_dead") != true:
				_targets.append([b, (b as Node2D).global_position, float(b.PROJECTILE_HIT_RADIUS)])
			continue
		if not (b is CollisionObject2D) or ((b as CollisionObject2D).collision_layer & TARGET_LAYER_MASK) == 0:
			continue
		for c in (b as Node).get_children():
			var cs := c as CollisionShape2D
			if cs == null or cs.disabled or cs.shape == null:
				continue
			var r: float
			if cs.shape is CircleShape2D:
				r = (cs.shape as CircleShape2D).radius
			else:
				r = cs.shape.get_rect().size.length() * 0.5
			r *= absf(cs.global_scale.x)
			_targets.append([b, cs.global_position, r])


func _physics_process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_life += delta
	if not single and (_life >= LIFETIME or not ProjectileRangeScript.within(self)):
		queue_free()
		return
	if homing:
		var player := get_tree().get_first_node_in_group("player")
		if player and is_instance_valid(player):
			direction = (player.global_position - global_position).normalized()
			if _flame != null:
				_flame.set_direction(direction)
	var prev_pos: Vector2 = global_position
	var arrived: bool = false
	if single:
		arrived = _chase_lock(delta)
	else:
		position += direction * speed * delta
	if _flame != null:
		_flame.advance(delta)
		_tick_embers(delta)
	_refresh_cache(get_tree())
	if style != STYLE_CRIMSON and _life >= WALL_IGNORE_TIME and _forest_layer != null and is_instance_valid(_forest_layer) 			and _forest_layer.get_cell_source_id(_forest_layer.local_to_map(_forest_inv * global_position)) != -1:
		_spawn_impact()
		queue_free()
		return

	for p in _dome_owners:
		if is_instance_valid(p) and PaladinDome.contains(p.global_position, float(p.get("paladin_zone_radius")), global_position):
			if not get_meta("network_spawned", false):
				PaladinDome.absorb_ranged_hit(p, damage, source)
			queue_free()
			return
	var pw: Node2D = PembeWall.absorbing_wall(get_tree(), prev_pos, global_position, HIT_RADIUS)
	if pw != null:
		PembeWall.absorb_shot(pw, self, damage, not get_meta("network_spawned", false))
		_spawn_impact()
		queue_free()
		return
	for w in _ward_owners:
		if is_instance_valid(w[0]) and global_position.distance_to((w[0] as Node2D).global_position) <= float(w[1]):
			_spawn_ward_block()
			queue_free()
			return

	for g in _guard_owners:
		if is_instance_valid(g):
			KalkanGuard.guard_shot(g, self)

	if GameManager.merchant_zone_active and global_position.distance_to(GameManager.merchant_zone_pos) <= GameManager.MERCHANT_ZONE_RADIUS:
		queue_free()
		return
	if HouseSiege.absorb_shot(global_position, damage, not get_meta("network_spawned", false)):
		queue_free()
		return

	for bb in _bubble_owners:
		if single and bb[0] != lock:
			continue
		var reach_b: float = float(bb[2]) + HIT_RADIUS
		if is_instance_valid(bb[0]) and global_position.distance_squared_to(bb[1]) <= reach_b * reach_b:
			ShieldBubbleHit.impact(bb[0], global_position)
			if not get_meta("network_spawned", false):
				AbilitiesScript.deal_special_damage(bb[0], damage, source, "projectile")
			_spawn_impact()
			queue_free()
			return

	if single:
		if arrived:
			_arrive()
		return

	for t in _targets:
		var reach: float = HIT_RADIUS + float(t[2])
		if global_position.distance_squared_to(t[1]) <= reach * reach and is_instance_valid(t[0]):
			if _on_body_hit(t[0]):
				return


static func aim_point(n: Node2D) -> Vector2:
	for c: Node in n.get_children():
		if c is CollisionShape2D:
			return (c as Node2D).global_position
	return n.global_position + Vector2(0.0, -AIM_LIFT)


func _chase_lock(delta: float) -> bool:
	if is_instance_valid(lock) and lock.get("is_dead") != true:
		lock_at = aim_point(lock)
	var to: Vector2 = lock_at - global_position
	var step: float = speed * (1.0 + maxf(0.0, _life - LOCK_BOOST_AFTER) * LOCK_BOOST) * delta
	if to.length() <= step + HIT_RADIUS:
		global_position = lock_at
		return true
	direction = to.normalized()
	global_position += direction * step
	if _flame != null:
		_flame.set_direction(direction)
	return false


func _arrive() -> void:
	if is_instance_valid(lock) and lock.get("is_dead") != true and _on_body_hit(lock):
		return
	_spawn_impact()
	queue_free()


func _on_body_hit(body: Node) -> bool:
	if get_meta("network_spawned", false):
		_spawn_impact()
		queue_free()
		return true
	var is_target: bool = body.is_in_group("player") or body.is_in_group("player_allies") or body.is_in_group("remote_players") \
			or body == GameManager.babaanne_target
	if is_target and body.has_method("take_damage"):
		body.take_damage(damage, source if is_instance_valid(source) else null)
		_spawn_impact()
		queue_free()
		return true
	return false


func _tick_embers(delta: float) -> void:
	_ember_acc += speed * delta
	if _ember_acc < _ember_every:
		return
	_ember_acc = 0.0
	var small: bool = style == LichFlame.STYLE_SMALL
	_ember_every = (EMBER_EVERY_SMALL if small else EMBER_EVERY) * randf_range(0.6, 1.4)
	if not is_visible_in_tree():
		return
	var layer: Node2D = _get_ember_layer(get_tree())
	if layer == null:
		return
	var back: Vector2 = -direction * (4.0 if small else 7.0)
	layer.add(global_position + back + Vector2(randf_range(-2.0, 2.0), randf_range(-2.5, 2.5)),
			Vector2(randf_range(-3.0, 3.0), randf_range(-17.0, -9.0)), randf_range(0.35, 0.6), style == STYLE_CRIMSON)


static func _get_ember_layer(tree: SceneTree) -> Node2D:
	if _ember_layer != null and is_instance_valid(_ember_layer) and _ember_layer.is_inside_tree():
		return _ember_layer
	var scene: Node = tree.current_scene
	if scene == null:
		return null
	_ember_layer = LichEmberLayerScript.new()
	scene.add_child(_ember_layer)
	return _ember_layer


func _spawn_impact() -> void:
	if get_tree().current_scene == null:
		return
	var fx: Node2D
	if style != LichFlame.STYLE_ORB:
		fx = LichImpactScript.new()
		fx.set("small", style == LichFlame.STYLE_SMALL)
		fx.set("crimson", style == STYLE_CRIMSON)
		fx.set("color", tint)
	else:
		fx = Node2D.new()
		fx.set_script(ImpactScript)
		fx.set("color", tint)
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position


func _spawn_ward_block() -> void:
	if _ward_block_scene == null and ResourceLoader.exists(WARD_BLOCK_SCENE_PATH):
		_ward_block_scene = load(WARD_BLOCK_SCENE_PATH) as PackedScene
	if _ward_block_scene == null or get_tree().current_scene == null:
		return
	var fx: Node2D = _ward_block_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position
