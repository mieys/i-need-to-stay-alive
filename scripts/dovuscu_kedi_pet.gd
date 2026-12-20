extends Node2D


const HideBrushScript := preload("res://scripts/hide_brush.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const PetRouterScript := preload("res://scripts/pet_router.gd")
const GroundShadowScript := preload("res://scripts/ground_shadow.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageStatsScript := preload("res://scripts/damage_stats.gd")
const SparkScene := preload("res://scenes/fx_hit_mini_spark.tscn")

enum S { FOLLOW, FLY, STRIKE, REC }

const SRC := &"s:evcil_dovuscu"
const SLOTS := {"skill": "q", "skill2": "e", "skill3": "r", "skill4": "f"}
const SIZE := 0.62
const CELL := 50.0
const FOOT := Vector2(23.0, 40.0)
const REACH := 13.5
const BIG_BODY := 12.0
const DASH_SPEED := 250.0
const POUNCE_RANGE := 220.0
const CHAIN_RANGE := 48.0
const FOCUS_LEASH := 190.0
const STEP_GAP := 8.0
const HEEL_BEHIND := 10.0
const HEEL_SIDE := 14.0
const SIDE_SWITCH := 6.0
const OWNER_MOVING := 25.0
const HEADING_SMOOTH := 5.0
const FOLLOW_START := 14.0
const FOLLOW_STOP := 3.0
const FOLLOW_GAIN := 5.0
const FOLLOW_MAX := 230.0
const FOLLOW_ACCEL := 620.0
const WALK_REF_SPEED := 90.0
const WARP_DISTANCE := 480.0
const THINK := 0.15
const REC_TIME := 0.05
const QUEUE_MAX := 2
const ARM_TIME := 8.0
const ALIGN_Y := 12.0
const BACK_REACH := 10.0
const FIST_X := 8.5
const PUSH := 6.0
const PUSH_MAX := 15.0
const BIG_MULT := 2.0
const BIG_SPARK_SCALE := 1.5
const MAX_ANIM_SPEED := 1.8
const GHOST_GAP := 0.03
const GHOST_LIFE := 0.14
const GHOST_ALPHA := 0.28
const NET_INTERVAL := 0.1
const NET_FOLLOW_RATE := 14.0
const NET_SNAP_DISTANCE := 220.0
const RANDOM_MOVES := ["jab", "jab2", "low", "side", "flurry", "jab", "low"]
const MOVE_NAMES := ["jab", "jab2", "low", "side", "flurry", "spin", "tail", "combo"]
const SFX_MAX_DISTANCE := 1100.0
const SFX_PITCH_JITTER := 0.06
const SOUNDS := {
	"yumruk_1": [preload("res://assets/audio/pets/dovuscu/kedi_yumruk_1.wav"), -5.0, 1.08],
	"yumruk_2": [preload("res://assets/audio/pets/dovuscu/kedi_yumruk_2.wav"), -4.0, 1.04],
	"seri": [preload("res://assets/audio/pets/dovuscu/kedi_seri.wav"), -6.0, 1.05],
	"alt_tekme": [preload("res://assets/audio/pets/dovuscu/kedi_alt_tekme.wav"), -3.0, 1.0],
	"yan_tekme": [preload("res://assets/audio/pets/dovuscu/kedi_yan_tekme.wav"), -2.0, 1.0],
	"donus_tekme": [preload("res://assets/audio/pets/dovuscu/kedi_donus_tekme.wav"), -3.0, 1.02],
	"kuyruk": [preload("res://assets/audio/pets/dovuscu/kedi_kuyruk.wav"), -3.0, 1.0],
	"ucan_tekme": [preload("res://assets/audio/pets/dovuscu/kedi_ucan_tekme.wav"), 1.0, 1.0],
	"bitirici": [preload("res://assets/audio/pets/dovuscu/kedi_bitirici.wav"), 3.0, 0.95],
}
const MOVE_SOUNDS := {"jab": "yumruk_1", "jab2": "yumruk_2", "low": "alt_tekme", "side": "yan_tekme", "flurry": "seri",
		"spin": "donus_tekme", "tail": "kuyruk"}
const COMBO_SOUNDS := {36: "yumruk_1", 38: "yumruk_2", 41: "yan_tekme", 44: "bitirici"}
const IDLE_CELLS := [0, 20, 0, 21]
const WALK_CELLS := [0, 3, 4, 3]
const MOVES := {
	"jab": {"fr": [[16, 45], [17, 35], [18, 70, 1.0], [19, 45], [16, 35]], "hy": 13.0},
	"jab2": {"fr": [[16, 35], [38, 70, 1.0], [39, 45], [16, 35]], "hy": 15.0},
	"low": {"fr": [[5, 35], [7, 35], [8, 70, 1.1], [9, 45], [7, 35]], "hy": 6.0},
	"side": {"fr": [[40, 35], [43, 45], [44, 75, 1.2], [43, 35], [40, 35]], "hy": 10.0},
	"flurry": {"fr": [[10, 35], [11, 40, 0.4], [12, 35], [11, 40, 0.4], [13, 40, 0.4], [14, 35], [15, 40, 0.4], [14, 35]], "hy": 13.0},
	"spin": {"fr": [[5, 35], [22, 35], [23, 35], [50, 60, 0.8, 2], [51, 55], [50, 60, 0.8, 2], [51, 55], [23, 35]], "hy": 11.0},
	"tail": {"fr": [[22, 35], [52, 35], [53, 75, 1.1, 1], [54, 55], [52, 35]], "hy": 5.0},
	"combo": {"fr": [[44, 90], [43, 40], [36, 55, 1.0], [37, 40], [38, 55, 1.0], [39, 40], [40, 35], [41, 55, 1.2], [42, 40], [40, 35],
			[43, 45], [44, 100, 3.0], [43, 45], [40, 70]], "hy": 12.0},
}

var owner_player: Node2D = null
var is_puppet: bool = false
var state: int = S.FOLLOW
var pounces: int = 0
var chains: int = 0

var _t: float = 0.0
var _face: float = 1.0
var _side: float = 1.0
var _target: Node2D = null
var _last: Node2D = null
var _pk: bool = false
var _chain: bool = false
var _resume: int = -1
var _queue: Array = []
var _armed: Dictionary = {}
var _mv: String = "jab"
var _mi: int = 0
var _mt: float = 0.0
var _fired: int = -1
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _dur: float = 0.2
var _ft: float = 0.0
var _hop: float = 0.0
var _z: float = 0.0
var _cell: int = 0
var _speed: float = 1.0
var _think: float = 0.3
var _moving: bool = false
var _following: bool = false
var _vel: Vector2 = Vector2.ZERO
var _heading: Vector2 = Vector2.RIGHT
var _heel_side: float = 1.0
var _walk_t: float = 0.0
var _ghost_t: float = 0.0
var _router = PetRouterScript.new()
var _sprite: AnimatedSprite2D = null
var _shadow: Node2D = null
var _net_t: float = 0.0
var _net_pos: Vector2 = Vector2.INF
var _net_sent: Vector2 = Vector2.INF


func setup(body: Node2D, puppet: bool) -> void:
	owner_player = body
	is_puppet = puppet
	name = "DovuscuKedi" if not puppet else "DovuscuKedi_%d" % int(body.get("peer_id"))
	body.tree_exiting.connect(_on_owner_gone)
	_shadow = GroundShadowScript.new()
	_shadow.name = "Shadow"
	add_child(_shadow)
	_shadow.set_process(false)
	_shadow.set("radius", Vector2(6.0, 2.0))
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "AnimatedSprite2D"
	_sprite.sprite_frames = PetCatalog.frames("dovuscu")
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	_sprite.scale = Vector2.ONE * SIZE
	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(&"kare"):
		_sprite.animation = &"kare"
	add_child(_sprite)
	set_meta("_foot_visual", self)
	set_meta("_foot_local", 0.0)
	set_meta("_depth_extent", Vector2(9.0, 19.0))
	global_position = _heel_spot()
	_net_pos = global_position
	_update_visual()


func _on_owner_gone() -> void:
	if is_inside_tree():
		queue_free()


func is_pouncing() -> bool:
	return _pk and (state == S.FLY or (state == S.STRIKE and _mv == "combo"))


func current_cell() -> int:
	return _cell


func facing() -> float:
	return _face


func target() -> Node2D:
	return _target if _valid(_target) else null


func arm(slot: String) -> void:
	_armed[slot] = Time.get_ticks_msec() + int(ARM_TIME * 1000.0)


func is_armed(slot: String) -> bool:
	return _armed.has(slot) and Time.get_ticks_msec() <= int(_armed[slot])


func on_skill_source(e: Node2D, src: String) -> bool:
	var slot: String = DamageStatsScript.slot_of(src)
	if not (slot in SLOTS.values()):
		return false
	return on_skill_hit(e, slot)


func on_skill_hit(e: Node2D, slot: String) -> bool:
	if is_puppet or not _armed.has(slot):
		return false
	var until: int = int(_armed[slot])
	_armed.erase(slot)
	if Time.get_ticks_msec() > until or not _valid(e) or _passive():
		return false
	if global_position.distance_to(e.global_position) > POUNCE_RANGE:
		return false
	if is_pouncing():
		if _queue.size() < QUEUE_MAX:
			_queue.append(e)
			return true
		return false
	return _start_fly(e, true, -1)


func _process(delta: float) -> void:
	if not is_instance_valid(owner_player):
		return
	delta = minf(delta, 0.1)
	_t += delta
	if is_puppet:
		_process_puppet(delta)
	else:
		_process_owner(delta)
	_update_visual()


func _process_owner(delta: float) -> void:
	match state:
		S.FOLLOW:
			_process_follow(delta)
		S.FLY:
			_process_fly(delta)
		S.STRIKE:
			_process_strike(delta)
		S.REC:
			if _t >= REC_TIME:
				_pk = false
				_next_target()
	_net_tick(delta)


func _process_puppet(delta: float) -> void:
	match state:
		S.FOLLOW:
			_puppet_follow(delta)
			_follow_cell()
		S.FLY:
			_process_fly(delta)
		S.STRIKE:
			if _net_pos.is_finite():
				global_position = global_position.lerp(_net_pos, minf(1.0, delta * NET_FOLLOW_RATE))
			_process_strike(delta)


func _puppet_follow(delta: float) -> void:
	if not _net_pos.is_finite():
		return
	var before: Vector2 = global_position
	if before.distance_to(_net_pos) > NET_SNAP_DISTANCE:
		global_position = _net_pos
		return
	global_position = before.lerp(_net_pos, minf(1.0, delta * NET_FOLLOW_RATE))
	var spd: float = before.distance_to(global_position) / maxf(delta, 0.001)
	_moving = spd > 12.0
	if _moving:
		_walk_t += delta * clampf(spd / WALK_REF_SPEED, 0.5, 2.0)


func _passive() -> bool:
	if HouseSiege.muted(owner_player, self) or HideBrushScript.is_hidden(owner_player):
		return true
	if owner_player.get("is_dead") == true or owner_player.get("is_downed") == true:
		return true
	if owner_player.has_method("is_safe_zone_frozen") and owner_player.call("is_safe_zone_frozen"):
		return true
	return owner_player.has_method("is_indoors_now") and bool(owner_player.call("is_indoors_now"))


static func _valid(e: Variant) -> bool:
	if e == null or not is_instance_valid(e):
		return false
	var n: Node2D = e as Node2D
	return n != null and n.get("is_dead") != true and n.get("is_ability_invisible") != true and n.get("is_retreating") != true \
			and n.has_method("take_damage") and n.is_inside_tree()


static func _extra(e: Node) -> float:
	var r: Variant = e.get("_body_radius")
	return maxf(0.0, float(r) - BIG_BODY) if r != null else 0.0


static func slot_of(e: Node2D, side: float) -> Vector2:
	return e.global_position + Vector2(side * (REACH + _extra(e)), 0.5)


static func bezier(from: Vector2, to: Vector2, side: float, u: float) -> Vector2:
	var k: float = minf(34.0, absf(to.x - from.x) + absf(to.y - from.y) * 0.8)
	var c := Vector2(to.x + side * k, to.y)
	var v: float = 1.0 - u
	return from * (v * v) + c * (2.0 * v * u) + to * (u * u)


static func hop_height(dist: float, big: bool) -> float:
	if big:
		return clampf(10.0 + dist * 0.12, 12.0, 26.0)
	return 0.0 if dist < 22.0 else clampf(4.0 + dist * 0.06, 5.0, 11.0)


static func fly_time(dist: float, big: bool) -> float:
	if big:
		return clampf(0.2 + dist / 600.0, 0.24, 0.42)
	return 0.08 + dist / DASH_SPEED if dist < 22.0 else clampf(0.12 + dist / 520.0, 0.14, 0.32)


static func sound_key(move: String, i: int) -> String:
	if move == "combo":
		return str(COMBO_SOUNDS.get(int(MOVES[move]["fr"][i][0]), ""))
	return str(MOVE_SOUNDS.get(move, ""))


static func move_total_ratio(move: String) -> float:
	var total: float = 0.0
	for f: Array in MOVES[move]["fr"]:
		if f.size() > 2:
			total += float(f[2])
	return total


func _foes(center: Vector2, radius: float) -> Array:
	var out: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), center, radius + 60.0):
		if _valid(e) and center.distance_to((e as Node2D).global_position) <= radius + _extra(e):
			out.append(e)
	return out


