extends Node2D


const PetCatalog := preload("res://scripts/pet_catalog.gd")
const PetRouterScript := preload("res://scripts/pet_router.gd")
const GroundShadowScript := preload("res://scripts/ground_shadow.gd")
const OverheadBarScript := preload("res://scripts/overhead_bar.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const AyiFxScript := preload("res://scripts/ayi_fx.gd")
const AyiBushScript := preload("res://scripts/ayi_bush.gd")
const ClawFrames := preload("res://assets/fx/claw/claw_frames.tres")
const RingFrames := preload("res://assets/fx/sovalye/q_taunt_back_frames.tres")

enum S { MOVE, ATK, SIT, SLEEP, WAKEUP, PANIC, FLEE, HIDE, GONE, WAKE, JUMP }

const SRC := "s:evcil_ayi"
const DIRS := ["down", "up", "left", "right"]
const FORWARD := [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]
const SEQ_NAMES := ["pence", "ez", "kukre"]
const SEQ := {
	"pence": [["hazir", 0.09], ["kalk", 0.08], ["yukari", 0.09], ["pence", 0.13, true], ["kalk", 0.07]],
	"ez": [["hazir", 0.11], ["kalk", 0.09], ["yukari", 0.22], ["ez", 0.06], ["ez", 0.15, true], ["son", 0.11]],
	"kukre": [["hazir", 0.12], ["kukre", 0.7, true], ["son", 0.09]],
}
const SIZE := 1.25
const ORIGIN := Vector2(24.0, 39.0)
const WALK_SPEED := 62.0
const RUN_SPEED := 108.0
const FLEE_SPEED := 135.0
const SEEK_RADIUS := 135.0
const ENGAGE_DISTANCE := 27.0
const CLAW_REACH := 40.0
const SLAM_RADIUS := 46.0
const SLAM_KNOCKBACK := 26.0
const CONTACT_RANGE := 38.0
const CONTACT_TICK := 0.5
const BIG_BODY := 12.0
const HIT_TAUNT := 2.5
const ROAR_MIN_FOES := 2
const SCAN_INTERVAL := 0.15
const ATTACK_INTERVAL := 1.2
const MIN_ATTACK_INTERVAL := 0.55
const PANIC_TIME := 0.55
const FLEE_MAX_TIME := 2.2
const FLEE_DISTANCE := 75.0
const BRUSH_SEARCH := 140.0
const BUSH_NEAR := 42.0
const HIDE_TIME := 1.9
const WAKE_TIME := 0.8
const JUMP_TIME := 0.42
const JUMP_HEIGHT := 22.0
const SIT_AFTER := 5.0
const SLEEP_AFTER := 3.5
const UP_SLEEP := 0.75
const UP_SIT := 0.3
const UP_FAST := 0.2
const HEEL := Vector2(26.0, 4.0)
const WARP_DISTANCE := 480.0
const STUCK_SECONDS := 1.5
const OWNER_STILL_SPEED := 8.0
const FLASH_GAP := 0.45
const FLASH_TIME := 0.07
const HURT_TINT := Color(1.0, 0.8, 0.76)
const BAR_SCALE := 0.5
const BAR_Y := -40.0
const CLAW_SCALE := 0.62
const NET_INTERVAL := 0.12
const NET_HEARTBEAT := 5.0
const NET_FOLLOW_RATE := 12.0
const NET_SNAP_DISTANCE := 220.0

var owner_player: Node2D = null
var is_puppet: bool = false
var taunt_only: bool = true
var taunt_closed: bool = false
var is_dead: bool = false
var max_health: float = 100.0
var health: float = 100.0
var _body_radius: float = 15.0

var state: int = S.MOVE
var _t: float = 0.0
var _face: int = 0
var _moving: bool = false
var _fast: bool = false
var _walk_t: float = 0.0
var _seq: String = ""
var _seq_i: int = 0
var _seq_t: float = 0.0
var _seq_fired: bool = false
var _seq_speed: float = 1.0
var _combo: int = 0
var _attack_cd: float = 0.0
var _roar_cd: float = 0.4
var _cooldown: float = 0.0
var _target: Node2D = null
var _foes_near: bool = false
var _scan_t: float = 0.0
var _contact_t: float = 0.0
var _loss_budget: float = 0.0
var _hedef: Vector2 = Vector2.ZERO
var _from: Vector2 = Vector2.ZERO
var _up_time: float = 0.0
var _up_lie: bool = false
var _still: float = 0.0
var _owner_prev: Vector2 = Vector2.INF
var _owner_vel: Vector2 = Vector2.ZERO
var _stuck_t: float = 0.0
var _stuck_sample: float = 0.0
var _stuck_ref: Vector2 = Vector2.ZERO
var _router = PetRouterScript.new()
var _flash: float = 0.0
var _flash_gap: float = 0.0
var _sprite: AnimatedSprite2D = null
var _shadow: Node2D = null
var _bar: Node2D = null
var _fx: Node2D = null
var _bush: Node2D = null
var _net_t: float = 0.0
var _net_idle: float = NET_HEARTBEAT - 1.0
var _net_pos: Vector2 = Vector2.INF


func setup(body: Node2D, puppet: bool) -> void:
	owner_player = body
	is_puppet = puppet
	name = "AyiEvcil" if not puppet else "AyiEvcil_%d" % int(body.get("peer_id"))
	body.tree_exiting.connect(_on_owner_gone)
	_shadow = GroundShadowScript.new()
	_shadow.name = "Shadow"
	add_child(_shadow)
	_shadow.set_process(false)
	_shadow.set("radius", Vector2(11.0, 4.0) * SIZE)
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "AnimatedSprite2D"
	_sprite.sprite_frames = PetCatalog.frames("ayi")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	_sprite.offset = -ORIGIN
	_sprite.scale = Vector2.ONE * SIZE
	add_child(_sprite)
	_bar = OverheadBarScript.new()
	_bar.scale = Vector2.ONE * BAR_SCALE
	add_child(_bar)
	_bar.call("set_offset", BAR_Y / BAR_SCALE)
	_fx = AyiFxScript.new()
	add_child(_fx)
	set_meta("_foot_visual", self)
	set_meta("_foot_local", 0.0)
	set_meta("_depth_extent", Vector2(15.0, 32.0) * SIZE)
	add_to_group("player_allies")
	if not puppet:
		_refresh_max_health()
		health = max_health
	_loss_budget = max_health * PetCatalog.AYI_MAX_LOSS_PER_SEC
	global_position = _heel_point()
	_stuck_ref = global_position
	_net_pos = global_position
	_update_bar()
	_update_visual()


func _on_owner_gone() -> void:
	if is_instance_valid(_bush):
		_bush.queue_free()
	if is_inside_tree():
		queue_free()


func cooldown_fraction() -> float:
	if state == S.GONE:
		return clampf(_cooldown / PetCatalog.AYI_COOLDOWN, 0.0, 1.0)
	return 1.0 if state == S.HIDE else 0.0


func cooldown_left() -> float:
	return _cooldown if state == S.GONE else 0.0


func is_fighting_state() -> bool:
	return state <= S.WAKEUP


func current_clip() -> StringName:
	return _sprite.animation


func _process(delta: float) -> void:
	if not is_instance_valid(owner_player):
		return
	delta = minf(delta, 0.1)
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	_flash_gap = maxf(0.0, _flash_gap - delta)
	if is_puppet:
		_process_puppet(delta)
	else:
		_process_owner(delta)
	_process_shared(delta)
	_update_visual()


func _process_owner(delta: float) -> void:
	_track_owner(delta)
	_attack_cd -= delta
	_roar_cd -= delta
	_loss_budget = minf(max_health * PetCatalog.AYI_MAX_LOSS_PER_SEC, _loss_budget + max_health * PetCatalog.AYI_MAX_LOSS_PER_SEC * delta)
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = SCAN_INTERVAL
		_refresh_max_health()
		_scan()
	if is_fighting_state():
		_process_contact(delta)
	match state:
		S.MOVE:
			_process_move(delta)
		S.SIT, S.SLEEP:
			_process_rest(delta)
		S.WAKEUP:
			if _t > _up_time:
				_enter(S.MOVE)
		S.PANIC:
			if _t > PANIC_TIME:
				_enter(S.FLEE)
		S.FLEE:
			_process_flee(delta)
		S.HIDE:
			if _t > HIDE_TIME:
				_cooldown = PetCatalog.AYI_COOLDOWN
				_enter(S.GONE)
		S.GONE:
			_cooldown = maxf(0.0, _cooldown - delta * PetCatalog.cd_rate(owner_player))
			if _cooldown <= 0.0 and not _passive():
				_from = _open_spot(owner_player.global_position, HEEL + Vector2(8.0, 2.0))
				_hedef = _from + Vector2(0.0, 24.0)
				if GameManager.is_position_blocked_by_walls(_hedef):
					_hedef = _from
				_enter(S.WAKE)
		S.WAKE:
			if _t > WAKE_TIME:
				health = max_health
				_update_bar()
				_enter(S.JUMP)
		S.JUMP:
			if _t >= JUMP_TIME:
				_roar_cd = PetCatalog.AYI_ROAR_INTERVAL
				_start_seq("kukre")
	_net_tick(delta)


func _process_puppet(delta: float) -> void:
	if state in [S.JUMP, S.WAKE, S.HIDE, S.GONE]:
		return
	if global_position.distance_to(_net_pos) > NET_SNAP_DISTANCE:
		global_position = _net_pos
	else:
		global_position = global_position.lerp(_net_pos, minf(1.0, delta * NET_FOLLOW_RATE))


func _process_shared(delta: float) -> void:
	if _moving:
		_walk_t += delta
	match state:
		S.ATK:
			_advance_seq(delta)
		S.SLEEP:
			if int(_t / 1.3) != int((_t - delta) / 1.3):
				_fx.call("snore", global_position + Vector2(9.0 if _face == 3 else -9.0, -13.0) * SIZE)
		S.FLEE:
			if randf() < delta * 14.0:
				_fx.call("trail", global_position)
			if _bush == null and global_position.distance_to(_hedef) < BUSH_NEAR:
				_spawn_bush(_hedef)
		S.HIDE:
			if is_instance_valid(_bush):
				if _t < 0.4 or (_t > 0.95 and _t < 1.15):
					_bush.call("rustle")
				_bush.set("eyes", _t > 0.45 and _t < 1.72 and not (_t > 1.05 and _t < 1.15))
				_bush.set("eye_look", -1.0 if _t < 0.8 else (1.0 if _t < 1.05 else 0.0))
		S.WAKE:
			if is_instance_valid(_bush):
				_bush.call("rustle")
		S.JUMP:
			global_position = _from.lerp(_hedef, clampf(_t / JUMP_TIME, 0.0, 1.0))


func _enter(s: int, seq: String = "") -> void:
	var prev: int = state
	state = s
	_t = 0.0
	_moving = false
	if prev == S.SLEEP:
		_fx.call("stop_snore")
	if prev == S.JUMP:
		_fx.call("puff", global_position, 10, 16.0)
		_drop_bush()
	taunt_closed = s >= S.PANIC
	is_dead = s == S.GONE or s == S.WAKE
	match s:
		S.MOVE:
			_fast = prev == S.WAKEUP
		S.ATK:
			_seq = seq
			_seq_i = 0
			_seq_t = 0.0
			_seq_fired = false
		S.PANIC:
			_target = null
			_fx.call("bang", global_position + Vector2(0.0, -36.0 * SIZE), PANIC_TIME)
		S.HIDE:
			if not is_instance_valid(_bush):
				_spawn_bush(global_position)
			_bush.call("rustle")
			_fx.call("leaves", global_position, 9)
		S.GONE:
			if prev == S.HIDE:
				_fx.call("leaves", global_position, 5)
			_drop_bush()
		S.WAKE:
			_drop_bush()
			global_position = _from
			_spawn_bush(_from)
		S.JUMP:
			_face = 0
			global_position = _from
			_fx.call("leaves", global_position, 14)
	if not is_puppet:
		_send_event()


func _spawn_bush(at: Vector2) -> void:
	var host: Node = get_parent()
	if host == null:
		return
	_bush = AyiBushScript.new()
	_bush.set("eye_scale", SIZE)
	host.add_child(_bush)
	_bush.global_position = at


func _drop_bush() -> void:
	if is_instance_valid(_bush):
		_bush.call("leave")
	_bush = null


func _passive() -> bool:
	if HouseSiege.muted(owner_player, self) or HideBrushScript.is_hidden(owner_player):
		return true
	if owner_player.get("is_dead") == true or owner_player.get("is_downed") == true:
		return true
	if owner_player.has_method("is_safe_zone_frozen") and owner_player.call("is_safe_zone_frozen"):
		return true
	return owner_player.has_method("is_indoors_now") and bool(owner_player.call("is_indoors_now"))


func _refresh_max_health() -> void:
	var hp: float = maxf(1.0, float(owner_player.get("max_health")) if owner_player.get("max_health") != null else 100.0) * PetCatalog.AYI_HP_MULT
	if is_equal_approx(hp, max_health):
		return
	health = health / maxf(1.0, max_health) * hp
	max_health = hp
	_update_bar()


func _track_owner(delta: float) -> void:
	var o: Vector2 = owner_player.global_position
	if _owner_prev != Vector2.INF and delta > 0.0:
		var raw: Vector2 = (o - _owner_prev) / delta
		_owner_vel = _owner_vel.lerp(raw, minf(1.0, delta * 12.0)) if raw.length() < 1500.0 else Vector2.ZERO
	_owner_prev = o
	_still = 0.0 if _owner_vel.length() > OWNER_STILL_SPEED else _still + delta


static func _extra(e: Node) -> float:
	var r: Variant = e.get("_body_radius")
	return maxf(0.0, float(r) - BIG_BODY) if r != null else 0.0


func _foes(center: Vector2, radius: float) -> Array:
	var out: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), center, radius + 60.0):
		if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("take_damage") \
				and center.distance_to((e as Node2D).global_position) <= radius + _extra(e):
			out.append(e)
	return out


