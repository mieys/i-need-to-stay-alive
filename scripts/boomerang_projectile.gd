extends Area2D


@export var speed: float = 460.0
@export var throw_distance: float = 360.0
@export var spin_speed_deg: float = 900.0
@export var impact_scene: PackedScene
@export var impact_offset: Vector2 = Vector2.ZERO
@export var impact_sounds: Array[AudioStream] = []
@export var impact_sound_volume_db: float = -8.79
@export var impact_pitch_jitter: float = 0.08
@export var return_arrival_distance: float = 24.0

const APEX_SPEED_MIN := 0.35
const RETURN_RAMP_TIME := 0.3
var _return_ramp: float = 1.0

var direction: Vector2 = Vector2.RIGHT
var damage: float = 10.0
var source_weapon: Node = null
var apex_pause: float = 0.0
var _pause_left: float = 0.0
var _pause_clear: float = 0.0
var _apex_done: bool = false
var enchant_pierce_all: bool = false
var enchant_grow: float = 0.0
var enchant_grow_max: float = 1.0
var enchant_titan: bool = false
var enchant_grow_start: float = 1.0
var enchant_size_dmg: float = 0.0
var enchant_out_speed_mult: float = 1.0
var _grow_init: bool = false
var hit_on_return: bool = false
var enchant_return_speed_mult: float = 1.0
var return_crit: bool = false
var pause_hits: bool = true
var _grow_factor: float = 1.0
var _grow_base_scale: Vector2 = Vector2.ZERO
var is_crit: bool = false
var shield_pen_percent: float = 0.0

var bounce_left: int = 0
var bounce_range: float = 0.0
var bounce_dmg_mult: float = 1.0
var bounces_done: int = 0
var net_pid: int = 0:
	set(v):
		net_pid = v
		if v != 0 and get_meta("network_spawned", false):
			_net_copies[v] = get_instance_id()
var _throw_hits: Array = []
var _first_damage: float = -1.0
var _leg_left: float = 0.0
var _await_leg: float = 0.0
var _leg_grace: float = 0.0
const LEG_REACH := 1.25
const LEG_PAD := 24.0
const NET_LEG_WAIT := 0.35
const NET_LEG_SNAP := 20.0
const NET_LEG_GRACE := 0.12
static var _net_copies: Dictionary = {}

var return_callback_target: Node = null
var player_node: Node2D = null
var return_anchor: Node2D = null

var _traveled: float = 0.0
var _returning: bool = false
var _hit_this_leg: Array = []

var _shaman_burn_used: bool = false

@onready var bullet: Sprite2D = get_node_or_null("Bullet")
@onready var spin_fx: AnimatedSprite2D = get_node_or_null("SpinFx")
var _base_bullet_scale: Vector2 = Vector2.ONE

@onready var _trail_nodes: Array = [
	get_node_or_null("Trail1"),
	get_node_or_null("Trail2"),
	get_node_or_null("Trail3"),
]
const TRAIL_FOLLOW_SPEEDS := [22.0, 14.0, 9.0]

const WeaponTierArtScript := preload("res://scripts/weapon_tier_art.gd")
const RotFrames := preload("res://assets/weapons/chakram/spin_frames.tres")
const WhirlFrames := preload("res://assets/fx/chakram/whirl_frames.tres")
const CutFrames := preload("res://assets/fx/chakram/cut_frames.tres")
const PingFrames := preload("res://assets/fx/chakram/ping_frames.tres")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const CatchFrames := preload("res://assets/fx/chakram/catch_frames.tres")
const ROT_STEPS := 24
const SPIN_LOOP_SEC := 0.792
var _spin_synced_deg: float = 0.0
const ICON_SCALE := 0.33
const ART_WORLD_PX := WeaponTierArtScript.WORLD_PX * 1.3
const BODY_SCALE := ART_WORLD_PX / WeaponTierArtScript.OWNER_ROOT_SCALE
const GHOST_SCALE := 0.85
const GHOST_ALPHA := 0.34
const GHOST_TINT := Color(1.0, 1.0, 1.0)
var _body: AnimatedSprite2D = null
var _whirl: AnimatedSprite2D = null
var _ping: AnimatedSprite2D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(6.0).timeout.connect(_on_timeout)
	if bullet:
		bullet.visible = false
	_whirl = AnimatedSprite2D.new()
	_whirl.name = "Whirl"
	_whirl.sprite_frames = WhirlFrames
	_whirl.animation = &"spin"
	_whirl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_whirl.scale = Vector2.ONE * BODY_SCALE
	add_child(_whirl)
	_body = AnimatedSprite2D.new()
	_body.name = "Body"
	_body.sprite_frames = RotFrames
	_body.animation = &"spin"
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body.scale = Vector2.ONE * BODY_SCALE
	add_child(_body)
	_base_bullet_scale = _body.scale
	if spin_fx:
		spin_fx.visible = false
	for i in range(_trail_nodes.size()):
		var tn: AnimatedSprite2D = _trail_nodes[i]
		if tn:
			tn.sprite_frames = WhirlFrames
			tn.animation = &"spin"
			tn.stop()
			tn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tn.visible = false
			tn.modulate = Color(GHOST_TINT.r, GHOST_TINT.g, GHOST_TINT.b, GHOST_ALPHA)
	for t in _trail_nodes:
		if t:
			t.global_position = global_position


