extends Node2D
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")


const KorsanFxMath := preload("res://scripts/korsan_fx_math.gd")
const EXPLOSION_FX_SCENE := preload("res://scenes/fx_korsan_explosion.tscn")
const BOMB_FRAMES := preload("res://assets/fx/korsan/bomb_frames.tres")
const WORLD_TEXEL := 0.65
const SHEET_OFFSET := Vector2(3.5, -35.5)
const HELD_REGION := Rect2(392.0, 56.0, 56.0, 48.0)
const HELD_OFFSET := Vector2(3.5, -11.5)
const FRONT_Z := 2
const BESIDE_X := 40.0

var damage: float = 20.0
var radius: float = KorsanFxMath.BOMB_RADIUS
var _is_detonated: bool = false

var owner_player: Node2D = null
var stun_time: float = 0.0
var seat_time: float = 0.0
var _carrier: Node2D = null
var _carry_facing: String = ""
var _carry_t: float = -1.0
var _held: Sprite2D = null
var _arm_left: float = KorsanFxMath.BOMB_ARM_TIME
var _check_left: float = 0.0
var _fuse_left: float = -1.0

@onready var sprite: Sprite2D = $Sprite2D
var _anim: AnimatedSprite2D = null


func _ready() -> void:
	if sprite:
		sprite.visible = false
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = BOMB_FRAMES
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.scale = Vector2.ONE * WORLD_TEXEL
	_anim.offset = SHEET_OFFSET
	add_child(_anim)
	_anim.play("drop")
	_anim.animation_finished.connect(func() -> void:
		if is_instance_valid(_anim) and _anim.animation == &"drop":
			_anim.play("idle"))
	if seat_time > 0.0:
		_anim.play("idle")
		_light_fuse(seat_time)


func carry_from(host: Node2D, facing: String) -> void:
	_carrier = host
	_carry_facing = facing
	_carry_t = 0.0
	_held = Sprite2D.new()
	_held.texture = BOMB_FRAMES.get_frame_texture(&"idle", 0).get("atlas")
	_held.region_enabled = true
	_held.region_rect = HELD_REGION
	_held.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_held.scale = Vector2.ONE * WORLD_TEXEL
	_held.offset = HELD_OFFSET
	add_child(_held)
	_anim.visible = false
	_anim.play("idle")
	_apply_carry()


func is_carried() -> bool:
	return _carry_t >= 0.0


func _apply_carry() -> void:
	_held.position = KorsanFxMath.place_carry_offset(_carry_facing, _carry_t)
	_held.z_index = FRONT_Z if KorsanFxMath.place_in_front(_carry_facing, _carry_t) else 0


func _process_carry(delta: float) -> void:
	if _carry_t >= 0.0:
		_carry_t += delta
		_apply_carry()
		if _carry_t < KorsanFxMath.PLACE_GROUND_TIME + KorsanFxMath.PLACE_BLEND:
			return
		_carry_t = -1.0
		_held.queue_free()
		_held = null
		_anim.visible = true
	if _carrier == null:
		return
	var beside: bool = is_instance_valid(_carrier) and absf(_carrier.global_position.x - global_position.x) < BESIDE_X \
			and _carrier.global_position.y + KorsanFxMath.PLACE_FEET_Y < global_position.y + KorsanFxMath.BOMB_BOTTOM_Y
	_anim.z_index = FRONT_Z if beside else 0
	if not beside:
		_carrier = null


func is_seat() -> bool:
	return seat_time > 0.0


func is_lit() -> bool:
	return _fuse_left >= 0.0


func _light_fuse(time: float) -> void:
	_fuse_left = time
	if is_instance_valid(_anim):
		_anim.speed_scale = 2.5


func _process(delta: float) -> void:
	if _is_detonated:
		return
	_process_carry(delta)
	if _fuse_left >= 0.0:
		_fuse_left -= delta
		if is_instance_valid(_anim):
			_anim.modulate = Color(1.9, 1.5, 1.2) if int(maxf(_fuse_left, 0.0) * 16.0) % 2 == 0 else Color.WHITE
		if _fuse_left <= 0.0:
			_fuse_done()
		return
	if owner_player == null or not is_instance_valid(owner_player):
		return
	if _arm_left > 0.0:
		_arm_left -= delta
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = KorsanFxMath.BOMB_CHECK_INTERVAL
	if _enemy_on_top():
		_light_fuse(KorsanFxMath.BOMB_FUSE_TIME)
		if owner_player.has_method("korsan_bomb_lit"):
			owner_player.korsan_bomb_lit(self)


func show_lit() -> void:
	_light_fuse(KorsanFxMath.BOMB_FUSE_TIME * 4.0)


func _fuse_done() -> void:
	if seat_time > 0.0 or owner_player == null or not is_instance_valid(owner_player):
		if seat_time > 0.0:
			queue_free()
		return
	if owner_player.has_method("korsan_explode_bomb"):
		owner_player.korsan_explode_bomb(self)
	else:
		detonate()


func _enemy_on_top() -> bool:
	var r: float = KorsanFxMath.BOMB_TRIGGER_RADIUS
	for e in EnemyQueryScript.candidates(get_tree(), global_position, r):
		if is_instance_valid(e) and e.get("is_dead") != true and not e.has_meta(&"untargetable") 				and global_position.distance_to(e.global_position) <= r:
			return true
	return false


func detonate() -> void:
	if _is_detonated:
		return
	_is_detonated = true
	var is_crit: bool = false
	var dmg: float = damage
	if owner_player and is_instance_valid(owner_player) and owner_player.has_method("_roll_ability_crit"):
		is_crit = owner_player._roll_ability_crit()
		dmg = owner_player._apply_ability_crit(dmg, is_crit)
	for e in EnemyQueryScript.candidates(get_tree(), global_position, radius):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if global_position.distance_to(e.global_position) <= radius and e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:korsan_bomba")
			e.take_damage(dmg, is_crit, 0.0, true)
			if stun_time > 0.0 and e.has_method("apply_stun"):
				BalanceLogScript.on_cc("s:korsan_bomba", "stun", e, stun_time)
				e.apply_stun(stun_time)
	_spawn_explosion_fx()
	queue_free()


func _spawn_explosion_fx() -> void:
	var fx := EXPLOSION_FX_SCENE.instantiate()
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position
	if fx.has_method("setup"):
		fx.setup(radius, Color(1.0, 0.6, 0.2))
