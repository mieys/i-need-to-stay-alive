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

var saw_dur: float = 0.0
var saw_tick: float = 0.2
var saw_radius: float = 32.0
var saw_ratio: float = 0.5
var saw_slow: float = 0.0
var saw_ramp: float = 0.0
var saw_ramp_max: float = 0.0
var saw_next_dur: float = 0.0
var saw_next_range: float = 0.0
var saws_done: int = 0
var saw_cut_short: bool = false
var hops_done: int = 0
var net_pid: int = 0:
	set(v):
		net_pid = v
		if v != 0 and get_meta("network_spawned", false):
			_net_copies[v] = get_instance_id()
var _throw_hits: Array = []
var _saw_left: float = 0.0
var _saw_tick_left: float = 0.0
var _saw_ticks: int = 0
var _saw_at: Vector2 = Vector2.ZERO
var _saw_main: Node = null
var _saw_counts: Dictionary = {}
var _saw_slow_until: Dictionary = {}
var _leg_left: float = 0.0
var _leg_target: Node2D = null
var _await_leg: float = 0.0
const LEG_REACH := 1.25
const LEG_PAD := 24.0
const LIFE_MAX := 14.0
const SAW_EPS := 0.0005
const SAW_SPIN_MULT := 1.4
const SAW_CUTS := 2
const SAW_SOUND_EVERY := 2
const SAW_SOUND_DB := -6.0
const SAW_SLOW_DUR := 0.6
const SAW_SLOW_REFRESH := 0.35
const SAW_REACH_PAD := 34.0
const NET_LEG_WAIT := 0.35
const NET_SNAP := 120.0
const NET_CATCH_UP := 1.5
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

const WeaponTierArtScript := preload("res://scripts/weapon_tier_art.gd")
const CrowdGuardScript := preload("res://scripts/crowd_guard.gd")
const RotFrames := preload("res://assets/weapons/chakram/spin_frames.tres")
const WhirlFrames := preload("res://assets/fx/chakram/whirl_frames.tres")
const CutFrames := preload("res://assets/fx/chakram/cut_frames.tres")
const BiteFrames := preload("res://assets/fx/chakram/bite_frames.tres")
const PingFrames := preload("res://assets/fx/chakram/ping_frames.tres")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const CatchFrames := preload("res://assets/fx/chakram/catch_frames.tres")
const ROT_STEPS := 24
const SPIN_LOOP_SEC := 0.792
var _spin_synced_deg: float = 0.0
const ICON_SCALE := 0.33
const ART_WORLD_PX := WeaponTierArtScript.WORLD_PX * 1.3
const BODY_SCALE := ART_WORLD_PX / WeaponTierArtScript.OWNER_ROOT_SCALE
const TrailShader := preload("res://shaders/cakram_iz.gdshader")
const TRAIL_POINTS := 12
const TRAIL_TIME := 0.17
const TRAIL_MAX_LEN := 58.0
const TRAIL_MIN_LEN := 5.0
const TRAIL_RADIUS := 13.0
const MillFrames := preload("res://assets/fx/chakram/mill_frames.tres")
const MILL_FADE := 0.15
const HIT_PULSE_TIME := 0.14
const HIT_PULSE_SCALE := 0.22
const CUT_JITTER := 0.2
var _body: AnimatedSprite2D = null
var _whirl: AnimatedSprite2D = null
var _ping: AnimatedSprite2D = null
var _mill: AnimatedSprite2D = null
var _mill_k: float = 0.0
var _trail: Node2D = null
var _trail_mat: ShaderMaterial = null
var _trail_pos: PackedVector2Array = PackedVector2Array()
var _trail_age: PackedFloat32Array = PackedFloat32Array()
var _hit_pulse: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(LIFE_MAX).timeout.connect(_on_timeout)
	if bullet:
		bullet.visible = false
	_trail_mat = ShaderMaterial.new()
	_trail_mat.shader = TrailShader
	_trail_mat.set_shader_parameter("sanat_px", ART_WORLD_PX)
	_trail = Node2D.new()
	_trail.name = "Trail"
	_trail.material = _trail_mat
	_trail.visible = false
	_trail.draw.connect(func() -> void: _trail.draw_rect(Rect2(0.0, 0.0, 1.0, 1.0), Color.WHITE))
	add_child(_trail)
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