func _blocked(p: Vector2) -> bool:
	return GameManager.is_position_blocked_by_walls(p)


func _pick_side(e: Node2D) -> float:
	var s: float = signf(global_position.x - e.global_position.x)
	if s == 0.0:
		s = -1.0 if randf() < 0.5 else 1.0
	if not _blocked(slot_of(e, s)):
		return s
	if not _blocked(slot_of(e, -s)):
		return -s
	return 0.0


func _next_target() -> void:
	while not _queue.is_empty():
		var q: Variant = _queue.pop_front()
		if _valid(q) and _start_fly(q, true, -1):
			return
	if _passive():
		_enter_follow()
		return
	if _keeps_focus(_last) and _engage(_last):
		return
	var me: Vector2 = global_position
	var list: Array = _foes(owner_player.global_position, PetCatalog.DOVUSCU_LEASH)
	list.sort_custom(func(a: Node2D, b: Node2D) -> bool: return me.distance_squared_to(a.global_position) < me.distance_squared_to(b.global_position))
	for e: Node2D in list:
		if _engage(e):
			return
	_enter_follow()


func focus() -> Node2D:
	return _last if _valid(_last) else null


func _keeps_focus(e: Variant) -> bool:
	return _valid(e) and owner_player.global_position.distance_to((e as Node2D).global_position) <= FOCUS_LEASH + _extra(e)