func _scan() -> void:
	_target = null
	_foes_near = false
	if _passive() or not is_fighting_state():
		return
	var best_d: float = INF
	for e: Node2D in _foes(owner_player.global_position, SEEK_RADIUS):
		_foes_near = true
		var d: float = global_position.distance_to(e.global_position) - _extra(e)
		if d < best_d:
			best_d = d
			_target = e


func _target_ok() -> bool:
	return _target != null and is_instance_valid(_target) and _target.get("is_dead") != true


func _process_move(delta: float) -> void:
	if global_position.distance_to(owner_player.global_position) > WARP_DISTANCE:
		_warp()
		return
	if not _target_ok():
		_follow(delta)
		return
	var gap: float = global_position.distance_to(_target.global_position) - _extra(_target)
	if _roar_cd <= 0.0 and _tauntable_near() >= ROAR_MIN_FOES:
		_roar_cd = PetCatalog.AYI_ROAR_INTERVAL
		_look(_target.global_position - global_position)
		_start_seq("kukre")
		return
	if gap < ENGAGE_DISTANCE:
		_moving = false
		_look(_target.global_position - global_position)
		if _attack_cd <= 0.0:
			_combo += 1
			_start_seq("ez" if _combo % 3 == 0 else "pence")
		return
	_fast = gap > 55.0
	_walk_to(_target.global_position, RUN_SPEED if _fast else WALK_SPEED, delta)