func _spin_deg() -> float:
	return spin_speed_deg * (SAW_SPIN_MULT if _saw_left > 0.0 else 1.0)


func _sync_spin_sound() -> void:
	var deg: float = _spin_deg()
	if is_equal_approx(_spin_synced_deg, deg):
		return
	_spin_synced_deg = deg
	var snd := get_node_or_null("Sound") as AudioStreamPlayer2D
	if snd:
		snd.pitch_scale = clampf(absf(deg) / 360.0 * SPIN_LOOP_SEC, 0.5, 2.5)


func _move_physics(delta: float) -> void:
	_sync_spin_sound()
	rotation += deg_to_rad(_spin_deg()) * delta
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
	_update_hit_pulse(delta)
	_update_mill(delta, rot_frame)
	if _await_leg > 0.0:
		_await_leg -= delta
		if _await_leg <= 0.0:
			_begin_return()
		_update_trail(delta)
		return
	if _saw_left > 0.0:
		_saw_step(delta)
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
	if _leg_left > 0.0:
		_leg_step(delta)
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
	if _trail == null:
		return
	for i in range(_trail_age.size()):
		_trail_age[i] += delta
	_trail_pos.insert(0, global_position)
	_trail_age.insert(0, 0.0)
	while _trail_pos.size() > TRAIL_POINTS or (_trail_pos.size() > 1 and _trail_age[_trail_age.size() - 1] > TRAIL_TIME):
		_trail_pos.remove_at(_trail_pos.size() - 1)
		_trail_age.remove_at(_trail_age.size() - 1)
	var grow: float = _art_grow()
	var max_len: float = TRAIL_MAX_LEN * grow
	var pts: PackedVector2Array = PackedVector2Array([global_position])
	var length: float = 0.0
	var box := Rect2(global_position, Vector2.ZERO)
	for i in range(1, _trail_pos.size()):
		var prev: Vector2 = pts[pts.size() - 1]
		var next: Vector2 = _trail_pos[i]
		var seg: float = prev.distance_to(next)
		if length + seg > max_len:
			next = prev.move_toward(next, max_len - length)
			seg = max_len - length
		length += seg
		pts.append(next)
		box = box.expand(next)
		if length >= max_len - 0.01:
			break
	_trail.visible = length >= TRAIL_MIN_LEN
	if not _trail.visible:
		return
	var count: int = pts.size()
	pts.resize(TRAIL_POINTS)
	var radius: float = TRAIL_RADIUS * grow
	box = box.grow(radius + ART_WORLD_PX * 2.0)
	_trail.global_transform = Transform2D(Vector2(box.size.x, 0.0), Vector2(0.0, box.size.y), box.position)
	_trail_mat.set_shader_parameter("noktalar", pts)
	_trail_mat.set_shader_parameter("adet", count)
	_trail_mat.set_shader_parameter("boy", length)
	_trail_mat.set_shader_parameter("yaricap", radius)


func _reset_trail() -> void:
	_trail_pos.clear()
	_trail_age.clear()


func _update_hit_pulse(delta: float) -> void:
	if _hit_pulse <= 0.0:
		return
	_hit_pulse = maxf(0.0, _hit_pulse - delta)
	var k: float = _hit_pulse / HIT_PULSE_TIME
	var s: Vector2 = Vector2.ONE * BODY_SCALE * (1.0 + HIT_PULSE_SCALE * k * k)
	if _body:
		_body.scale = s
	if _whirl:
		_whirl.scale = s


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
	var at: Vector2 = (player_node.global_position if is_instance_valid(player_node) else global_position) + Vector2(0, -10)
	var host: Node = player_node if is_instance_valid(player_node) else null
	if is_instance_valid(return_anchor):
		at = return_anchor.global_position
		host = return_anchor.get_parent()
	if not (host is Node2D) or not host.is_inside_tree() or not (host as Node2D).is_visible_in_tree():
		host = get_tree().current_scene
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = CatchFrames
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.z_index = 20
	fx.modulate.a = modulate.a
	host.add_child(fx)
	fx.global_transform = Transform2D(0.0, Vector2.ONE * ART_WORLD_PX, 0.0, at)
	fx.play("play")
	fx.animation_finished.connect(fx.queue_free)


