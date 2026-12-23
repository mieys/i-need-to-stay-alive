extends Node2D


const LIFETIME := 180.0
const GROWTH_INTERVAL := 5.0
const GROWTH_STAGE_BONUS := 0.40
const PICKUP_RADIUS := 26.0
const HEAL_RATIO_OF_ATTACK := 0.50
const SHIELD_PERCENT_OF_TARGET_MAX := 0.02
const SHIELD_RATIO_OF_ATTACK := 0.15
const PICKUP_SPEED_BONUS := 0.25
const PICKUP_SPEED_DURATION := 2.0
const PICKUP_DELAY := 0.5
const BIRTH_PICKUP_DELAY := 0.25

var flower_id: String = ""
var _caster_damage_bonus: float = 0.0
var _caster_heal_mult: float = 1.0
var _growth_stage: int = 0
var _lifetime_remaining: float = LIFETIME
var _growth_timer: float = GROWTH_INTERVAL
var _pickup_delay_remaining: float = PICKUP_DELAY
var _picked: bool = false

var _sprite: AnimatedSprite2D = null


const FlowerStagesFrames := preload("res://assets/fx/oakley/yildiz_cicek_frames.tres")
const FlowerFx := preload("res://scripts/oakley_flower_fx.gd")
const DepthScript := preload("res://scripts/depth_occluders.gd")
const EnemyAbilities := preload("res://scripts/enemy_abilities.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")

const YSORT_GROUP := "ysort_props"
const DEPTH_GROUP := "depth_props"
const FLOWER_Z := 0
const FLOWER_FRONT_Z := 2
const FOOT_Y := 20.0
const SPRITE_OFFSET := Vector2(-15.0, -21.0)
const STAGE_HALF_W: Array[float] = [9.0, 12.0, 15.0]
const STAGE_HEIGHT: Array[float] = [18.0, 27.0, 32.0]
const DEPTH_EVERY := 3
const FX_VIS_RECT := Rect2(-34.0, -30.0, 68.0, 70.0)

var _ground_fx: Node2D = null
var _fx_mat: ShaderMaterial = null
var _fx_age: float = 0.0
var _grow_from: int = -1
var _grow_age: float = 0.0
var _fx_on_screen: bool = true


func _ready() -> void:
	add_to_group("oakley_flowers")
	add_to_group(YSORT_GROUP)
	add_to_group(DEPTH_GROUP)
	z_index = FLOWER_Z
	_fx_mat = FlowerFx.make_material(randf() * TAU)
	FlowerFx.set_stage(_fx_mat, _grow_from, _growth_stage)
	FlowerFx.update_material(_fx_mat, _fx_age, _grow_from, _growth_stage, _grow_age)
	add_child(FlowerFx.make_quad(_fx_mat, FlowerFx.LAYER_BACK))
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "AnimatedSprite2D"
	_sprite.sprite_frames = FlowerStagesFrames
	_sprite.centered = false
	_sprite.offset = SPRITE_OFFSET
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.material = _fx_mat
	_sprite.play("stage0")
	add_child(_sprite)
	add_child(FlowerFx.make_quad(_fx_mat, FlowerFx.LAYER_FRONT))
	var vis := VisibleOnScreenNotifier2D.new()
	vis.rect = FX_VIS_RECT
	vis.screen_entered.connect(func() -> void: _fx_on_screen = true)
	vis.screen_exited.connect(func() -> void: _fx_on_screen = false)
	add_child(vis)
	_update_depth_body()
	_spawn_ground_fx.call_deferred()


func _spawn_ground_fx() -> void:
	var parent: Node = get_parent()
	if _picked or not is_inside_tree() or parent == null:
		return
	_ground_fx = Node2D.new()
	_ground_fx.set_script(FlowerFx)
	_ground_fx.set("flower", self)
	_ground_fx.z_index = FLOWER_Z
	_ground_fx.add_child(FlowerFx.make_quad(_fx_mat, FlowerFx.LAYER_GROUND))
	parent.add_child(_ground_fx)
	_ground_fx.global_position = global_position
	EnemyAbilities.place_on_ground(get_tree(), _ground_fx)
	_ground_fx.set_meta("_depth_body", Vector2(FlowerFx.GROUND_HALF_W, FlowerFx.GROUND_HEIGHT))
	_ground_fx.set_meta("_foot_visual", _ground_fx)
	_ground_fx.set_meta("_foot_local", FlowerFx.GROUND_FOOT)
	_ground_fx.add_to_group(DEPTH_GROUP)


func delay_birth(seconds: float = FlowerFx.BIRTH_DELAY) -> void:
	_fx_age = -seconds
	_grow_age = -seconds
	_pickup_delay_remaining = seconds + BIRTH_PICKUP_DELAY
	FlowerFx.update_material(_fx_mat, _fx_age, _grow_from, _growth_stage, _grow_age)


func get_night_glow_energy() -> float:
	return clampf(_fx_age / FlowerFx.GROW_TIME, 0.0, 1.0)


func _exit_tree() -> void:
	if is_instance_valid(_ground_fx):
		_ground_fx.queue_free()
	_ground_fx = null