func _engage(e: Node2D) -> bool:
	if state == S.REC and e == _target and _valid(e):
		var s: Vector2 = slot_of(e, _side)
		if global_position.distance_to(s) <= STEP_GAP and not _blocked(s):
			_continue_on(e, s)
			return true
	return _start_fly(e, false, -1)


func _continue_on(e: Node2D, s: Vector2) -> void:
	_pk = false
	_chain = false
	_resume = -1
	_face = -_side
	_to = s
	_speed = _anim_speed()
	_start_move(_choose_move(e, s, _side), 0)
	_send_event()


func _choose_move(e: Node2D, at: Vector2, side: float) -> String:
	for o: Node2D in _foes(at, REACH + BACK_REACH):
		if o == e:
			continue
		var dx: float = o.global_position.x - at.x
		if signf(dx) == side and absf(o.global_position.y - at.y) < BACK_REACH and randf() < 0.4:
			return "spin" if randf() < 0.6 else "tail"
	return RANDOM_MOVES[randi() % RANDOM_MOVES.size()]


func _start_fly(e: Node2D, pounce: bool, resume: int) -> bool:
	if not _valid(e):
		return false
	var side: float = _pick_side(e)
	if side == 0.0:
		return false
	var slot: Vector2 = slot_of(e, side)
	_target = e
	_last = e
	_side = side
	_face = -side
	_pk = pounce
	_chain = resume >= 0
	_resume = resume
	_from = global_position
	_to = slot
	var big: bool = pounce and not _chain
	var dist: float = _from.distance_to(slot)
	_dur = fly_time(dist, big)
	_hop = hop_height(dist, big)
	_ft = 0.0
	_ghost_t = 0.0
	_speed = _anim_speed()
	_mv = "combo" if pounce else _choose_move(e, slot, side)
	if big:
		pounces += 1
		BalanceLogScript.on_util(String(SRC), "pounce", 1.0)
	elif _chain:
		chains += 1
	state = S.FLY
	_t = 0.0
	_moving = false
	_send_event()
	return true