func _on_body_entered(body: Node) -> void:
	if not is_instance_valid(body) or not body.is_in_group("enemies"):
		return
	if _saw_left > 0.0:
		return
	if _leg_left > 0.0:
		_leg_contact(body)
		return
	var pausing: bool = _pause_left > 0.0
	if pausing and not pause_hits:
		return
	if _returning and not pausing and not hit_on_return:
		return
	if get_meta("network_spawned", false):
		if _hit_this_leg.has(body) or _await_leg > 0.0:
			return
		_hit_this_leg.append(body)
		_spawn_impact()
		_spawn_cut(_contact_point(body))
		_play_impact_sound()
		_grow_on_hit()
		if not _returning and not enchant_pierce_all:
			if saw_dur > 0.0:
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
	var contact: Vector2 = _contact_point(body)
	BalanceLogScript.tag_weapon(source_weapon)
	CrowdGuardScript.strike(body, not _throw_hits.is_empty() and not _throw_hits.has(body), hit_dmg, hit_crit, shield_pen_percent)
	_throw_hits.append(body)
	_grow_on_hit()
	if is_instance_valid(source_weapon) and source_weapon.has_method("enchant_on_projectile_hit"):
		source_weapon.enchant_on_projectile_hit(self, body, damage, not _returning)
	if not _shaman_burn_used and body.has_method("try_shaman_weapon_burn"):
		_shaman_burn_used = body.try_shaman_weapon_burn()
	_spawn_impact()
	_spawn_cut(contact)
	_play_impact_sound()
	if not _returning and not enchant_pierce_all:
		if saw_dur > 0.0:
			_saw_main = body
			_begin_saw(saw_dur, saw_tick)
			return
		_begin_return()


func hit_count() -> int:
	return _throw_hits.size()


func _is_puppet() -> bool:
	return bool(get_meta("network_spawned", false))


func _begin_saw(dur: float, first_tick: float) -> void:
	_saw_left = dur
	_saw_tick_left = first_tick
	_saw_ticks = 0
	saw_cut_short = false
	_saw_at = global_position
	_returning = false
	_await_leg = 0.0
	_leg_left = 0.0
	_leg_target = null
	saws_done += 1
	if not _is_puppet() and is_instance_valid(source_weapon) and source_weapon.has_method("enchant_on_boomerang_saw"):
		source_weapon.enchant_on_boomerang_saw(self, dur)


func _saw_step(delta: float) -> void:
	global_position = global_position.move_toward(_saw_at, speed * NET_CATCH_UP * delta)
	_saw_left -= delta
	_saw_tick_left -= delta
	while _saw_tick_left <= SAW_EPS and not saw_cut_short:
		_saw_tick_left += maxf(0.05, saw_tick)
		_saw_bite()
	if _saw_left <= SAW_EPS or saw_cut_short:
		_end_saw()


func _end_saw() -> void:
	_saw_left = 0.0
	if saw_next_dur > 0.0 and hops_done == 0:
		if _is_puppet():
			_await_leg = NET_LEG_WAIT
			return
		if _start_hop():
			return
	_begin_return()


func _saw_can_bite() -> bool:
	if not is_instance_valid(source_weapon):
		return true
	var b: Variant = source_weapon.get("enchant_behavior")
	return not is_instance_valid(b) or not b.has_method("can_act") or bool(b.call("can_act"))