func _physics_process(delta: float) -> void:
	if not _grow_init:
		_grow_init = true
		if enchant_grow > 0.0 and enchant_grow_start > 1.0:
			_set_grow(minf(enchant_grow_max, enchant_grow_start))
	_move_physics(delta)
	_ew_poll_hits()


const EnemyAim := preload("res://scripts/enemy_aim.gd")
const EnemyWorldHits := preload("res://scripts/enemy_world/enemy_world_hits.gd")
var _ew_hits: RefCounted = null


func _ew_poll_hits() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	var w: Object = EnemyWorldHits.world(get_tree())
	if w == null:
		return
	if _ew_hits == null:
		_ew_hits = EnemyWorldHits.new()
	for e in _ew_hits.poll(w, global_position, EnemyWorldHits.shape_radius(self)):
		if is_instance_valid(e):
			_on_body_entered(e)
	_ew_hits.mark(global_position)


func _sync_spin_sound() -> void:
	if is_equal_approx(_spin_synced_deg, spin_speed_deg):
		return
	_spin_synced_deg = spin_speed_deg
	var snd := get_node_or_null("Sound") as AudioStreamPlayer2D
	if snd:
		snd.pitch_scale = clampf(absf(spin_speed_deg) / 360.0 * SPIN_LOOP_SEC, 0.5, 2.5)


func _move_physics(delta: float) -> void:
	_sync_spin_sound()
	rotation += deg_to_rad(spin_speed_deg) * delta
	if spin_fx:
		spin_fx.rotation = -rotation
	var rot_frame: int = int(fposmod(rotation, TAU) / TAU * float(ROT_STEPS)) % ROT_STEPS
	if _body:
		_body.rotation = -rotation
		_body.frame = rot_frame
	if _whirl:
		_whirl.rotation = -rotation
		_whirl.frame = rot_frame
	if is_instance_valid(_ping):
		_ping.rotation = -rotation
	for i in range(_trail_nodes.size()):
		if _trail_nodes[i]:
			(_trail_nodes[i] as AnimatedSprite2D).frame = (rot_frame - i - 1 + ROT_STEPS) % ROT_STEPS
	_leg_grace = maxf(0.0, _leg_grace - delta)
	if _await_leg > 0.0:
		_await_leg -= delta
		if _await_leg <= 0.0:
			_begin_return()
		_update_trail(delta)
		return
	if _pause_left > 0.0:
		_pause_left -= delta
		_pause_clear -= delta
		if _pause_clear <= 0.0:
			_pause_clear = 0.33
			_hit_this_leg.clear()
		_update_trail(delta)
		return
	if not _returning and bounces_done > 0:
		var leg_step: float = speed * enchant_out_speed_mult * delta
		position += direction * leg_step
		_leg_left -= leg_step
		if _leg_left <= 0.0:
			_begin_return()
		_update_trail(delta)
		return
	if not _returning:
		var t: float = clampf(_traveled / maxf(1.0, throw_distance), 0.0, 1.0)
		var step: float = speed * enchant_out_speed_mult * lerpf(1.0, APEX_SPEED_MIN, t * t) * delta
		position += direction * step
		_traveled += step
		if _traveled >= throw_distance:
			_spawn_ping()
			_begin_return()
		_update_trail(delta)
		return
	if not is_instance_valid(player_node) and not is_instance_valid(return_anchor):
		_finish()
		return
	var to_player: Vector2 = _return_point() - global_position
	_return_ramp = minf(1.0, _return_ramp + delta / RETURN_RAMP_TIME)
	var ease_out: float = 1.0 - (1.0 - _return_ramp) * (1.0 - _return_ramp)
	var ret_step: float = speed * enchant_return_speed_mult * lerpf(APEX_SPEED_MIN, 1.0, ease_out) * delta
	var arrive: float = maxf(RETURN_SLOT_ARRIVAL, ret_step) if is_instance_valid(return_anchor) else return_arrival_distance
	if to_player.length() <= arrive:
		if is_instance_valid(return_anchor):
			global_position = return_anchor.global_position
		_finish()
		return
	direction = to_player.normalized()
	position += direction * ret_step
	_update_trail(delta)