func _enter_follow() -> void:
	_pk = false
	_chain = false
	_target = null
	_z = 0.0
	if state == S.FOLLOW:
		return
	state = S.FOLLOW
	_t = 0.0
	_vel = Vector2.ZERO
	_following = false
	_send_event()


func _owner_velocity() -> Vector2:
	var v: Variant = owner_player.get("velocity")
	return v if v is Vector2 else Vector2.ZERO


func _process_follow(delta: float) -> void:
	var o: Vector2 = owner_player.global_position
	if global_position.distance_to(o) > WARP_DISTANCE:
		_warp()
	var ov: Vector2 = _owner_velocity()
	if ov.length() > OWNER_MOVING:
		_heading = _heading.lerp(ov.normalized(), minf(1.0, delta * HEADING_SMOOTH))
		_heading = _heading.normalized() if _heading.length() > 0.05 else ov.normalized()
	var lat: float = (global_position - o).dot(_heading.orthogonal())
	if absf(lat) > SIDE_SWITCH:
		_heel_side = signf(lat)
	var spot: Vector2 = _heel_spot()
	var d: float = global_position.distance_to(spot)
	if not _following and d > FOLLOW_START:
		_following = true
	elif _following and d <= FOLLOW_STOP + 1.0 and _vel.length() < 20.0:
		_following = false
	var want := Vector2.ZERO
	if _following:
		var cap: float = maxf(FOLLOW_MAX, ov.length() * 1.3)
		want = _router.direction(global_position, spot, delta) * minf(maxf(0.0, d - FOLLOW_STOP) * FOLLOW_GAIN, cap)
	_vel = _vel.move_toward(want, FOLLOW_ACCEL * delta)
	_glide(_vel * delta)
	var spd: float = _vel.length()
	_moving = spd > 12.0
	if _moving:
		_walk_t += delta * clampf(spd / WALK_REF_SPEED, 0.5, 2.0)
		if absf(_vel.x) > 8.0:
			_face = signf(_vel.x)
	elif absf(o.x - global_position.x) > 6.0:
		_face = signf(o.x - global_position.x)
	_follow_cell()
	_think -= delta
	if _think <= 0.0:
		_think = THINK
		if not _queue.is_empty() or not _passive():
			_next_target()


