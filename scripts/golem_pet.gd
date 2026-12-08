extends CharacterBody2D
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")

const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const ProjectileRangeScript := preload("res://scripts/projectile_range.gd")


signal died

const ROW_DOWN := 0
const ROW_UP := 1
const ROW_LEFT := 2
const ROW_RIGHT := 3

const WALK_TEXTURE: Texture2D = preload("res://visuals/Yaratıklar/Tüm Yaratıklar/Golem 1/PNG/Golem1/With_shadow/Golem1_Walk_with_shadow.png")
const ATTACK_TEXTURE: Texture2D = preload("res://visuals/Yaratıklar/Tüm Yaratıklar/Golem 1/PNG/Golem1/With_shadow/Golem1_Attack_with_shadow.png")
const DEATH_TEXTURE: Texture2D = preload("res://visuals/Yaratıklar/Tüm Yaratıklar/Golem 1/PNG/Golem1/With_shadow/Golem1_Death_with_shadow.png")
const IDLE_TEXTURE: Texture2D = preload("res://visuals/Yaratıklar/Tüm Yaratıklar/Golem 1/PNG/Golem1/With_shadow/Golem1_Idle_with_shadow.png")
const HFRAMES := 8
const IDLE_HFRAMES := 4
const VFRAMES := 4
const CELL_SIZE := 128
const SPRITE_FPS := 11.4
const WALK_ANIM_REFERENCE_SPEED := 52.0

const GOLEM_TINT_COLOR := Color(0.86, 0.62, 1.12, 1.0)

const SEEK_RADIUS := 420.0
const MELEE_STOP_RANGE := 84.0
const MELEE_RESUME_CHASE_RANGE := 100.0
const ATTACK_HIT_FRAME := 5
const GOLEM_ATTACK_AOE_RADIUS := 110.0
const GOLEM_BASE_ATTACK_INTERVAL := 1.0
const GOLEM_ATTACK_SLOWDOWN_PERCENT := 0.20
const ATTACK_INTERVAL := GOLEM_BASE_ATTACK_INTERVAL * (1.0 + GOLEM_ATTACK_SLOWDOWN_PERCENT)
const FOLLOW_DISTANCE := 110.0
const CATCH_UP_DISTANCE := 320.0

const EVO_KNOCKBACK_DISTANCE := 70.0
const EVO_SIZE_MULT := 1.2

const GOLEM_SHIELD_HP_RATIO := 0.5
const GOLEM_SHIELD_REGEN_DELAY := 10.0
const GOLEM_SHIELD_REGEN_RATE := 0.03

const GOLEM_BAR_Y_OFFSET := -132.0

var max_health: float = 100.0
var health: float = 100.0
var speed: float = 120.0
var attack_power: float = 10.0

var _body_radius: float = 44.2

var max_shield: float = 0.0
var shield: float = 0.0
var _shield_regen_delay: float = 0.0

var owner_player: Node2D = null
var is_dead: bool = false
var lifespan: float = 120.0

var facing: String = "down"
var _sprite_row: int = ROW_DOWN
var _frame_time: float = 0.0
var _attack_timer: float = 0.0
var _focus_target: Node2D = null
var _in_melee_stance: bool = false
var _pending_hit_in: float = -1.0
var _incoming_dmg_timer: float = 0.0
var evo_knockback: float = 0.0
var size_mult: float = 1.0
var _animation_state: String = "idle"
var _animation_frame: int = 0
var _animation_elapsed: float = 0.0

var network_instance_id: String = ""
var _is_network_visual: bool = false
var _network_target_position: Vector2 = Vector2.ZERO
var _network_state_received: bool = false

var _overhead_bar: Node2D = null

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	EntityScale.shrink(sprite, get_node_or_null("CollisionShape2D"))
	collision_layer = 0
	collision_mask = 0
	add_to_group("player_allies")
	if sprite:
		sprite.texture = IDLE_TEXTURE
		sprite.hframes = IDLE_HFRAMES
		sprite.vframes = VFRAMES
		sprite.modulate = GOLEM_TINT_COLOR
	_create_overhead_bar()


func _create_overhead_bar() -> void:
	if _overhead_bar and is_instance_valid(_overhead_bar):
		return
	_overhead_bar = Node2D.new()
	_overhead_bar.set_script(preload("res://scripts/overhead_bar.gd"))
	add_child(_overhead_bar)
	_overhead_bar.set_offset(GOLEM_BAR_Y_OFFSET)
	_overhead_bar.set_health(health, max_health)
	_overhead_bar.set_shield(shield, max_shield)
	_overhead_bar.visible = true