func _follow(delta: float) -> void:
	var side: float = -1.0 if global_position.x < owner_player.global_position.x else 1.0
	var spot: Vector2 = owner_player.global_position + Vector2(HEEL.x * side, HEEL.y)
	if GameManager.is_position_blocked_by_walls(spot):
		spot = owner_player.global_position
	var d: float = global_position.distance_to(spot)
	var stop: float = 18.0 if not _moving else 4.0
	if d <= stop:
		_moving = false
		_fast = false
		if _still > SIT_AFTER and not _foes_near:
			_enter(S.SIT)
		return
	_fast = d > 34.0 or (_fast and d > 8.0)
	var cap: float = maxf(RUN_SPEED, _owner_vel.length() * 1.25) if _fast else 82.0
	_walk_to(spot, cap, delta)


func _process_rest(delta: float) -> void:
	if health < max_health:
		health = minf(max_health, health + max_health * PetCatalog.AYI_SLEEP_REGEN * delta) if state == S.SLEEP else health
		_update_bar()
	if _foes_near or _still <= 0.0 or global_position.distance_to(owner_player.global_position) > 60.0:
		_up_time = UP_FAST if _foes_near else (UP_SLEEP if state == S.SLEEP else UP_SIT)
		_up_lie = state == S.SLEEP and not _foes_near
		_enter(S.WAKEUP)
		return
	if state == S.SIT and _t > SLEEP_AFTER:
		_face = 3 if global_position.x < owner_player.global_position.x else 2
		_enter(S.SLEEP)