func _follow_cell() -> void:
	if _moving:
		_cell = WALK_CELLS[int(_walk_t * 12.0) % WALK_CELLS.size()]
	else:
		_cell = IDLE_CELLS[int(_t * 7.0) % IDLE_CELLS.size()]


func _glide(step: Vector2) -> void:
	var p: Vector2 = global_position
	if _blocked(p) or not _blocked(p + step):
		global_position = p + step
	elif not _blocked(p + Vector2(step.x, 0.0)):
		global_position.x += step.x
		_vel.y = 0.0
	elif not _blocked(p + Vector2(0.0, step.y)):
		global_position.y += step.y
		_vel.x = 0.0
	else:
		_vel = Vector2.ZERO


func _warp() -> void:
	global_position = _heel_spot()
	_vel = Vector2.ZERO
	_following = false
	_moving = false


func _heel_spot() -> Vector2:
	var o: Vector2 = owner_player.global_position
	var lat: Vector2 = _heading.orthogonal() * HEEL_SIDE
	for s: float in [_heel_side, -_heel_side]:
		var p: Vector2 = o - _heading * HEEL_BEHIND + lat * s
		if not _blocked(p):
			return p
	return o


func _process_fly(delta: float) -> void:
	_ft += delta
	if not is_puppet:
		if _valid(_target):
			_to = slot_of(_target, _side)
		elif not _pk:
			_next_target()
			return
	var u: float = clampf(_ft / maxf(0.01, _dur), 0.0, 1.0)
	global_position = bezier(_from, _to, _side, u)
	_z = _hop * 4.0 * u * (1.0 - u)
	var big: bool = _pk and not _chain
	if big:
		_cell = 7 if u < 0.12 else (44 if u > 0.62 else (29 if int(_t * 16.0) % 2 == 0 else 30))
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = GHOST_GAP
			_spawn_ghost()
	elif _hop > 0.0:
		_cell = 7 if u < 0.15 else (29 if int(_t * 16.0) % 2 == 0 else 30)
	else:
		_cell = WALK_CELLS[int(_t * 20.0) % WALK_CELLS.size()]
	if u >= 1.0:
		_z = 0.0
		_arrive()


