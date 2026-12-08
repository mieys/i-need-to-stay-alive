extends CharacterBody2D


const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const PetRouterScript := preload("res://scripts/pet_router.gd")
const GroundShadowScript := preload("res://scripts/ground_shadow.gd")
const OverheadBarScript := preload("res://scripts/overhead_bar.gd")
const CharAnim := preload("res://scripts/char_anim.gd")
const PUFF_SCENE: PackedScene = preload("res://scenes/fx_evo_shadow_puff.tscn")

signal died

const CHAR_ID := 5
const GROUP := &"player_decoys"
const LIFETIME := 12.0
const DAMAGE_TAKEN_MULT := 0.5
const SEEK_RADIUS := 900.0
const SCAN_INTERVAL := 0.25
const STOP_RANGE := 26.0
const RESUME_RANGE := 44.0
const CONTACT_RANGE := 40.0
const CONTACT_TICK := 1.0
const CONTACT_MAX_HITS := 6
const CONTACT_FALLBACK_DAMAGE := 6.0
const PROJECTILE_HIT_RADIUS := 10.0
const TINT := Color(0.66, 0.56, 0.86, 0.94)
const HURT_TINT := Color(1.0, 0.5, 0.5, 0.94)
const HURT_FLASH_TIME := 0.12
const NET_INTERVAL := 0.15
const NET_FOLLOW_RATE := 12.0
const NET_SNAP_DISTANCE := 220.0

var owner_player: Node2D = null
var owner_peer: int = 0
var network_instance_id: String = ""
var max_health: float = 100.0
var health: float = 100.0
var speed: float = 80.0
var lifespan: float = LIFETIME
var is_dead: bool = false
var facing: String = "down"
var _body_radius: float = 14.0

var _router = PetRouterScript.new()
var _target: Node2D = null
var _scan_timer: float = 0.0
var _in_stance: bool = false
var _moving: bool = false
var _contact_timer: float = CONTACT_TICK * 0.5
var _flash: float = 0.0
var _net_timer: float = 0.0
var _is_network_visual: bool = false
var _net_pos: Vector2 = Vector2.ZERO
var _net_received: bool = false
var _bar: Node2D = null

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	add_to_group("player_allies")
	add_to_group(GROUP)
	sprite.modulate = TINT


func setup_from_owner(player: Node2D) -> void:
	owner_player = player
	max_health = maxf(1.0, float(player.get("max_health")))
	health = max_health
	speed = maxf(30.0, float(player.call("get_effective_move_speed")))
	facing = str(player.get("facing"))
	_copy_look(player)


func setup_from_remote(rp: Node2D, instance_id: String) -> void:
	_is_network_visual = true
	owner_peer = int(rp.get("peer_id"))
	network_instance_id = instance_id
	_net_pos = global_position
	_copy_look(rp)


func _copy_look(body: Node2D) -> void:
	var src: AnimatedSprite2D = body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var root_scale: Vector2 = body.global_scale
	if src != null:
		sprite.sprite_frames = src.sprite_frames
		sprite.scale = src.scale * root_scale
		sprite.offset = src.offset
		sprite.position = src.position * root_scale
	var def: Dictionary = Characters.get_def(CHAR_ID)
	var shadow: Node2D = GroundShadowScript.new()
	shadow.name = "Shadow"
	add_child(shadow)
	move_child(shadow, 0)
	shadow.set_process(false)
	shadow.position = Vector2(0.0, float(def.get("ground_shadow_y", 32.5)) * EntityScale.BODY_REL * root_scale.y)
	shadow.set("radius", Vector2(def.get("ground_shadow", Vector2(17.5, 6.25))) * EntityScale.BODY_REL * root_scale)
	shadow.queue_redraw()
	_bar = OverheadBarScript.new()
	_bar.scale = root_scale
	add_child(_bar)
	_bar.call("set_offset", OverheadBarScript.CHARACTER_Y_OFFSET)
	_bar.call("set_health", health, max_health)
	_play_clip()


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			sprite.modulate = TINT
	if _is_network_visual:
		_process_network_visual(delta)
		return
	lifespan -= delta
	if lifespan <= 0.0:
		_die()
		return
	_update_target(delta)
	_process_movement(delta)
	_process_contact(delta)
	if is_dead:
		return
	_play_clip()
	_broadcast_state(delta)


func _target_ok(t: Variant) -> bool:
	return t != null and is_instance_valid(t) and t.get("is_dead") != true


func _update_target(delta: float) -> void:
	_scan_timer -= delta
	if not _target_ok(_target):
		_target = null
		_in_stance = false
	if _scan_timer > 0.0 or (_target != null and _in_stance):
		return
	_scan_timer = SCAN_INTERVAL
	var best: Node2D = null
	var best_d: float = SEEK_RADIUS
	for e in EnemyQueryScript.candidates(get_tree(), global_position, SEEK_RADIUS + 1.0):
		if not _target_ok(e):
			continue
		var d: float = global_position.distance_to((e as Node2D).global_position)
		if d <= best_d:
			best_d = d
			best = e
	_target = best