func _process_flee(delta: float) -> void:
	_fast = true
	_walk_to(_hedef, FLEE_SPEED, delta)
	if global_position.distance_to(_hedef) < 4.0 or _t > FLEE_MAX_TIME:
		if global_position.distance_to(_hedef) >= 8.0:
			_drop_bush()
		_enter(S.HIDE)


func _look(v: Vector2) -> void:
	if v.length() < 0.5:
		return
	if absf(v.x) >= absf(v.y) * 0.8:
		_face = 2 if v.x < 0.0 else 3
	else:
		_face = 1 if v.y < 0.0 else 0


func _walk_to(dest: Vector2, spd: float, delta: float) -> void:
	var to: Vector2 = dest - global_position
	if to.length() < 0.5:
		_moving = false
		return
	var dir: Vector2 = _router.direction(global_position, dest, delta)
	var step: Vector2 = dir * minf(spd * delta, to.length())
	var p: Vector2 = global_position
	_moving = true
	if GameManager.is_position_blocked_by_walls(p) or not GameManager.is_position_blocked_by_walls(p + step):
		global_position = p + step
	elif not GameManager.is_position_blocked_by_walls(p + Vector2(step.x, 0.0)):
		global_position.x += step.x
	elif not GameManager.is_position_blocked_by_walls(p + Vector2(0.0, step.y)):
		global_position.y += step.y
	if to.length() > 3.0:
		_look(dir)
	_check_stuck(delta)