func _arrive() -> void:
	if not is_puppet and not _valid(_target):
		_pk = false
		_next_target()
		return
	_net_pos = global_position
	if _pk and not _chain:
		_spark(global_position + Vector2(_face * FIST_X, -10.0), true)
		_play_hit("ucan_tekme")
		if not is_puppet:
			_strike(_target, PetCatalog.DOVUSCU_HIT_RATIO * BIG_MULT, PUSH_MAX)
	_start_move(_mv, maxi(0, _resume))


func _start_move(move: String, mi: int) -> void:
	state = S.STRIKE
	_t = 0.0
	_mv = move
	_mi = clampi(mi, 0, MOVES[move]["fr"].size() - 1)
	_mt = 0.0
	_fired = _mi - 1


func _process_strike(delta: float) -> void:
	var fr: Array = MOVES[_mv]["fr"]
	if not is_puppet:
		if _valid(_target):
			var s: Vector2 = slot_of(_target, _side)
			var np: Vector2 = global_position.lerp(s, 1.0 - pow(0.0001, delta))
			if not _blocked(np):
				global_position = np
		else:
			if _mv == "combo" and _mi < fr.size() - 3:
				var n: Node2D = _nearest(CHAIN_RANGE)
				if n != null and _start_fly(n, true, _mi + 1):
					return
			_end_strike()
			return
	_mt += delta * 1000.0 * _speed
	_fire(_mi)
	while _mi < fr.size() and _mt >= float(fr[_mi][1]):
		_mt -= float(fr[_mi][1])
		_mi += 1
		if _mi < fr.size():
			_fire(_mi)
	_cell = int(fr[mini(_mi, fr.size() - 1)][0])
	if _mi >= fr.size():
		if is_puppet:
			_mi = fr.size() - 1
		else:
			_end_strike()