func setup_from_player(player: Node, stat_percent: float, hp_percent: float, life: float, speed_percent: float = -1.0, attack_power_percent: float = -1.0) -> void:
	owner_player = player
	lifespan = life
	if "max_health" in player:
		max_health = max(1.0, float(player.max_health) * hp_percent)
	health = max_health
	var effective_speed_percent: float = speed_percent if speed_percent >= 0.0 else stat_percent
	if "speed" in player:
		speed = max(30.0, float(player.speed) * effective_speed_percent)
	var effective_attack_power_percent: float = attack_power_percent if attack_power_percent >= 0.0 else stat_percent
	var total_weapon_damage: float = 0.0
	if "owned_weapon_nodes" in player:
		for w in player.owned_weapon_nodes:
			if is_instance_valid(w) and "damage" in w:
				total_weapon_damage += float(w.get("damage"))
	if total_weapon_damage > 0.0:
		attack_power = max(1.0, total_weapon_damage * effective_attack_power_percent)
	elif "damage_bonus" in player:
		attack_power = max(1.0, float(player.damage_bonus) * effective_attack_power_percent)
	max_shield = max_health * GOLEM_SHIELD_HP_RATIO
	shield = max_shield
	if _overhead_bar and is_instance_valid(_overhead_bar):
		_overhead_bar.set_health(health, max_health)
		_overhead_bar.set_shield(shield, max_shield)


func apply_necro_evos(evo_owner: Node) -> void:
	if evo_owner == null or not evo_owner.has_method("has_evo"):
		return
	if evo_owner.has_evo("necro_e2"):
		evo_knockback = EVO_KNOCKBACK_DISTANCE
	if evo_owner.has_evo("necro_e4"):
		apply_size_evo(EVO_SIZE_MULT)


func apply_size_evo(mult: float) -> void:
	if mult <= 0.0 or is_equal_approx(mult, size_mult):
		return
	var ratio: float = mult / size_mult
	size_mult = mult
	if sprite:
		sprite.scale *= ratio
	EntityScale.shrink_collision(get_node_or_null("CollisionShape2D"), ratio)
	_body_radius *= ratio
	attack_power *= ratio
	if _overhead_bar and is_instance_valid(_overhead_bar):
		_overhead_bar.set_offset(GOLEM_BAR_Y_OFFSET * size_mult)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if _is_network_visual:
		_process_network_visual(delta)
		return
	lifespan -= delta
	if lifespan <= 0.0:
		_expire()
		return
	_update_focus_target()
	_process_movement(delta)
	_leash_to_owner_vision()
	_process_attack(delta)
	_process_incoming_damage(delta)
	_process_shield_regen(delta)
	_broadcast_network_state()


func _process(delta: float) -> void:
	_advance_animation(delta)


func mark_as_network_visual() -> void:
	_is_network_visual = true


func update_network_pet_state(pos: Vector2, is_attacking: bool) -> void:
	_network_target_position = pos
	_network_state_received = true
	if is_attacking:
		_play_attack_animation()


var _last_network_is_attacking: bool = false

func update_network_golem_state(pos: Vector2, is_attacking: bool, health_ratio: float, shield_ratio: float, sprite_row: int = -1) -> void:
	_network_target_position = pos
	_network_state_received = true
	if sprite_row >= 0:
		_sprite_row = sprite_row
	if is_attacking and not _last_network_is_attacking:
		_play_attack_animation()
	_last_network_is_attacking = is_attacking
	if _overhead_bar and is_instance_valid(_overhead_bar):
		_overhead_bar.set_health(clamp(health_ratio, 0.0, 1.0) * 100.0, 100.0)
		_overhead_bar.set_shield(clamp(shield_ratio, 0.0, 1.0) * 100.0, 100.0)


func _process_network_visual(delta: float) -> void:
	if not _network_state_received:
		return
	var to_target: Vector2 = _network_target_position - global_position
	velocity = to_target if to_target.length() > 2.0 else Vector2.ZERO
	global_position = global_position.lerp(_network_target_position, min(1.0, delta * 12.0))


func _broadcast_network_state() -> void:
	if not NetworkManager.is_multiplayer_active or network_instance_id.is_empty():
		return
	if NetworkManager.should_throttle("petpos_%s" % network_instance_id, 0.2):
		return
	var health_ratio: float = clamp(health / max_health, 0.0, 1.0) if max_health > 0.0 else 0.0
	var shield_ratio: float = clamp(shield / max_shield, 0.0, 1.0) if max_shield > 0.0 else 0.0
	NetworkManager.broadcast_pet_state.rpc(multiplayer.get_unique_id(), network_instance_id, global_position, _animation_state == "attack", health_ratio, shield_ratio, _sprite_row)