func _check_stuck(delta: float) -> void:
	_stuck_sample += delta
	if _stuck_sample < 0.5:
		return
	_stuck_sample = 0.0
	var moved: float = global_position.distance_to(_stuck_ref)
	_stuck_ref = global_position
	_stuck_t = _stuck_t + 0.5 if moved < 10.0 else 0.0
	if _stuck_t >= STUCK_SECONDS and state == S.MOVE:
		_stuck_t = 0.0
		if global_position.distance_to(owner_player.global_position) > 90.0:
			_warp()


func _warp() -> void:
	global_position = _heel_point()
	_stuck_ref = global_position
	_stuck_t = 0.0
	_moving = false


func _heel_point() -> Vector2:
	return _open_spot(owner_player.global_position, HEEL)


static func _open_spot(center: Vector2, off: Vector2) -> Vector2:
	for s: float in [-1.0, 1.0]:
		var p: Vector2 = center + Vector2(off.x * s, off.y)
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return center


func _start_seq(seq: String) -> void:
	var total: float = 0.0
	for f: Array in SEQ[seq]:
		total += float(f[1])
	_seq_speed = 1.0
	if seq != "kukre":
		var gap: float = maxf(MIN_ATTACK_INTERVAL, ATTACK_INTERVAL / _owner_attack_speed())
		_attack_cd = gap
		_seq_speed = maxf(1.0, total / gap)
	_enter(S.ATK, seq)


func _advance_seq(delta: float) -> void:
	var frames: Array = SEQ[_seq]
	_seq_t += delta * _seq_speed
	while state == S.ATK:
		var f: Array = frames[_seq_i]
		if f.size() > 2 and not _seq_fired:
			_seq_fired = true
			_seq_hit_fx()
			if not is_puppet:
				_seq_hit()
		if _seq_t < float(f[1]):
			return
		_seq_t -= float(f[1])
		if _seq_i + 1 >= frames.size():
			_seq_t = 0.0
			if not is_puppet:
				_enter(S.MOVE)
			return
		_seq_i += 1
		_seq_fired = false