func _end_strike() -> void:
	state = S.REC
	_t = 0.0


func _nearest(r: float) -> Node2D:
	var best: Node2D = null
	var bd: float = r
	for e: Node2D in _foes(global_position, r):
		var d: float = global_position.distance_to(e.global_position)
		if d < bd:
			bd = d
			best = e
	return best


func _fire(i: int) -> void:
	if i <= _fired:
		return
	_fired = i
	var m: Dictionary = MOVES[_mv]
	var f: Array = m["fr"][i]
	if f.size() < 3:
		return
	var mult: float = float(f[2])
	var mode: int = int(f[3]) if f.size() > 3 else 0
	var hy: float = float(m["hy"])
	var big: bool = mult >= BIG_MULT
	if mode != 1:
		_spark(global_position + Vector2(_face * FIST_X, -hy), big)
	if mode >= 1:
		_spark(global_position + Vector2(-_face * FIST_X, -hy), false)
	_play_hit(sound_key(_mv, i))
	if is_puppet:
		return
	var ratio: float = PetCatalog.DOVUSCU_HIT_RATIO * mult
	var push: float = minf(PUSH * mult, PUSH_MAX)
	if mode != 1 and _valid(_target) and absf(_target.global_position.y - global_position.y) < ALIGN_Y:
		_strike(_target, ratio, push)
	if mode >= 1:
		for e: Node2D in _foes(global_position, REACH + BACK_REACH):
			if e == _target:
				continue
			var dx: float = e.global_position.x - global_position.x
			if signf(dx) == -_face and absf(e.global_position.y - global_position.y) < BACK_REACH:
				_strike(e, ratio, push)


func _strike(e: Node2D, ratio: float, push: float) -> void:
	if not _valid(e):
		return
	var dmg: float = _attack_power() * ratio
	var crit: bool = false
	if owner_player.has_method("_roll_ability_crit") and owner_player.has_method("_apply_ability_crit"):
		crit = bool(owner_player.call("_roll_ability_crit"))
		dmg = float(owner_player.call("_apply_ability_crit", dmg, crit))
	var dir := Vector2(signf(e.global_position.x - global_position.x), 0.0)
	BalanceLogScript.tag(SRC)
	e.take_damage(dmg, crit)
	if push > 0.0 and _valid(e) and e.get("is_boss") != true and e.has_method("apply_skill_push"):
		e.apply_skill_push(dir if dir.x != 0.0 else Vector2(_face, 0.0), push)


func _attack_power() -> float:
	return maxf(1.0, float(owner_player.get("damage_bonus")) if owner_player.get("damage_bonus") != null else 1.0)


func _anim_speed() -> float:
	if owner_player.has_method("get_attack_speed_bonus_percent"):
		return clampf(1.0 + float(owner_player.call("get_attack_speed_bonus_percent")) / 100.0, 1.0, MAX_ANIM_SPEED)
	return 1.0


func _spark(at: Vector2, big: bool) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var fx: Node2D = SparkScene.instantiate() as Node2D
	parent.add_child(fx)
	fx.global_position = at
	if big:
		fx.scale *= BIG_SPARK_SCALE


func _play_hit(key: String) -> void:
	var parent: Node = get_parent()
	if parent == null or not SOUNDS.has(key) or DisplayServer.get_name() == "headless":
		return
	var cfg: Array = SOUNDS[key]
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = cfg[0]
	sfx.volume_db = float(cfg[1])
	sfx.pitch_scale = float(cfg[2]) * (1.0 + randf_range(-SFX_PITCH_JITTER, SFX_PITCH_JITTER))
	sfx.max_distance = SFX_MAX_DISTANCE
	parent.add_child(sfx)
	sfx.global_position = global_position
	sfx.finished.connect(sfx.queue_free)
	sfx.play()


