extends Node2D


const IDLE_ANIM_PREFIX := "idle_"
const FLY_ANIM_PREFIX := "fly_"

const HEAD_OFFSET := Vector2(0, -26)
const PERCH_DURATION_MIN := 6.0
const PERCH_DURATION_MAX := 14.0
const FLY_DURATION_MIN := 3.0
const FLY_DURATION_MAX := 5.0
const FLY_RADIUS_MIN := 18.0
const FLY_RADIUS_MAX := 38.0
const FOLLOW_LERP_SPEED := 5.4
const FLY_LERP_SPEED := 2.34

var owner_player: Node2D = null

var network_instance_id: String = ""
var _is_network_visual: bool = false
var _network_target_position: Vector2 = Vector2.ZERO
var _network_state_received: bool = false
var _network_is_flying: bool = false

var _state: String = "perched"
var _state_timer: float = 0.0
var _current_offset: Vector2 = HEAD_OFFSET
var _fly_target_offset: Vector2 = HEAD_OFFSET
var _facing: String = "down"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	EntityScale.shrink(sprite)
	z_index = 47
	_state_timer = randf_range(PERCH_DURATION_MIN, PERCH_DURATION_MAX)
	if sprite:
		sprite.play(IDLE_ANIM_PREFIX + _facing)


func setup_from_player(player: Node2D) -> void:
	owner_player = player
	if is_instance_valid(owner_player):
		global_position = owner_player.global_position + HEAD_OFFSET


func mark_as_network_visual() -> void:
	_is_network_visual = true


func _physics_process(delta: float) -> void:
	if _is_network_visual:
		_process_network_visual(delta)
		return
	if not owner_player or not is_instance_valid(owner_player):
		return
	_state_timer -= delta
	match _state:
		"perched":
			var prev_offset: Vector2 = _current_offset
			_current_offset = _current_offset.lerp(HEAD_OFFSET, delta * FOLLOW_LERP_SPEED)
			_update_facing_from_motion(_current_offset - prev_offset)
			if _state_timer <= 0.0:
				_enter_flying_state()
		"flying":
			var prev_offset2: Vector2 = _current_offset
			_current_offset = _current_offset.lerp(_fly_target_offset, delta * FLY_LERP_SPEED)
			_update_facing_from_motion(_current_offset - prev_offset2)
			if _state_timer <= 0.0:
				_enter_perched_state()
			elif _current_offset.distance_to(_fly_target_offset) < 8.0:
				_pick_new_fly_target()
	global_position = owner_player.global_position + _current_offset
	_update_animation()
	_broadcast_network_state()


func _enter_flying_state() -> void:
	_state = "flying"
	_state_timer = randf_range(FLY_DURATION_MIN, FLY_DURATION_MAX)
	_pick_new_fly_target()


func _enter_perched_state() -> void:
	_state = "perched"
	_state_timer = randf_range(PERCH_DURATION_MIN, PERCH_DURATION_MAX)


func _pick_new_fly_target() -> void:
	var angle: float = randf() * TAU
	var dist: float = randf_range(FLY_RADIUS_MIN, FLY_RADIUS_MAX)
	_fly_target_offset = HEAD_OFFSET + Vector2(cos(angle), sin(angle)) * dist


func _update_facing_from_motion(motion: Vector2) -> void:
	if motion.length() < 0.5:
		return
	if abs(motion.x) > abs(motion.y):
		_facing = "right" if motion.x > 0 else "left"
	else:
		_facing = "up" if motion.y < 0 else "down"


func _update_animation() -> void:
	if not sprite:
		return
	var prefix: String = FLY_ANIM_PREFIX if _state == "flying" else IDLE_ANIM_PREFIX
	var anim_name: String = prefix + _facing
	if sprite.animation != anim_name:
		sprite.play(anim_name)


func _broadcast_network_state() -> void:
	if not NetworkManager.is_multiplayer_active or network_instance_id.is_empty():
		return
	if NetworkManager.should_throttle("petpos_%s" % network_instance_id, 0.2):
		return
	NetworkManager.broadcast_pet_state.rpc(multiplayer.get_unique_id(), network_instance_id, global_position, _state == "flying")


func update_network_pet_state(pos: Vector2, is_flying: bool, _sprite_row: int = -1) -> void:
	_network_target_position = pos
	_network_state_received = true
	_network_is_flying = is_flying


func _process_network_visual(delta: float) -> void:
	if not _network_state_received:
		return
	var to_target: Vector2 = _network_target_position - global_position
	if to_target.length() > 1.0:
		_update_facing_from_motion(to_target)
	global_position = global_position.lerp(_network_target_position, min(1.0, delta * 10.0))
	if sprite:
		var prefix: String = FLY_ANIM_PREFIX if _network_is_flying else IDLE_ANIM_PREFIX
		var anim_name: String = prefix + _facing
		if sprite.animation != anim_name:
			sprite.play(anim_name)