func _seq_hit_fx() -> void:
	var fw: Vector2 = FORWARD[_face]
	match _seq:
		"pence":
			var claw := _one_shot(ClawFrames, StringName("v%d" % (_combo % 2)), CLAW_SCALE)
			claw.position = Vector2(fw.x * 17.0, fw.y * 13.0 - 12.0)
			claw.flip_h = _face == 2
		"ez":
			_fx.call("puff", global_position + Vector2(fw.x * 12.0, fw.y * 5.0), 12, 20.0)
		"kukre":
			var ring := _one_shot(RingFrames, &"play", PetCatalog.AYI_ROAR_RADIUS / 60.0)
			move_child(ring, 0)


func _one_shot(frames: SpriteFrames, clip: StringName, s: float) -> AnimatedSprite2D:
	var a := AnimatedSprite2D.new()
	a.sprite_frames = frames
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a.scale = Vector2.ONE * s
	add_child(a)
	a.animation_finished.connect(a.queue_free)
	a.animation_looped.connect(a.queue_free)
	a.play(clip)
	return a


func _seq_hit() -> void:
	match _seq:
		"pence":
			var fw: Vector2 = FORWARD[_face]
			var found: Array = []
			for e: Node2D in _foes(global_position, CLAW_REACH):
				var to: Vector2 = e.global_position - global_position
				if to.dot(fw) >= -4.0:
					found.append([to.length(), e])
			found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			for i in range(mini(found.size(), PetCatalog.AYI_CLAW_TARGETS)):
				_strike(found[i][1], PetCatalog.AYI_CLAW_RATIO)
		"ez":
			for e: Node2D in _foes(global_position, SLAM_RADIUS):
				if e.has_method("apply_knockback_distance") and e.get("is_boss") != true:
					var away: Vector2 = e.global_position - global_position
					e.apply_knockback_distance(away.normalized() if away.length() > 0.1 else Vector2.DOWN, SLAM_KNOCKBACK)
				_strike(e, PetCatalog.AYI_SLAM_RATIO)
		"kukre":
			var n: int = 0
			for e: Node2D in _foes(global_position, PetCatalog.AYI_ROAR_RADIUS):
				if _taunt(e, PetCatalog.AYI_TAUNT_TIME):
					n += 1
			if n > 0:
				BalanceLogScript.on_util(SRC, "taunt", float(n))


func _strike(e: Node2D, ratio: float) -> void:
	var crit: bool = randf() < _crit_chance()
	BalanceLogScript.tag(&"s:evcil_ayi")
	e.take_damage(_attack_power() * ratio * (_crit_mult() if crit else 1.0), crit)
	if is_instance_valid(e):
		_taunt(e, HIT_TAUNT)


static func can_pull(e: Node, bear: Node) -> bool:
	if not is_instance_valid(e) or e.get("is_dead") == true or e.get("is_boss") == true or not e.has_method("apply_taunt"):
		return false
	var cur: Variant = e.get("_taunt_target")
	if not is_instance_valid(cur) or cur == bear or float(e.get("_taunt_timer")) <= 0.0:
		return true
	return not ((cur as Node).is_in_group("player") or (cur as Node).is_in_group("remote_players"))


func _taunt(e: Node2D, time: float) -> bool:
	if taunt_closed or not can_pull(e, self):
		return false
	e.apply_taunt(time, self)
	return true


func _tauntable_near() -> int:
	var n: int = 0
	for e: Node2D in _foes(global_position, PetCatalog.AYI_ROAR_RADIUS):
		if e.get("is_boss") != true:
			n += 1
	return n


func _attack_power() -> float:
	return maxf(1.0, float(owner_player.get("damage_bonus")) if owner_player.get("damage_bonus") != null else 1.0)


func _owner_attack_speed() -> float:
	if owner_player.has_method("get_attack_speed_bonus_percent"):
		return maxf(0.1, 1.0 + float(owner_player.call("get_attack_speed_bonus_percent")) / 100.0)
	return 1.0


func _owner_const(n: String, fallback: float) -> float:
	var sc: Script = owner_player.get_script()
	return float(sc.get_script_constant_map().get(n, fallback)) if sc != null else fallback


func _crit_chance() -> float:
	if owner_player.get("crit_chance_bonus") == null:
		return 0.0
	return clampf(_owner_const("ABILITY_BASE_CRIT_CHANCE", 0.05) + float(owner_player.get("crit_chance_bonus")), 0.0, 1.0)