func _spawn_ghost() -> void:
	var parent: Node = get_parent()
	if parent == null or _sprite == null or _sprite.sprite_frames == null:
		return
	var g := Sprite2D.new()
	g.texture = _sprite.sprite_frames.get_frame_texture(&"kare", _cell)
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.centered = false
	g.flip_h = _sprite.flip_h
	g.offset = _sprite.offset
	g.scale = _sprite.scale
	g.modulate = Color(1.0, 1.0, 1.0, GHOST_ALPHA)
	parent.add_child(g)
	g.global_position = global_position + Vector2(0.0, -_z)
	var tw: Tween = g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, GHOST_LIFE)
	tw.tween_callback(g.queue_free)


func _update_visual() -> void:
	if _sprite == null:
		return
	if _sprite.frame != _cell:
		_sprite.frame = _cell
	var flip: bool = _face < 0.0
	_sprite.flip_h = flip
	_sprite.offset = Vector2(-(CELL - FOOT.x) if flip else -FOOT.x, -FOOT.y)
	_sprite.position = Vector2(0.0, -_z)
	if _shadow != null:
		var k: float = 1.0 - clampf(_z / 30.0, 0.0, 0.5)
		_shadow.scale = Vector2.ONE * k


func _net_code() -> int:
	var idx: int = maxi(0, MOVE_NAMES.find(_mv))
	return (1 if _face < 0.0 else 0) | (2 if _side < 0.0 else 0) | (4 if _pk else 0) | (8 if _chain else 0) \
			| (idx << 4) | (maxi(0, _resume) << 8) | (4096 if _moving else 0)


func _send_event() -> void:
	if is_puppet or not NetworkManager.net_active(self):
		return
	NetworkManager.broadcast_dovuscu.rpc(multiplayer.get_unique_id(), state, global_position, _to, _net_code(), _dur, _speed)


func _net_tick(delta: float) -> void:
	if not NetworkManager.net_active(self) or (state != S.FOLLOW and state != S.STRIKE):
		return
	_net_t -= delta
	if _net_t > 0.0:
		return
	_net_t = NET_INTERVAL
	if _net_sent.is_finite() and _net_sent.distance_to(global_position) < 0.5:
		return
	_net_sent = global_position
	NetworkManager.broadcast_dovuscu_pos.rpc(multiplayer.get_unique_id(), global_position, _net_code())


func apply_remote_event(s: int, pos: Vector2, to: Vector2, code: int, dur: float, speed: float) -> void:
	if s < 0 or s > S.REC or not pos.is_finite() or not to.is_finite():
		return
	_face = -1.0 if code & 1 else 1.0
	_side = -1.0 if code & 2 else 1.0
	_pk = code & 4 != 0
	_chain = code & 8 != 0
	_mv = MOVE_NAMES[clampi((code >> 4) & 15, 0, MOVE_NAMES.size() - 1)]
	_resume = ((code >> 8) & 15) if _chain else -1
	_speed = clampf(speed, 1.0, MAX_ANIM_SPEED)
	if global_position.distance_to(pos) > NET_SNAP_DISTANCE:
		global_position = pos
	if s == S.FLY:
		_from = global_position if global_position.distance_to(pos) < 20.0 else pos
		_to = to
		_dur = clampf(dur, 0.05, 0.6)
		_hop = hop_height(_from.distance_to(_to), _pk and not _chain)
		_ft = 0.0
		_ghost_t = 0.0
		_net_pos = to
		state = S.FLY
	elif s == S.STRIKE:
		_net_pos = pos
		_z = 0.0
		_start_move(_mv, 0)
	else:
		_net_pos = pos
		_z = 0.0
		state = S.FOLLOW
	_t = 0.0


func apply_remote_pos(pos: Vector2, code: int) -> void:
	if not pos.is_finite():
		return
	_net_pos = pos
	if state == S.FOLLOW:
		_face = -1.0 if code & 1 else 1.0