func _saw_bodies() -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	var w: Object = EnemyWorldHits.world(get_tree())
	var raw: Array = w.call("query_segment", global_position, global_position, saw_radius) if w != null else Enemy.get_enemies_near(get_tree(), global_position, saw_radius + SAW_REACH_PAD)
	for e in raw:
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if w == null and minf(global_position.distance_to((e as Node2D).global_position), global_position.distance_to(EnemyAim.point(e))) > saw_radius:
			continue
		out.append(e)
	return out


func _saw_bite() -> void:
	var puppet: bool = _is_puppet()
	if not puppet and not _saw_can_bite():
		return
	var bodies: Array = _saw_bodies()
	if bodies.is_empty():
		saw_cut_short = not puppet
		return
	for i in range(mini(SAW_CUTS, bodies.size())):
		_spawn_saw_cut(bodies[(_saw_ticks + i) % bodies.size()])
	if _saw_ticks % SAW_SOUND_EVERY == 0:
		_play_impact_sound(SAW_SOUND_DB)
	_saw_ticks += 1
	if puppet:
		return
	for e in bodies:
		if is_instance_valid(e) and e.get("is_dead") != true:
			_saw_hit(e)


func _saw_hit(e: Node) -> void:
	var id: int = e.get_instance_id()
	var n: int = int(_saw_counts.get(id, 0))
	_saw_counts[id] = n + 1
	if not _throw_hits.has(e):
		_throw_hits.append(e)
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if saw_slow > 0.0 and now >= float(_saw_slow_until.get(id, 0.0)) and e.has_method("apply_element"):
		_saw_slow_until[id] = now + SAW_SLOW_REFRESH
		e.call("apply_element", "slow", {"pct": saw_slow, "dur": SAW_SLOW_DUR})
	BalanceLogScript.tag_weapon(source_weapon)
	CrowdGuardScript.strike(e, e != _saw_main, damage * saw_ratio * (1.0 + minf(saw_ramp * float(n), saw_ramp_max)), is_crit, shield_pen_percent)


func _spawn_saw_cut(e: Node2D) -> void:
	var off: Vector2 = (EnemyAim.point(e) - global_position).limit_length(saw_radius * 0.85)
	_spawn_cut(global_position + off, off.angle() + PI * 0.5, true)


func _start_hop() -> bool:
	var nxt: Node2D = _pick_hop_target()
	if nxt == null:
		return false
	hops_done += 1
	_leg_target = nxt
	_aim_leg(EnemyAim.point(nxt))
	if is_instance_valid(source_weapon) and source_weapon.has_method("enchant_on_boomerang_bounce"):
		source_weapon.enchant_on_boomerang_bounce(self, _saw_main if is_instance_valid(_saw_main) else null, nxt)
	return true


func _aim_leg(to: Vector2) -> void:
	var d: Vector2 = to - global_position
	if d.length() > 0.5:
		direction = d.normalized()
	_leg_left = d.length() * LEG_REACH + LEG_PAD


func _pick_hop_target() -> Node2D:
	if not is_inside_tree() or saw_next_range <= 0.0:
		return null
	var best: Node2D = null
	var best_d: float = INF
	var best_cut: Node2D = null
	var best_cut_d: float = INF
	var can_check: bool = is_instance_valid(source_weapon) and source_weapon.has_method("_can_target")
	for e in Enemy.get_enemies_near(get_tree(), global_position, saw_next_range):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if can_check and not bool(source_weapon.call("_can_target", e)):
			continue
		var d: float = (e as Node2D).global_position.distance_to(global_position)
		if not _throw_hits.has(e):
			if d < best_d:
				best_d = d
				best = e
		elif d > saw_radius and d < best_cut_d:
			best_cut_d = d
			best_cut = e
	return best if best != null else best_cut


func _leg_step(delta: float) -> void:
	if is_instance_valid(_leg_target) and _leg_target.get("is_dead") != true:
		var to: Vector2 = EnemyAim.point(_leg_target) - global_position
		if to.length() > 0.5:
			direction = to.normalized()
	var step: float = speed * enchant_out_speed_mult * delta
	position += direction * step
	_leg_left -= step
	if _leg_left > 0.0:
		return
	_leg_left = 0.0
	if _is_puppet():
		_await_leg = NET_LEG_WAIT
		return
	var bodies: Array = _saw_bodies()
	if bodies.is_empty():
		_begin_return()
		return
	_saw_main = bodies[0]
	_begin_saw(saw_next_dur, 0.0)