const RETURN_SLOT_ARRIVAL := 6.0


func _return_point() -> Vector2:
	if is_instance_valid(return_anchor):
		return return_anchor.global_position
	return player_node.global_position if is_instance_valid(player_node) else global_position


func _begin_return() -> void:
	if _returning:
		return
	_returning = true
	_return_ramp = 0.0
	_hit_this_leg.clear()
	if _apex_done:
		return
	_apex_done = true
	if apex_pause > 0.0:
		_pause_left = apex_pause
		_pause_clear = 0.33
	if not get_meta("network_spawned", false) and is_instance_valid(source_weapon) and source_weapon.has_method("enchant_on_boomerang_apex"):
		Callable(source_weapon, "enchant_on_boomerang_apex").call_deferred(self)


func _update_trail(delta: float) -> void:
	for i in range(_trail_nodes.size()):
		var t = _trail_nodes[i]
		if not t:
			continue
		var speed_factor: float = TRAIL_FOLLOW_SPEEDS[i] if i < TRAIL_FOLLOW_SPEEDS.size() else 10.0
		t.global_position = t.global_position.lerp(global_position, clamp(speed_factor * delta, 0.0, 1.0))
		t.global_scale = Vector2.ONE * BODY_SCALE * GHOST_SCALE * absf(global_scale.x)
		t.visible = i == 0


func _on_timeout() -> void:
	if is_instance_valid(self):
		_finish()


func _finish() -> void:
	_spawn_catch_sparkle()
	if get_meta("network_spawned", false):
		queue_free()
		return
	if is_instance_valid(source_weapon) and source_weapon.has_method("enchant_on_boomerang_caught"):
		source_weapon.enchant_on_boomerang_caught(self)
	if is_instance_valid(return_callback_target) and return_callback_target.has_method("_on_boomerang_returned"):
		return_callback_target._on_boomerang_returned()
	queue_free()


func _spawn_catch_sparkle() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = CatchFrames
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.scale = Vector2.ONE * ART_WORLD_PX
	fx.z_index = 20
	get_tree().current_scene.add_child(fx)
	if is_instance_valid(return_anchor):
		fx.global_position = return_anchor.global_position
	else:
		fx.global_position = (player_node.global_position if is_instance_valid(player_node) else global_position) + Vector2(0, -10)
	fx.play("play")
	fx.animation_finished.connect(fx.queue_free)


func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body) or not body.is_in_group("enemies"):
		return
	var pausing: bool = _pause_left > 0.0
	if pausing and not pause_hits:
		return
	if _returning and not pausing and not hit_on_return:
		return
	if get_meta("network_spawned", false):
		if _hit_this_leg.has(body) or _await_leg > 0.0 or _leg_grace > 0.0:
			return
		_hit_this_leg.append(body)
		_spawn_impact()
		_spawn_cut()
		_play_impact_sound()
		_grow_on_hit()
		if not _returning and not enchant_pierce_all:
			if bounce_left > 0:
				_await_leg = NET_LEG_WAIT
			else:
				_begin_return()
		return
	if not body.has_method("take_damage"):
		return
	if _hit_this_leg.has(body):
		return
	_hit_this_leg.append(body)
	var hit_crit: bool = is_crit
	var hit_dmg: float = damage
	if enchant_size_dmg > 0.0 and _grow_factor > 1.0:
		hit_dmg *= 1.0 + (_grow_factor - 1.0) * enchant_size_dmg
	if _returning and not pausing and return_crit and not is_crit:
		hit_crit = true
		hit_dmg *= float(source_weapon.get("crit_damage")) if is_instance_valid(source_weapon) and "crit_damage" in source_weapon else 2.0
	BalanceLogScript.tag_weapon(source_weapon)
	body.take_damage(hit_dmg, hit_crit, shield_pen_percent)
	_throw_hits.append(body)
	_grow_on_hit()
	if is_instance_valid(source_weapon) and source_weapon.has_method("enchant_on_projectile_hit"):
		source_weapon.enchant_on_projectile_hit(self, body, damage, not _returning)
	if not _shaman_burn_used and body.has_method("try_shaman_weapon_burn"):
		_shaman_burn_used = body.try_shaman_weapon_burn()
	_spawn_impact()
	_spawn_cut()
	_play_impact_sound()
	if not _returning and not enchant_pierce_all:
		if bounce_left > 0 and _try_bounce(body):
			return
		_begin_return()


func hit_count() -> int:
	return _throw_hits.size()