func _leash_to_owner_vision() -> void:
	if owner_player and is_instance_valid(owner_player) and is_inside_tree():
		var clamped: Vector2 = ProjectileRangeScript.clamp_to_owner_vision(global_position, owner_player.global_position, get_tree())
		if clamped != global_position and not GameManager.is_position_blocked_by_walls(clamped):
			global_position = clamped


func _update_focus_target() -> void:
	var nearest: Node2D = null
	var nearest_dist: float = SEEK_RADIUS
	for e in EnemyQueryScript.candidates(get_tree(), global_position, SEEK_RADIUS + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if owner_player and is_instance_valid(owner_player) and not ProjectileRangeScript.inside_owner_vision(e.global_position, owner_player.global_position, get_tree()):
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d <= nearest_dist:
			nearest_dist = d
			nearest = e
	_focus_target = nearest


func _block_movement_into_terrain() -> void:
	if velocity.length() < 0.1:
		return
	if GameManager.is_position_blocked_by_walls(global_position):
		return
	var probe_dist: float = 10.0
	if velocity.x != 0.0:
		var probe_x: Vector2 = global_position + Vector2(sign(velocity.x) * probe_dist, 0.0)
		if GameManager.is_position_blocked_by_walls(probe_x):
			velocity.x = 0.0
	if velocity.y != 0.0:
		var probe_y: Vector2 = global_position + Vector2(0.0, sign(velocity.y) * probe_dist)
		if GameManager.is_position_blocked_by_walls(probe_y):
			velocity.y = 0.0


const PetRouterScript := preload("res://scripts/pet_router.gd")
const CATCH_UP_ROUTE_SPEED_MULT := 2.5
var _router = PetRouterScript.new()


func _process_movement(delta: float) -> void:
	var separation: Vector2 = _compute_pet_separation()
	if _animation_state == "attack":
		velocity = separation
		_block_movement_into_terrain()
		move_and_slide()
		return
	if _focus_target and is_instance_valid(_focus_target):
		var to_target: Vector2 = _focus_target.global_position - global_position
		var dist: float = to_target.length()
		if _in_melee_stance:
			if dist > MELEE_RESUME_CHASE_RANGE * size_mult:
				_in_melee_stance = false
		elif dist <= MELEE_STOP_RANGE * size_mult:
			_in_melee_stance = true
		if not _in_melee_stance:
			var chase_dir: Vector2 = _router.direction(global_position, _focus_target.global_position, delta)
			velocity = chase_dir * speed + separation
			_block_movement_into_terrain()
			move_and_slide()
			_update_facing(chase_dir if _router.following_route else to_target)
		else:
			velocity = separation
			_block_movement_into_terrain()
			move_and_slide()
			_update_facing(to_target)
		return
	_in_melee_stance = false
	if not owner_player or not is_instance_valid(owner_player):
		velocity = separation
		_block_movement_into_terrain()
		move_and_slide()
		return
	var to_owner: Vector2 = owner_player.global_position - global_position
	var dist_owner: float = to_owner.length()
	if dist_owner > CATCH_UP_DISTANCE:
		var catch_dir: Vector2 = _router.direction(global_position, owner_player.global_position, delta)
		if _router.following_route:
			velocity = catch_dir * speed * CATCH_UP_ROUTE_SPEED_MULT + separation
			_block_movement_into_terrain()
			move_and_slide()
			_update_facing(catch_dir)
		else:
			var catch_up_target: Vector2 = owner_player.global_position - to_owner.normalized() * FOLLOW_DISTANCE
			global_position = global_position.lerp(catch_up_target, min(1.0, delta * 6.0))
			velocity = Vector2.ZERO
	elif dist_owner > FOLLOW_DISTANCE:
		var follow_dir: Vector2 = _router.direction(global_position, owner_player.global_position, delta)
		velocity = follow_dir * speed + separation
		_block_movement_into_terrain()
		move_and_slide()
		_update_facing(follow_dir)
	else:
		velocity = separation
		_block_movement_into_terrain()
		move_and_slide()


const PET_SEPARATION_GAP := 2.0
const PET_SEPARATION_CHECK_RADIUS := 100.0
const PET_SEPARATION_FORCE := 130.0

func _compute_pet_separation() -> Vector2:
	return _separation_push_from_group("player_allies") * PET_SEPARATION_FORCE


func _separation_push_from_group(group_name: String) -> Vector2:
	var push: Vector2 = Vector2.ZERO
	for e in get_tree().get_nodes_in_group(group_name):
		if e == self or not is_instance_valid(e):
			continue
		if e.get("is_dead") == true:
			continue
		var to_me: Vector2 = global_position - e.global_position
		var d: float = to_me.length()
		if d < 0.001:
			to_me = Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5))
			d = to_me.length()
			if d < 0.001:
				continue
		if d >= PET_SEPARATION_CHECK_RADIUS:
			continue
		var other_radius: float = 20.0
		var r_variant = e.get("_body_radius")
		if r_variant != null:
			other_radius = float(r_variant)
		var min_gap: float = _body_radius + other_radius + PET_SEPARATION_GAP
		if d < min_gap:
			var overlap: float = (min_gap - d) / min_gap
			push += (to_me / d) * overlap
	return push