func _update_depth_body() -> void:
	set_meta("_depth_body", Vector2(STAGE_HALF_W[_growth_stage], STAGE_HEIGHT[_growth_stage] + 2.0))


func _update_depth() -> void:
	var base_y: float = global_position.y + FOOT_Y
	var top_y: float = base_y - STAGE_HEIGHT[_growth_stage]
	var half_w: float = STAGE_HALF_W[_growth_stage]
	var behind: bool = false
	for c: Vector4 in DepthScript.collect_characters(get_tree()):
		if c.y < base_y and c.y > top_y and absf(c.x - global_position.x) < half_w + c.z:
			behind = true
			break
	z_index = FLOWER_FRONT_Z if behind else FLOWER_Z


func setup(caster_damage_bonus: float, p_flower_id: String, caster_heal_mult: float = 1.0) -> void:
	_caster_damage_bonus = caster_damage_bonus
	_caster_heal_mult = maxf(1.0, caster_heal_mult)
	flower_id = p_flower_id


func _process(delta: float) -> void:
	if _picked:
		return
	if _pickup_delay_remaining > 0.0:
		_pickup_delay_remaining -= delta
	else:
		var local_player: Node = get_tree().get_first_node_in_group("player")
		if local_player and is_instance_valid(local_player) and local_player is Node2D \
				and global_position.distance_to((local_player as Node2D).global_position) <= PICKUP_RADIUS:
			_pick_up(local_player)
			return
	_lifetime_remaining -= delta
	if _lifetime_remaining <= 0.0:
		queue_free()
		return
	_growth_timer -= delta
	if _growth_timer <= 0.0 and _growth_stage < 2:
		_grow_from = _growth_stage
		_grow_age = 0.0
		_growth_stage += 1
		_growth_timer = GROWTH_INTERVAL
		_update_depth_body()
		FlowerFx.set_stage(_fx_mat, _grow_from, _growth_stage)
		if _sprite:
			_sprite.play("stage%d" % _growth_stage)
	if (Engine.get_process_frames() + get_instance_id()) % DEPTH_EVERY == 0:
		_update_depth()
	_process_fx(delta)


func _process_fx(delta: float) -> void:
	_fx_age += delta
	_grow_age += delta
	if _fx_on_screen and _fx_mat:
		FlowerFx.update_material(_fx_mat, _fx_age, _grow_from, _growth_stage, _grow_age)


func _current_heal_amount() -> float:
	return _caster_damage_bonus * HEAL_RATIO_OF_ATTACK * (1.0 + GROWTH_STAGE_BONUS * _growth_stage) * _caster_heal_mult


func _current_shield_amount(body: Node) -> float:
	var target_max_shield: float = float(body.item_shield_max) if "item_shield_max" in body else 0.0
	return (target_max_shield * SHIELD_PERCENT_OF_TARGET_MAX + _caster_damage_bonus * SHIELD_RATIO_OF_ATTACK) \
			* (1.0 + GROWTH_STAGE_BONUS * _growth_stage) * _caster_heal_mult


func _is_own_flower() -> bool:
	var me: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	return flower_id.begins_with("%d_" % me) or (not NetworkManager.net_active(self) and flower_id.begins_with("0_"))


func _pick_up(body: Node) -> void:
	_picked = true
	var heal_amount: float = _current_heal_amount()
	var own: bool = _is_own_flower()
	if own:
		BalanceLogScript.on_util("s:oakley_cicek", "flower", 1.0)
	if "health" in body and "max_health" in body:
		if own:
			BalanceLogScript.on_gain("s:oakley_cicek", minf(heal_amount, float(body.max_health) - float(body.health)), 0.0)
		body.health = min(body.max_health, body.health + heal_amount)
		if body.has_signal("health_changed"):
			body.health_changed.emit(body.health, body.max_health)
	if "item_shield_hp" in body and "item_shield_max" in body and float(body.item_shield_max) > 0.0:
		var shield_amount: float = _current_shield_amount(body)
		if own:
			BalanceLogScript.on_gain("s:oakley_cicek", 0.0, minf(shield_amount, float(body.item_shield_max) - float(body.item_shield_hp)))
		body.item_shield_hp = min(body.item_shield_max, body.item_shield_hp + shield_amount)
		if body.has_signal("item_shield_changed"):
			body.item_shield_changed.emit(body.item_shield_hp, body.item_shield_max)
	if body.has_method("apply_temp_speed_boost"):
		body.call("apply_temp_speed_boost", PICKUP_SPEED_BONUS, PICKUP_SPEED_DURATION)
	if body.has_method("_spawn_floating_text"):
		body.call("_spawn_floating_text", "+%d" % int(round(heal_amount)), Color(0.5, 1.0, 0.5))
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_flower_picked.rpc(flower_id)
	queue_free()


func remove_remotely() -> void:
	if _picked:
		return
	_picked = true
	if _is_own_flower():
		BalanceLogScript.on_util("s:oakley_cicek", "flower", 1.0)
	queue_free()