func _try_bounce(from_body: Node) -> bool:
	var nxt: Node2D = _pick_bounce_target((from_body as Node2D).global_position if from_body is Node2D else global_position)
	if nxt == null:
		return false
	if _first_damage < 0.0:
		_first_damage = damage
	bounce_left -= 1
	bounces_done += 1
	damage = _first_damage * bounce_dmg_mult
	var to: Vector2 = EnemyAim.point(nxt) - global_position
	if to.length() > 0.5:
		direction = to.normalized()
	_leg_left = to.length() * LEG_REACH + LEG_PAD
	_hit_this_leg = [from_body]
	if is_instance_valid(source_weapon) and source_weapon.has_method("enchant_on_boomerang_bounce"):
		source_weapon.enchant_on_boomerang_bounce(self, from_body, nxt)
	return true


func _pick_bounce_target(from_pos: Vector2) -> Node2D:
	if not is_inside_tree() or bounce_range <= 0.0:
		return null
	var best: Node2D = null
	var best_d: float = INF
	var can_check: bool = is_instance_valid(source_weapon) and source_weapon.has_method("_can_target")
	for e in Enemy.get_enemies_near(get_tree(), from_pos, bounce_range):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if _throw_hits.has(e) or (can_check and not bool(source_weapon.call("_can_target", e))):
			continue
		var d: float = (e as Node2D).global_position.distance_squared_to(from_pos)
		if d < best_d:
			best_d = d
			best = e
	return best


func _net_leg(at: Vector2, to: Vector2) -> void:
	bounce_left = maxi(0, bounce_left - 1)
	bounces_done += 1
	if global_position.distance_to(at) > NET_LEG_SNAP:
		global_position = at
	var d: Vector2 = to - global_position
	if d.length() > 0.5:
		direction = d.normalized()
	_leg_left = d.length() * LEG_REACH + LEG_PAD
	_returning = false
	_await_leg = 0.0
	_leg_grace = NET_LEG_GRACE
	_hit_this_leg.clear()


static func apply_net_leg(pid: int, at: Vector2, to: Vector2) -> void:
	var id: int = int(_net_copies.get(pid, 0))
	if id == 0:
		return
	var c: Object = instance_from_id(id)
	if c == null or not is_instance_valid(c) or not c.has_method("_net_leg"):
		_net_copies.erase(pid)
		return
	c.call("_net_leg", at, to)


func _exit_tree() -> void:
	if net_pid != 0 and int(_net_copies.get(net_pid, 0)) == get_instance_id():
		_net_copies.erase(net_pid)


func _grow_on_hit() -> void:
	if enchant_grow <= 0.0:
		return
	_set_grow(minf(enchant_grow_max, _grow_factor + enchant_grow))


func _set_grow(factor: float) -> void:
	if _grow_base_scale == Vector2.ZERO:
		_grow_base_scale = scale
	_grow_factor = factor
	scale = _grow_base_scale * factor


func is_grown_max() -> bool:
	return enchant_grow > 0.0 and _grow_factor >= enchant_grow_max - 0.001


func _spawn_impact() -> void:
	if not impact_scene:
		return
	var fx = impact_scene.instantiate()
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position + impact_offset
	if fx is Node2D:
		(fx as Node2D).scale *= preload("res://scripts/weapon_hit_fx.gd").SCALE
	preload("res://scripts/weapon_hit_fx.gd").apply(fx)


func _art_grow() -> float:
	return maxf(0.01, absf(global_scale.x) / WeaponTierArtScript.OWNER_ROOT_SCALE)


func _spawn_cut() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = CutFrames
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.z_index = 20
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position
	fx.global_rotation = (direction if not direction.is_zero_approx() else Vector2.RIGHT).angle()
	fx.global_scale = Vector2.ONE * ART_WORLD_PX * _art_grow()
	fx.play(&"play")
	fx.animation_finished.connect(fx.queue_free)


func _spawn_ping() -> void:
	if is_instance_valid(_ping):
		return
	_ping = AnimatedSprite2D.new()
	_ping.name = "Ping"
	_ping.sprite_frames = PingFrames
	_ping.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ping.scale = Vector2.ONE * BODY_SCALE
	_ping.rotation = -rotation
	add_child(_ping)
	_ping.play(&"play")
	_ping.animation_finished.connect(_ping.queue_free)


func _play_impact_sound() -> void:
	if impact_sounds.is_empty():
		return
	var s := AudioStreamPlayer2D.new()
	s.stream = impact_sounds[randi() % impact_sounds.size()]
	s.volume_db = impact_sound_volume_db
	s.pitch_scale = randf_range(1.0 - impact_pitch_jitter, 1.0 + impact_pitch_jitter)
	s.max_distance = 1500.0
	s.global_position = global_position
	get_tree().current_scene.add_child(s)
	s.play()
	s.finished.connect(s.queue_free)