func _update_facing(direction: Vector2) -> void:
	if direction.length() < 0.1:
		return
	if abs(direction.x) > abs(direction.y):
		facing = "right" if direction.x > 0 else "left"
		_sprite_row = ROW_RIGHT if direction.x > 0 else ROW_LEFT
	else:
		facing = "up" if direction.y < 0 else "down"
		_sprite_row = ROW_UP if direction.y < 0 else ROW_DOWN


func _advance_animation(delta: float) -> void:
	if not sprite:
		return
	_animation_elapsed += delta
	if _animation_state == "death" or _animation_state == "attack":
		var action_texture: Texture2D = DEATH_TEXTURE if _animation_state == "death" else ATTACK_TEXTURE
		var action_frames: int = max(int(action_texture.get_width() / float(CELL_SIZE)), 1)
		var action_duration: float = action_frames / SPRITE_FPS
		if _animation_elapsed >= action_duration:
			if _animation_state == "death":
				queue_free()
				return
			_set_locomotion_state("walk" if (velocity.length() > 0.1 and not _in_melee_stance) else "idle")
			_animation_elapsed = 0.0
		else:
			sprite.frame = _sprite_row * action_frames + min(int(_animation_elapsed * SPRITE_FPS), action_frames - 1)
			return
	var moving: bool = velocity.length() > 0.1 and not _in_melee_stance
	_set_locomotion_state("walk" if moving else "idle")
	var walk_fps: float = SPRITE_FPS
	if moving and WALK_ANIM_REFERENCE_SPEED > 0.0:
		walk_fps = clamp(SPRITE_FPS * (speed / WALK_ANIM_REFERENCE_SPEED), 2.0, SPRITE_FPS)
	_frame_time += delta * walk_fps
	var frames: int = HFRAMES if moving else IDLE_HFRAMES
	sprite.frame = _sprite_row * frames + (int(_frame_time) % frames)


func _set_locomotion_state(state: String) -> void:
	if _animation_state == state:
		return
	_animation_state = state
	if not sprite:
		return
	if state == "walk":
		sprite.texture = WALK_TEXTURE
		sprite.hframes = HFRAMES
	else:
		sprite.texture = IDLE_TEXTURE
		sprite.hframes = IDLE_HFRAMES
	sprite.vframes = VFRAMES
	_frame_time = 0.0


func _play_attack_animation() -> void:
	if not sprite or _animation_state == "death":
		return
	_animation_state = "attack"
	_animation_elapsed = 0.0
	sprite.texture = ATTACK_TEXTURE
	sprite.hframes = max(int(ATTACK_TEXTURE.get_width() / float(CELL_SIZE)), 1)
	sprite.vframes = VFRAMES
	sprite.frame = _sprite_row * max(int(ATTACK_TEXTURE.get_width() / float(CELL_SIZE)), 1)


func _process_attack(delta: float) -> void:
	if is_instance_valid(owner_player) and owner_player.get("is_dead") == true:
		_pending_hit_in = -1.0
		return
	if _pending_hit_in >= 0.0:
		_pending_hit_in -= delta
		if _pending_hit_in <= 0.0:
			_pending_hit_in = -1.0
			_land_attack_hit()
		return
	if _animation_state == "attack":
		return
	_attack_timer -= delta
	if _attack_timer > 0.0:
		return
	if not _focus_target or not is_instance_valid(_focus_target) or _focus_target.get("is_dead") == true:
		return
	var to_target: Vector2 = _focus_target.global_position - global_position
	if to_target.length() > MELEE_RESUME_CHASE_RANGE * size_mult:
		return
	_attack_timer = ATTACK_INTERVAL
	_update_facing(to_target)
	_play_attack_animation()
	var attack_frames: int = max(int(ATTACK_TEXTURE.get_width() / float(CELL_SIZE)), 1)
	_pending_hit_in = float(mini(ATTACK_HIT_FRAME, attack_frames - 1)) / SPRITE_FPS


