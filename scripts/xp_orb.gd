extends Area2D

const DropAttraction := preload("res://scripts/drop_attraction.gd")
const DropMerge := preload("res://scripts/drop_merge.gd")

var xp_value: float = 5.0
var xp_tier: int = 1
var merged_count: int = 1
var visual_asleep: bool = false
var is_magnetized: bool = false
var attract_speed: float = 0.0
var magnet_target_peer_id: int = -1

const ATTRACT_ACCEL := 720.0
const MAX_ATTRACT_SPEED := 496.0

const RECOIL_TIME := 0.24
const RECOIL_SPEED := 230.0

var _recoil_t: float = -1.0
var _recoil_dir: Vector2 = Vector2.ZERO
var _chase_target: Node2D = null

const ORB_TEXEL := 0.5
const TIERS := {
	1: {"anim": "green", "scale": ORB_TEXEL, "collision_radius": 2.59},
	2: {"anim": "blue", "scale": ORB_TEXEL, "collision_radius": 2.88},
	3: {"anim": "purple", "scale": ORB_TEXEL, "collision_radius": 3.16},
	4: {"anim": "yellow", "scale": ORB_TEXEL, "collision_radius": 3.45},
	5: {"anim": "red", "scale": ORB_TEXEL, "collision_radius": 3.74},
}

var _base_scale: float = 1.0

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


const EXPIRE_SECONDS := 300.0


func _enter_tree() -> void:
	if not get_meta("network_spawned", false):
		DropMerge.register(DropMerge.KIND_XP, self)


func _exit_tree() -> void:
	DropMerge.unregister(self)


func can_merge(tier: int, max_merged: int) -> bool:
	return xp_tier == tier and merged_count < max_merged and not is_magnetized and _recoil_t < 0.0 and not is_queued_for_deletion() and not get_meta("claimed", false) and not get_meta("network_spawned", false)


func merge_in(value: float) -> void:
	xp_value += value
	merged_count += 1


func _grant_extra_pickups(collector: Node) -> void:
	var extra: int = merged_count - 1
	if extra <= 0:
		return
	if collector.has_method("on_xp_collected_extra"):
		collector.on_xp_collected_extra(extra)
	elif NetworkManager.is_multiplayer_active and collector.is_in_group("remote_players"):
		NetworkManager.grant_orb_extra(int(collector.get("peer_id")), extra)


func _ready() -> void:
	add_to_group("xp_orbs")
	body_entered.connect(_on_body_entered)
	_setup_visual()
	get_tree().create_timer(EXPIRE_SECONDS).timeout.connect(_on_expire)
	_place_on_ground.call_deferred()


func _place_on_ground() -> void:
	DropAttraction.place_on_ground(self)


func _on_expire() -> void:
	if not is_instance_valid(self) or get_meta("network_spawned", false):
		return
	if NetworkManager.is_multiplayer_active:
		if not NetworkManager.is_host:
			return
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.queue_remove_drop(drop_id)
	queue_free()


func _setup_visual() -> void:
	var tier: Dictionary = TIERS.get(xp_tier, TIERS[1])

	sprite.modulate = Color.WHITE
	sprite.play(tier["anim"])
	sprite.frame = randi() % maxi(1, sprite.sprite_frames.get_frame_count(tier["anim"]))
	_base_scale = tier["scale"]
	sprite.scale = Vector2(_base_scale, _base_scale)

	var new_shape: Shape2D = collision.shape.duplicate()
	new_shape.radius = tier["collision_radius"]
	collision.set_deferred("shape", new_shape)


func attract_to_player(target_peer_id: int = -1) -> void:
	is_magnetized = true
	magnet_target_peer_id = target_peer_id
	DropAttraction.wake(self)


func release_pull() -> void:
	remove_meta(&"toplayici_pulled")
	remove_meta(&"toplayici_peer")
	is_magnetized = false
	magnet_target_peer_id = -1
	attract_speed = 0.0
	_recoil_t = -1.0
	_chase_target = null


func _physics_process(delta: float) -> void:
	var player: Node2D = DropAttraction.attraction_target(self, is_magnetized, magnet_target_peer_id, true)
	if player == null and _recoil_t >= 0.0 and _chase_valid():
		player = _chase_target
	if player == null:
		_chase_target = null
		if DropAttraction.last_query_far:
			DropAttraction.put_to_sleep(self)
		return
	_chase_target = player
	if _recoil_t < 0.0:
		_recoil_t = 0.0
		_recoil_dir = player.global_position.direction_to(global_position)
		if _recoil_dir == Vector2.ZERO:
			_recoil_dir = Vector2.UP
	if _recoil_t < RECOIL_TIME:
		var k: float = 1.0 - _recoil_t / RECOIL_TIME
		global_position += _recoil_dir * RECOIL_SPEED * k * k * delta
		_recoil_t += delta
		return
	attract_speed = min(attract_speed + ATTRACT_ACCEL * delta, MAX_ATTRACT_SPEED)
	global_position = global_position.move_toward(player.global_position, attract_speed * delta)


func _chase_valid() -> bool:
	return _chase_target != null and is_instance_valid(_chase_target) and _chase_target.is_inside_tree() and _chase_target.get("is_dead") != true


func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body):
		return
	if body.is_in_group("player_ally") and not body.is_in_group("remote_players"):
		return

	if NetworkManager.is_multiplayer_active and get_meta("network_spawned", false):
		if not body.is_in_group("player"):
			return
		if body.has_method("on_xp_collected"):
			body.on_xp_collected()
		var drop_id: int = int(get_meta("drop_network_id", 0))
		if drop_id > 0:
			NetworkManager.request_drop_pickup.rpc_id(NetworkManager._host_peer_id(), drop_id, "xp")
			NetworkManager.discard_visual_drop(drop_id)
		queue_free()
		return

	if not (body.is_in_group("player") or body.is_in_group("remote_players")):
		return
	if get_meta("claimed", false):
		return
	set_meta("claimed", true)

	if body.has_method("on_xp_collected"):
		body.on_xp_collected()
	_grant_extra_pickups(body)

	if NetworkManager.is_multiplayer_active:
		if NetworkManager.is_host:
			NetworkManager.host_collect_xp(xp_value * gain_mult_for(body), int(body.get("peer_id")) if "peer_id" in body else 0)
			var drop_id: int = int(get_meta("drop_network_id", 0))
			if drop_id > 0:
				NetworkManager.queue_remove_drop(drop_id)
			queue_free()
			return
	else:
		GameManager.add_team_xp(xp_value * gain_mult_for(body))
		queue_free()


func gain_mult_for(collector: Node) -> float:
	if get_meta(&"toplayici_pulled", false):
		return 1.0
	return xp_gain_mult_for(collector)


static func xp_gain_mult_for(collector: Node) -> float:
	if collector == null or not is_instance_valid(collector) or not ("exp_gain_percent" in collector):
		return 1.0
	return 1.0 + GameManager.effective_exp_gain(float(collector.get("exp_gain_percent")))
