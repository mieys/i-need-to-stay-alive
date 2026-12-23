extends RefCounted


const HideBrushScript := preload("res://scripts/hide_brush.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const BossBarArtScript := preload("res://scripts/boss_bar_art.gd")
const MarkScript := preload("res://scripts/baykus_isareti.gd")

const SRC := "s:evcil_baykus"
const ACT_HUNT := 13
enum S { IDLE, OUT, BACK }
const THINK := 0.25
const RISE := 0.2
const HIGH := 48.0
const FOLLOW_LIFT := 11.0
const LIFT_RATE := 60.0
const OUT_SPEED := 190.0
const BACK_SPEED := 150.0
const FIND_NEAR := 45.0
const HEAD_PART := 0.62
const FRONT_BIAS := 60.0

var pet: Node2D = null
var timer: float = PetCatalog.BAYKUS_EVERY * 0.5
var state: int = S.IDLE
var target: Node2D = null
var _t: float = 0.0
var _dur: float = 1.0
var _from: Vector2 = Vector2.ZERO
var _goal: Vector2 = Vector2.ZERO
var _out_dir: Vector2 = Vector2.RIGHT
var _lift_from: float = 0.0
var _lift_goal: float = 26.0


func _init(p: Node2D) -> void:
	pet = p


func drive(delta: float) -> bool:
	_pin_depth()
	if state != S.IDLE:
		return _fly(delta)
	pet.lift = move_toward(pet.lift, FOLLOW_LIFT if pet._moving else 0.0, LIFT_RATE * delta)
	if pet.is_puppet or not _active():
		return false
	timer -= delta * PetCatalog.cd_rate(pet.owner_body)
	if timer > 0.0:
		return false
	var e: Node2D = pick()
	if e == null:
		timer = THINK
		return false
	timer = PetCatalog.BAYKUS_EVERY
	pet.send_act(ACT_HUNT, e.global_position, float(int(e.get_meta("network_enemy_id", 0))))
	_begin(e, e.global_position)
	return _fly(0.0)


func remote(code: int, pos: Vector2, val: float) -> void:
	if code != ACT_HUNT:
		return
	var e: Node2D = NetworkManager.find_enemy_by_net_id(int(val)) as Node2D
	_begin(e if e != null else _find_near(pos), pos)


func _begin(e: Node2D, pos: Vector2) -> void:
	target = e
	_goal = pos
	state = S.OUT
	_set_air(true)
	_t = 0.0
	_from = pet.global_position
	_lift_from = pet.lift
	_lift_goal = _head_lift(e)
	_dur = clampf(_from.distance_to(pos) / OUT_SPEED, 0.4, 1.1)
	_out_dir = (pos - _from).normalized() if pos.distance_to(_from) > 1.0 else Vector2.RIGHT


func _fly(delta: float) -> bool:
	var o: Node2D = pet.owner_body
	if o.get("is_dead") == true or o.get("is_downed") == true:
		_finish()
		return false
	_t += delta
	var before := Vector2(pet.global_position.x, pet.global_position.y - pet.lift)
	pet.hold()
	if state == S.OUT:
		if markable(target):
			_goal = target.global_position
		var u: float = clampf((_t - RISE) / _dur, 0.0, 1.0)
		pet.global_position = _from.lerp(_goal + Vector2(0.0, 2.0), smoothstep(0.0, 1.0, u))
		pet.lift = lerpf(lerpf(_lift_from, HIGH, smoothstep(0.0, RISE * 1.3, _t)), _lift_goal, smoothstep(0.55, 1.0, u))
		pet.clip = "glide_" if u > 0.55 else "walk_"
		if u >= 1.0:
			_arrive()
	else:
		var u: float = smoothstep(0.0, 1.0, clampf(_t / _dur, 0.0, 1.0))
		var home: Vector2 = pet._heel_point()
		pet.global_position = _from.bezier_interpolate(_from + _out_dir * 46.0 + Vector2(0.0, -26.0), home + Vector2(0.0, -34.0), home, u)
		pet.lift = lerpf(lerpf(_lift_goal, HIGH, smoothstep(0.0, 0.35, u)), 0.0, smoothstep(0.72, 1.0, u))
		pet.clip = "glide_" if u < 0.12 else "walk_"
		if _t >= _dur:
			_finish()
	var step: Vector2 = Vector2(pet.global_position.x, pet.global_position.y - pet.lift) - before
	if step.length() > 0.2:
		pet.face_dir(pet._dir_of(Vector2(step.x * 1.4, step.y)))
	return true


func _arrive() -> void:
	if markable(target):
		MarkScript.put(target, not pet.is_puppet)
		if not pet.is_puppet:
			BalanceLogScript.on_util(SRC, "mark")
	elif not pet.is_puppet:
		timer = minf(timer, 1.0)
	target = null
	state = S.BACK
	_t = 0.0
	_from = pet.global_position
	_dur = clampf(_from.distance_to(pet.owner_body.global_position) / BACK_SPEED, 0.75, 1.6)


func _finish() -> void:
	state = S.IDLE
	target = null
	pet.clip = ""
	_set_air(false)


func _pin_depth() -> void:
	var proxy: Node2D = pet._proxy
	if is_instance_valid(proxy) and not proxy.has_meta("_foot_visual"):
		_set_air(state != S.IDLE)


func _set_air(on: bool) -> void:
	pet.set_shadow(not on)
	var proxy: Node2D = pet._proxy
	if is_instance_valid(proxy):
		proxy.set_meta("_foot_visual", pet._sprite)
		proxy.set_meta("_foot_local", FRONT_BIAS if on else 0.0)


func pick() -> Node2D:
	var tree: SceneTree = pet.get_tree()
	if tree == null:
		return null
	var o: Vector2 = pet.owner_body.global_position
	var best: Node2D = null
	var best_rank: int = -1
	var best_hp: float = -1.0
	for c: Variant in EnemyQueryScript.candidates(tree, o, PetCatalog.BAYKUS_RANGE + 40.0):
		if not markable(c):
			continue
		var e: Node2D = c as Node2D
		if e.global_position.distance_to(o) > PetCatalog.BAYKUS_RANGE:
			continue
		var rank: int = 2 if e.get("is_boss") == true else (1 if e.get("is_elite") == true else 0)
		var hp: float = float(e.get("health")) + float(e.get("item_shield_hp"))
		if rank > best_rank or (rank == best_rank and hp > best_hp):
			best_rank = rank
			best_hp = hp
			best = e
	return best


static func markable(c: Variant) -> bool:
	if c == null or not is_instance_valid(c):
		return false
	var e: Node2D = c as Node2D
	return e != null and e.is_inside_tree() and "owl_mark" in e and e.get("is_dead") != true \
			and e.get("is_ability_invisible") != true and e.get("is_retreating") != true


func _find_near(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d: float = FIND_NEAR
	for c: Variant in EnemyQueryScript.candidates(pet.get_tree(), pos, FIND_NEAR + 20.0):
		if markable(c) and (c as Node2D).global_position.distance_to(pos) < best_d:
			best = c as Node2D
			best_d = best.global_position.distance_to(pos)
	return best


static func _head_lift(e: Node2D) -> float:
	if e == null or not is_instance_valid(e):
		return 26.0
	var top: Variant = BossBarArtScript.head_top_local(e.get("frame_sprite") as Sprite2D)
	return clampf(-float(top) * absf(e.global_scale.y) * HEAD_PART, 14.0, 70.0) if top != null else 26.0


func _active() -> bool:
	var o: Node2D = pet.owner_body
	if HouseSiege.muted(o, pet) or HideBrushScript.is_hidden(o):
		return false
	if o.get("is_dead") == true or o.get("is_downed") == true:
		return false
	if o.has_method("is_safe_zone_frozen") and o.call("is_safe_zone_frozen"):
		return false
	return not (o.has_method("is_indoors_now") and bool(o.call("is_indoors_now")))