func _land_attack_hit() -> void:
	if is_dead:
		return
	var is_crit: bool = false
	var dmg: float = attack_power
	if owner_player and is_instance_valid(owner_player) and owner_player.has_method("_roll_ability_crit"):
		is_crit = owner_player._roll_ability_crit()
		dmg = owner_player._apply_ability_crit(dmg, is_crit)
	var spark_scene: PackedScene = load("res://scenes/fx_hit_mini_spark.tscn")
	var aoe_radius: float = GOLEM_ATTACK_AOE_RADIUS * size_mult
	for e in EnemyQueryScript.candidates(get_tree(), global_position, aoe_radius + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if global_position.distance_to(e.global_position) > aoe_radius:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:necro_golem")
			e.take_damage(dmg, is_crit)
		if evo_knockback > 0.0 and is_instance_valid(e) and e.has_method("apply_skill_push"):
			e.apply_skill_push(e.global_position - global_position, evo_knockback)
		if spark_scene:
			var spark := spark_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(spark)
			spark.global_position = e.global_position
			spark.modulate = Color(0.75, 0.5, 1.0)
			_broadcast_impact_fx(spark_scene.resource_path, e.global_position, spark.modulate)


func _broadcast_impact_fx(scene_path: String, pos: Vector2, tint: Color) -> void:
	if not NetworkManager.is_multiplayer_active or network_instance_id.is_empty():
		return
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {
		"scene_path": scene_path,
		"modulate": tint,
	})


const INCOMING_CONTACT_RANGE := 60.0
const INCOMING_TICK_INTERVAL := 1.0
const INCOMING_FALLBACK_DAMAGE := 6.0

func _process_incoming_damage(delta: float) -> void:
	_incoming_dmg_timer -= delta
	if _incoming_dmg_timer > 0.0:
		return
	var total: float = 0.0
	var contact_range: float = INCOMING_CONTACT_RANGE * size_mult
	for e in EnemyQueryScript.candidates(get_tree(), global_position, contact_range + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true or e.get("is_frozen") == true:
			continue
		if global_position.distance_to(e.global_position) <= contact_range:
			total += float(e.get("contact_damage")) if "contact_damage" in e else INCOMING_FALLBACK_DAMAGE
	if total > 0.0:
		_incoming_dmg_timer = INCOMING_TICK_INTERVAL
		take_damage(total)


func take_damage(amount: float, _source: Node2D = null) -> void:
	if is_dead or amount <= 0.0:
		return
	var reduced: float = max(amount, 1.0)
	if max_shield > 0.0 and shield > 0.0:
		var absorbed: float = min(shield, reduced)
		shield -= absorbed
		reduced -= absorbed
		_shield_regen_delay = GOLEM_SHIELD_REGEN_DELAY
		if _overhead_bar and is_instance_valid(_overhead_bar):
			_overhead_bar.set_shield(shield, max_shield)
	if reduced <= 0.0:
		return
	health -= reduced
	if _overhead_bar and is_instance_valid(_overhead_bar):
		_overhead_bar.set_health(health, max_health)
	if health <= 0.0:
		_die()


func _process_shield_regen(delta: float) -> void:
	if max_shield <= 0.0 or shield >= max_shield:
		return
	if _shield_regen_delay > 0.0:
		_shield_regen_delay -= delta
		return
	shield = min(max_shield, shield + max_shield * GOLEM_SHIELD_REGEN_RATE * delta)
	if _overhead_bar and is_instance_valid(_overhead_bar):
		_overhead_bar.set_shield(shield, max_shield)


func _expire() -> void:
	if is_dead:
		return
	is_dead = true
	died.emit()
	_play_death_animation()


func _play_death_animation() -> void:
	_animation_state = "death"
	_animation_elapsed = 0.0
	if sprite:
		sprite.texture = DEATH_TEXTURE
		sprite.hframes = max(int(DEATH_TEXTURE.get_width() / float(CELL_SIZE)), 1)
		sprite.vframes = VFRAMES
		sprite.modulate = GOLEM_TINT_COLOR
	if _overhead_bar and is_instance_valid(_overhead_bar):
		_overhead_bar.visible = false


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	died.emit()
	_play_death_animation()