func _process_movement(delta: float) -> void:
	_moving = false
	velocity = Vector2.ZERO
	if _target == null:
		return
	var to_target: Vector2 = _target.global_position - global_position
	var dist: float = to_target.length()
	if _in_stance and dist > RESUME_RANGE:
		_in_stance = false
	elif not _in_stance and dist <= STOP_RANGE:
		_in_stance = true
	if _in_stance:
		_face(to_target)
		return
	var dir: Vector2 = _router.direction(global_position, _target.global_position, delta)
	velocity = dir * speed
	_block_terrain()
	move_and_slide()
	_moving = velocity.length() > 4.0
	_face(dir)


func _block_terrain() -> void:
	if GameManager.is_position_blocked_by_walls(global_position):
		return
	if velocity.x != 0.0 and GameManager.is_position_blocked_by_walls(global_position + Vector2(signf(velocity.x) * 10.0, 0.0)):
		velocity.x = 0.0
	if velocity.y != 0.0 and GameManager.is_position_blocked_by_walls(global_position + Vector2(0.0, signf(velocity.y) * 10.0)):
		velocity.y = 0.0


func _face(v: Vector2) -> void:
	if v.length() > 0.1:
		facing = CharAnim.dir_from_vector(v)


func _play_clip() -> void:
	if sprite.sprite_frames == null:
		return
	var clip: String = ("walk_" if _moving else "idle_") + facing
	if _moving and not sprite.sprite_frames.has_animation(clip):
		clip = "run_" + facing
	if sprite.sprite_frames.has_animation(clip) and (sprite.animation != clip or not sprite.is_playing()):
		sprite.play(clip)


func _process_contact(delta: float) -> void:
	_contact_timer -= delta
	if _contact_timer > 0.0:
		return
	var hits: int = 0
	for e in EnemyQueryScript.candidates(get_tree(), global_position, CONTACT_RANGE + 1.0):
		if not _target_ok(e) or e.get("is_frozen") == true or e.get("is_feared") == true:
			continue
		if global_position.distance_to((e as Node2D).global_position) > CONTACT_RANGE:
			continue
		hits += 1
		take_damage(float(e.get("contact_damage")) if "contact_damage" in e else CONTACT_FALLBACK_DAMAGE, e as Node2D)
		if is_dead or hits >= CONTACT_MAX_HITS:
			break
	if hits > 0:
		_contact_timer = CONTACT_TICK


func take_damage(amount: float, source: Node2D = null) -> void:
	if is_dead or amount <= 0.0:
		return
	var dealt: float = amount * Enemy.damage_mult_of(source)
	if _is_network_visual:
		if NetworkManager.is_multiplayer_active and NetworkManager.is_host and owner_peer > 0:
			NetworkManager.forward_decoy_damage.rpc_id(owner_peer, dealt)
		return
	health -= maxf(1.0, dealt * DAMAGE_TAKEN_MULT)
	_flash = HURT_FLASH_TIME
	sprite.modulate = HURT_TINT
	_bar.call("set_health", maxf(0.0, health), max_health)
	if health <= 0.0:
		_die()


func take_forwarded(amount: float) -> void:
	take_damage(amount)


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	died.emit()
	if is_instance_valid(owner_player) and owner_player.has_method("assasin_decoy_burst"):
		owner_player.assasin_decoy_burst(global_position)
	_vanish()


func begin_out() -> void:
	if is_dead:
		return
	is_dead = true
	_vanish()


func _vanish() -> void:
	var scene: Node = get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		var fx: Node2D = PUFF_SCENE.instantiate() as Node2D
		scene.add_child(fx)
		fx.global_position = global_position
	visible = false
	queue_free()


func _broadcast_state(delta: float) -> void:
	if not NetworkManager.is_multiplayer_active or network_instance_id.is_empty():
		return
	_net_timer -= delta
	if _net_timer > 0.0:
		return
	_net_timer = NET_INTERVAL
	NetworkManager.broadcast_pet_state.rpc(multiplayer.get_unique_id(), network_instance_id, global_position, false,
		clampf(health / max_health, 0.0, 1.0), 0.0, net_code())


func net_code() -> int:
	return maxi(0, CharAnim.DIRECTIONS.find(facing)) + (4 if _moving else 0)


func update_network_golem_state(pos: Vector2, _is_attacking: bool, health_ratio: float, _shield_ratio: float, code: int = -1) -> void:
	_net_pos = pos
	if not _net_received:
		_net_received = true
		global_position = pos
	if code >= 0:
		facing = CharAnim.DIRECTIONS[code % 4]
		_moving = code >= 4
		_play_clip()
	var now: float = clampf(health_ratio, 0.0, 1.0) * max_health
	if now < health - 0.01:
		_flash = HURT_FLASH_TIME
		sprite.modulate = HURT_TINT
	health = now
	if _bar != null:
		_bar.call("set_health", health, max_health)


func _process_network_visual(delta: float) -> void:
	if global_position.distance_to(_net_pos) > NET_SNAP_DISTANCE:
		global_position = _net_pos
	else:
		global_position = global_position.lerp(_net_pos, minf(1.0, delta * NET_FOLLOW_RATE))