func _crit_mult() -> float:
	if owner_player.get("crit_damage_bonus") == null:
		return 1.5
	return _owner_const("ABILITY_BASE_CRIT_DAMAGE", 1.5) + float(owner_player.get("crit_damage_bonus"))


func _process_contact(delta: float) -> void:
	_contact_t -= delta
	if _contact_t > 0.0 or _passive():
		return
	_contact_t = CONTACT_TICK
	var total: float = 0.0
	for e: Node2D in _foes(global_position, CONTACT_RANGE):
		if e.get("is_frozen") == true or e.get("is_feared") == true or e.get("contact_damage") == null:
			continue
		total += float(e.get("contact_damage")) * Enemy.damage_mult_of(e) * CONTACT_TICK
	take_damage(total)


func take_damage(amount: float, _source: Node2D = null) -> void:
	if is_puppet or amount <= 0.0 or not is_fighting_state():
		return
	var loss: float = minf(amount * (1.0 - PetCatalog.AYI_ARMOR), _loss_budget)
	if loss <= 0.0:
		return
	_loss_budget -= loss
	health -= loss
	BalanceLogScript.on_prevented(SRC, loss)
	_hurt_flash()
	_update_bar()
	if health <= max_health * PetCatalog.AYI_FEAR_HP:
		_scare()


func _hurt_flash() -> void:
	if _flash_gap <= 0.0:
		_flash_gap = FLASH_GAP
		_flash = FLASH_TIME


func _scare() -> void:
	_hedef = _pick_hide_spot()
	BalanceLogScript.on_util(SRC, "hide")
	_enter(S.PANIC)


func _pick_hide_spot() -> Vector2:
	var brush: Vector2 = _nearest_brush()
	if brush != Vector2.INF:
		return brush
	var away: Vector2 = Vector2.ZERO
	for e: Node2D in _foes(global_position, SEEK_RADIUS):
		var d: Vector2 = global_position - e.global_position
		away += d / maxf(1.0, d.length_squared())
	var base: float = away.angle() if away.length() > 0.0001 else randf() * TAU
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		for far: float in [1.0, 0.6]:
			var p: Vector2 = global_position + Vector2.from_angle(base + turn) * FLEE_DISTANCE * far
			if not GameManager.is_position_blocked_by_walls(p) and not GameManager.is_position_blocked_by_walls(global_position.lerp(p, 0.5)):
				return p
	return global_position


func _nearest_brush() -> Vector2:
	var l: TileMapLayer = HideBrushScript.layer(get_tree())
	if l == null or l.tile_set == null:
		return Vector2.INF
	var c: Vector2i = l.local_to_map(l.to_local(global_position))
	var r: int = int(ceil(BRUSH_SEARCH / maxf(1.0, float(l.tile_set.tile_size.x) * absf(l.global_scale.x))))
	var best: Vector2 = Vector2.INF
	var best_d: float = BRUSH_SEARCH
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			if l.get_cell_source_id(Vector2i(x, y)) == -1:
				continue
			var p: Vector2 = l.to_global(l.map_to_local(Vector2i(x, y)))
			var d: float = global_position.distance_to(p)
			if d < best_d and not GameManager.is_position_blocked_by_walls(p):
				best_d = d
				best = p
	return best


func _update_bar() -> void:
	if _bar != null:
		_bar.call("set_health", maxf(0.0, health), max_health)


func _clip() -> Array:
	var d: String = DIRS[_face]
	match state:
		S.ATK:
			return [SEQ[_seq][_seq_i][0] + "_" + d, 0]
		S.PANIC:
			return ["korku_otur", int(_t * 22.0) % 2]
		S.FLEE:
			return ["korku_" + d, int(_t * 14.0) % 4]
		S.HIDE:
			return ["korku_otur", 0]
		S.SIT:
			return ["otur", 1 if _t > 1.6 and int(_t * 1.5) % 2 == 1 else 0]
		S.SLEEP:
			return ["uyku_" + ("right" if _face == 3 else "left"), int(_t / 0.8) % 2]
		S.WAKEUP:
			if _up_lie and _t < 0.22:
				return ["uyku_" + ("right" if _face == 3 else "left"), 0]
			return ["otur", 0] if _t < _up_time - 0.12 else ["hazir_" + d, 0]
		S.JUMP:
			return ["run_down", 2 if _t < 0.25 else 3]
	if _moving:
		return [("run_" if _fast else "walk_") + d, int(_walk_t * (11.0 if _fast else 8.0)) % 4]
	return ["walk_" + d, 0]


