extends Node2D


const PetCatalog := preload("res://scripts/pet_catalog.gd")
const PetFollowScript := preload("res://scripts/pet_follow.gd")
const PetDepthProxyScript := preload("res://scripts/pet_depth_proxy.gd")

const NODE_NAME := "BasitEvcil"
const NET_HEARTBEAT := 8.0
const OWNER_MOVING_SPEED := 25.0
const HEADING_SMOOTH := 5.0
const ACCEL := 1100.0
const MIN_SPEED_CAP := 220.0
const WARP_DISTANCE := 480.0
const STUCK_SECONDS := 1.5
const MOVING_SPEED_MIN := 12.0
const BEHIND_HYSTERESIS := 3.0
const HEEL_BEHIND := 15.0
const HEEL_SIDE := 13.0
const FLY_LIFT := 9.0
const FLY_BOB := 1.5
const FLY_BOB_SPEED := 2.4

var kind: String = ""
var owner_body: Node2D = null
var is_puppet: bool = false

var _sprite: AnimatedSprite2D = null
var _dir: String = "down"
var _moving: bool = false
var _velocity: Vector2 = Vector2.ZERO
var _heading: Vector2 = Vector2.DOWN
var _follow = PetFollowScript.new()
var _owner_prev: Vector2 = Vector2.ZERO
var _owner_vel: Vector2 = Vector2.ZERO
var _have_owner_prev: bool = false
var _stuck_t: float = 0.0
var _stuck_sample: float = 0.0
var _stuck_ref: Vector2 = Vector2.ZERO
var _is_behind: bool = false
var _proxy: Node2D = null
var _net_idle: float = NET_HEARTBEAT - 1.0
var _fly: bool = false
var _foot_y: float = 0.0
var _t: float = 0.0


func setup(body: Node2D, pet_kind: String, puppet: bool) -> void:
	owner_body = body
	kind = pet_kind
	is_puppet = puppet
	name = NODE_NAME
	_fly = PetCatalog.is_flying(kind)
	_t = randf() * TAU
	_follow.comfort_radius = 24.0
	_follow.start_radius = 46.0
	top_level = true
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = PetCatalog.frames(kind)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_foot_y = _compute_foot_y()
	_sprite.offset = Vector2(0.0, _foot_y)
	_proxy = PetDepthProxyScript.host(PetDepthProxyScript, self, body, _sprite)
	if _proxy == null:
		add_child(_sprite)
	global_scale = Vector2.ONE * EntityScale.SIZE * PetCatalog.visual_scale(kind)
	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(&"idle_down"):
		_sprite.play(&"idle_down")
	global_position = _heel_point()
	_owner_prev = body.global_position
	_stuck_ref = global_position


func _compute_foot_y() -> float:
	var sf: SpriteFrames = _sprite.sprite_frames
	if sf == null or not sf.has_animation(&"idle_down") or sf.get_frame_count(&"idle_down") == 0:
		return 0.0
	var tex: Texture2D = sf.get_frame_texture(&"idle_down", 0)
	return -floorf(tex.get_height() * 0.5) + 1.0 if tex else 0.0


func _process(delta: float) -> void:
	if not is_instance_valid(owner_body):
		return
	delta = minf(delta, 0.1)
	_t += delta
	_update_owner_velocity(delta)
	_process_movement(delta)
	_update_animation()
	_update_draw_order()
	if _fly:
		_sprite.offset.y = _foot_y - FLY_LIFT + roundf(sin(_t * FLY_BOB_SPEED) * FLY_BOB)
	if not is_puppet:
		_net_idle += delta
		if _net_idle >= NET_HEARTBEAT:
			_broadcast()


func _update_owner_velocity(delta: float) -> void:
	var o: Vector2 = owner_body.global_position
	if _have_owner_prev and delta > 0.0:
		var raw: Vector2 = (o - _owner_prev) / delta
		_owner_vel = _owner_vel.lerp(raw, minf(1.0, delta * 12.0)) if raw.length() < 1500.0 else Vector2.ZERO
	_owner_prev = o
	_have_owner_prev = true