func _leg_contact(body: Node) -> void:
	if _is_puppet() or (body != _leg_target and _throw_hits.has(body)):
		return
	_saw_main = body
	_begin_saw(saw_next_dur, 0.0)


func _net_saw(at: Vector2, dur: float) -> void:
	_begin_saw(dur, saw_tick if saws_done == 0 else 0.0)
	_saw_at = at
	if global_position.distance_to(at) > NET_SNAP:
		global_position = at
		_reset_trail()


func _net_leg(at: Vector2, to: Vector2) -> void:
	if global_position.distance_to(at) > NET_SNAP:
		global_position = at
		_reset_trail()
	hops_done += 1
	_saw_left = 0.0
	_await_leg = 0.0
	_returning = false
	_aim_leg(to)


func _net_back() -> void:
	_saw_left = 0.0
	_await_leg = 0.0
	_leg_left = 0.0
	_begin_return()


static func apply_net(kind: String, at: Vector2, data: Dictionary) -> void:
	var pid: int = int(data.get("pid", 0))
	var id: int = int(_net_copies.get(pid, 0))
	if id == 0:
		return
	var c: Object = instance_from_id(id)
	if c == null or not is_instance_valid(c) or not c.has_method("_net_leg"):
		_net_copies.erase(pid)
		return
	match kind:
		"chakram_saw":
			c.call("_net_saw", at, clampf(float(data.get("dur", 1.2)), 0.0, 6.0))
		"chakram_leg":
			c.call("_net_leg", at, Vector2(data.get("to", at)))
		"chakram_back":
			c.call("_net_back")


func _update_mill(delta: float, rot_frame: int) -> void:
	_mill_k = move_toward(_mill_k, 1.0 if _saw_left > MILL_FADE else 0.0, delta / MILL_FADE)
	if _mill_k <= 0.0:
		if _mill:
			_mill.visible = false
		return
	if _mill == null:
		_mill = AnimatedSprite2D.new()
		_mill.name = "Mill"
		_mill.sprite_frames = MillFrames
		_mill.animation = &"spin"
		_mill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_mill)
		move_child(_mill, _whirl.get_index())
	_mill.visible = true
	_mill.rotation = -rotation
	_mill.frame = rot_frame
	_mill.scale = Vector2.ONE * BODY_SCALE * lerpf(0.6, 1.0, _mill_k)
	_mill.modulate.a = _mill_k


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


func _contact_point(body: Node) -> Vector2:
	if not (body is Node2D):
		return global_position
	var aim: Vector2 = EnemyAim.point(body as Node2D)
	return global_position.lerp(aim, 0.7)


func _spawn_cut(at: Vector2, angle: float = INF, bite: bool = false) -> void:
	if not bite:
		_hit_pulse = HIT_PULSE_TIME
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = BiteFrames if bite else CutFrames
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.z_index = 20
	get_tree().current_scene.add_child(fx)
	fx.modulate.a = modulate.a
	fx.global_position = at
	var base_angle: float = angle if is_finite(angle) else (direction if not direction.is_zero_approx() else Vector2.RIGHT).angle()
	fx.global_rotation = base_angle + randf_range(-CUT_JITTER, CUT_JITTER)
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


func _play_impact_sound(extra_db: float = 0.0) -> void:
	if impact_sounds.is_empty():
		return
	var s := AudioStreamPlayer2D.new()
	s.stream = impact_sounds[randi() % impact_sounds.size()]
	s.volume_db = impact_sound_volume_db + extra_db
	s.pitch_scale = randf_range(1.0 - impact_pitch_jitter, 1.0 + impact_pitch_jitter)
	s.max_distance = 1500.0
	s.global_position = global_position
	get_tree().current_scene.add_child(s)
	s.play()
	s.finished.connect(s.queue_free)