func _update_visual() -> void:
	var shown: bool = state != S.GONE and state != S.WAKE
	_sprite.visible = shown
	_shadow.visible = shown and state != S.HIDE
	_bar.visible = (state in [S.MOVE, S.ATK, S.PANIC]) and health < max_health - 0.5
	if not shown:
		return
	var c: Array = _clip()
	var clip := StringName(str(c[0]))
	if _sprite.animation != clip:
		_sprite.animation = clip
	if _sprite.frame != int(c[1]):
		_sprite.frame = int(c[1])
	var off := Vector2.ZERO
	if (state == S.ATK and _seq == "kukre" and _seq_i == 1) or (state == S.WAKEUP and _up_lie and _t > 0.3 and _t < 0.55):
		off.x = 0.5 if int(_t * 30.0) % 2 == 1 else -0.5
	if state == S.JUMP:
		var u: float = clampf(_t / JUMP_TIME, 0.0, 1.0)
		off.y = -JUMP_HEIGHT * 4.0 * u * (1.0 - u)
	_sprite.position = off
	_sprite.modulate = HURT_TINT if _flash > 0.0 else Color.WHITE


func _net_tick(delta: float) -> void:
	if not NetworkManager.net_active(self):
		return
	_net_idle += delta
	if _net_idle >= NET_HEARTBEAT:
		_send_event()
	if not is_fighting_state() and state != S.FLEE:
		return
	_net_t -= delta
	if _net_t > 0.0:
		return
	_net_t = NET_INTERVAL
	NetworkManager.broadcast_ayi_pos.rpc(multiplayer.get_unique_id(), global_position, _net_code(), health / max_health)


func _net_code() -> int:
	return _face + (4 if _moving else 0) + (8 if _fast else 0)


func _send_event() -> void:
	_net_idle = 0.0
	if is_puppet or not NetworkManager.net_active(self):
		return
	var param: float = _seq_speed if state == S.ATK else (_up_time if state == S.WAKEUP else 0.0)
	NetworkManager.broadcast_ayi.rpc(multiplayer.get_unique_id(), state, global_position, _net_code(), health / max_health,
			_hedef, _from, maxi(0, SEQ_NAMES.find(_seq)) + _combo % 2 * 4 + (8 if _up_lie else 0), param, _t)


func apply_remote_event(s: int, pos: Vector2, code: int, hp: float, hedef: Vector2, from: Vector2, extra: int, param: float, t: float) -> void:
	if s < 0 or s > S.JUMP or not pos.is_finite() or not hedef.is_finite() or not from.is_finite():
		return
	_set_remote_hp(hp)
	_hedef = hedef
	_from = from
	if s == state and t > 0.05:
		apply_remote_pos(pos, code, hp)
		return
	_net_pos = pos
	if global_position.distance_to(pos) > NET_SNAP_DISTANCE:
		global_position = pos
	_combo = extra >> 2 & 1
	_up_lie = extra & 8 != 0
	_seq_speed = clampf(param, 1.0, 4.0)
	_up_time = clampf(param, 0.0, 2.0)
	_face = code & 3
	_enter(s, SEQ_NAMES[mini(extra & 3, 2)])
	_moving = code & 4 != 0
	_fast = code & 8 != 0
	_t = clampf(t, 0.0, 60.0)


func apply_remote_pos(pos: Vector2, code: int, hp: float) -> void:
	if not pos.is_finite():
		return
	_net_pos = pos
	_face = code & 3
	_moving = code & 4 != 0
	_fast = code & 8 != 0
	_set_remote_hp(hp)


func _set_remote_hp(ratio: float) -> void:
	var hp: float = clampf(ratio, 0.0, 1.0) * max_health
	if hp < health - 0.05 and is_fighting_state():
		_hurt_flash()
	health = hp
	_update_bar()