func _heel_point() -> Vector2:
	var o: Vector2 = owner_body.global_position
	var p: Vector2 = o - _heading * HEEL_BEHIND + _heading.orthogonal() * HEEL_SIDE
	if not _fly and GameManager.is_position_blocked_by_terrain(p):
		return o
	return p


func _warp_to_heel() -> void:
	global_position = _heel_point()
	_velocity = Vector2.ZERO
	_follow.active = false
	_stuck_t = 0.0
	_stuck_ref = global_position


func _process_movement(delta: float) -> void:
	var o: Vector2 = owner_body.global_position
	if global_position.distance_to(o) > WARP_DISTANCE:
		_warp_to_heel()
		return
	if _owner_vel.length() > OWNER_MOVING_SPEED:
		_heading = _heading.lerp(_owner_vel.normalized(), minf(1.0, delta * HEADING_SMOOTH))
		_heading = _heading.normalized() if _heading.length() > 0.05 else _owner_vel.normalized()
	var cap: float = maxf(MIN_SPEED_CAP, _owner_vel.length() * 1.3)
	var desired: Vector2 = _follow.ground_velocity(global_position, o, delta, cap)
	_velocity = _velocity.move_toward(desired, ACCEL * delta)
	if _velocity.length() > 1.0:
		_step(_velocity * delta)
	_check_stuck(delta, desired.length() > 60.0)


func _step(step: Vector2) -> void:
	var p: Vector2 = global_position
	if _fly or not GameManager.is_position_blocked_by_terrain(p + step):
		global_position = p + step
	elif not GameManager.is_position_blocked_by_terrain(p + Vector2(step.x, 0.0)):
		global_position = p + Vector2(step.x, 0.0)
	elif not GameManager.is_position_blocked_by_terrain(p + Vector2(0.0, step.y)):
		global_position = p + Vector2(0.0, step.y)
	else:
		_velocity = Vector2.ZERO


func _check_stuck(delta: float, wants_move: bool) -> void:
	_stuck_sample += delta
	if _stuck_sample < 0.5:
		return
	_stuck_sample = 0.0
	var moved: float = global_position.distance_to(_stuck_ref)
	_stuck_ref = global_position
	if wants_move and moved < 14.0:
		_stuck_t += 0.5
	else:
		_stuck_t = 0.0
		return
	if _stuck_t >= STUCK_SECONDS:
		_stuck_t = 0.0
		if global_position.distance_to(owner_body.global_position) > 90.0:
			_warp_to_heel()


func _update_animation() -> void:
	_moving = _velocity.length() > MOVING_SPEED_MIN
	if _moving:
		_dir = _dir_of(_velocity)
	_apply_clip()


static func _dir_of(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"


func _apply_clip() -> void:
	if _sprite.sprite_frames == null:
		return
	var prefix: String = "walk_" if _moving else "idle_"
	var want := StringName(prefix + _dir)
	if _sprite.animation == want or not _sprite.sprite_frames.has_animation(want):
		return
	var same_kind: bool = String(_sprite.animation).begins_with(prefix)
	var f: int = _sprite.frame
	var p: float = _sprite.frame_progress
	_sprite.play(want)
	if same_kind and f < _sprite.sprite_frames.get_frame_count(want):
		_sprite.set_frame_and_progress(f, p)


func current_clip() -> StringName:
	return _sprite.animation


func _update_draw_order() -> void:
	if _proxy != null:
		return
	var dy: float = global_position.y - owner_body.global_position.y
	var want_behind: bool = _is_behind
	if dy < -BEHIND_HYSTERESIS:
		want_behind = true
	elif dy > BEHIND_HYSTERESIS:
		want_behind = false
	if want_behind != _is_behind or get_parent() != owner_body:
		_is_behind = want_behind
		if get_parent() == owner_body:
			owner_body.move_child(self, 0 if want_behind else owner_body.get_child_count() - 1)


func _broadcast() -> void:
	_net_idle = 0.0
	if is_puppet or not NetworkManager.is_multiplayer_active:
		return
	NetworkManager.broadcast_simple_pet.rpc(multiplayer.get_unique_id(), kind)
