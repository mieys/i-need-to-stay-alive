extends RefCounted


const HideBrushScript := preload("res://scripts/hide_brush.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")
const FokDalga := preload("res://scripts/fok_dalga.gd")
const SlideFx := preload("res://scripts/penguen_kayak_fx.gd")

const SRC := "s:evcil_penguen"
const ACT_SLIDE := 14
const SPIN := 0.44
const SHAKE := 0.5
const TOTAL := SlideFx.HOP + SlideFx.SLIDE + SPIN + SHAKE
const HIT_FROM := SlideFx.HOP * 0.8
const HIT_UNTIL := SlideFx.HOP + SlideFx.SLIDE + 0.1
const HIT_RADIUS := 20.0
const HOP_HEIGHT := 13.0
const RETRY := 0.25
const PATIENCE := 2.0
const MIN_REACH := 110.0
const WALL_STEP := 8.0
const BIG_WEIGHT := 3
const WALK_DIR := ["right", "right", "down", "left", "left", "left", "up", "right"]
const TAKE_OFF := [7, 0, 2, 4, 5, 5, 6, 7]
const LANDING := [1, 1, 2, 3, 3, 4, 6, 0]
const TX := EntityScale.SIZE

var pet: Node2D = null
var timer: float = PetCatalog.PENGUEN_SLIDE_EVERY * 0.5
var state_t: float = -1.0
var dir_index: int = 0
var reach: float = SlideFx.LENGTH
var frozen: int = 0

var _wait: float = 0.0
var _from: Vector2 = Vector2.ZERO
var _glide: Vector2 = Vector2.ZERO
var _head: Vector2 = Vector2.ZERO
var _done: Dictionary = {}
var _fx: Node2D = null


func _init(p: Node2D) -> void:
	pet = p


func drive(delta: float) -> bool:
	if state_t >= 0.0:
		return _perform(delta)
	if pet.is_puppet or not _active():
		return false
	timer -= delta * PetCatalog.cd_rate(pet.owner_body)
	if timer > 0.0:
		return false
	var best: Dictionary = pick_direction(pet.get_tree(), pet.global_position)
	var score: int = int(best.get("score", 0))
	_wait += RETRY
	if score < (PetCatalog.PENGUEN_CROWD if _wait < PATIENCE else 1):
		timer = RETRY
		return false
	timer = PetCatalog.PENGUEN_SLIDE_EVERY
	_wait = 0.0
	pet.send_act(ACT_SLIDE, pet.global_position, float(int(best["dir"]) * 1000 + int(best["reach"])))
	_begin(pet.global_position, int(best["dir"]), float(int(best["reach"])))
	return _perform(0.0)


func remote(code: int, pos: Vector2, val: float) -> void:
	if code == ACT_SLIDE:
		_begin(pos, int(val) / 1000, float(int(val) % 1000))


func _begin(from: Vector2, index: int, reach_texels: float) -> void:
	_from = from
	_head = from
	_glide = pet.global_position - from
	dir_index = posmod(index, 8)
	reach = reach_texels
	state_t = 0.0
	frozen = 0
	_done.clear()
	_fx = SlideFx.spawn(pet.get_tree(), from, dir_index, reach, AllyFxDensity.mult_for(pet, pet.owner_body) if pet.is_puppet else 1.0)


func _perform(delta: float) -> bool:
	state_t += delta
	pet.hold()
	if state_t >= TOTAL:
		state_t = -1.0
		pet.clip = ""
		pet.lift = 0.0
		pet.jitter = 0.0
		pet.face_dir("down")
		return false
	var at: Vector2 = _from + SlideFx.dir_vector(dir_index) * minf(SlideFx.travelled(state_t), reach) * TX
	if state_t >= HIT_FROM and state_t - delta < HIT_UNTIL:
		_touch(_head, at)
	_head = at
	pet.global_position = at + _glide * (1.0 - clampf(state_t / SlideFx.HOP, 0.0, 1.0))
	_pose()
	return true


func _pose() -> void:
	var up: float = 0.0
	pet.jitter = 0.0
	if state_t < SlideFx.HOP:
		var k: float = state_t / SlideFx.HOP
		var air: float = clampf((k - 0.22) / 0.78, 0.0, 1.0)
		up = HOP_HEIGHT * 4.0 * air * (1.0 - air)
		if air < 0.35:
			if k < 0.22:
				up = -1.0
			_look("idle_", WALK_DIR[dir_index])
		else:
			_look("flap_", str((TAKE_OFF if air < 0.6 else LANDING)[dir_index]))
	elif state_t < SlideFx.HOP + SlideFx.SLIDE:
		_look("flap_" if fmod(state_t - SlideFx.HOP, 0.36) < 0.12 else "slide_", str(dir_index))
	elif state_t < SlideFx.HOP + SlideFx.SLIDE + SPIN:
		var s: float = 1.0 - (state_t - SlideFx.HOP - SlideFx.SLIDE) / SPIN
		_look("flap_", str(posmod(dir_index + roundi((1.0 - s * s) * 8.0), 8)))
	else:
		var q: float = (state_t - SlideFx.HOP - SlideFx.SLIDE - SPIN) / SHAKE
		if q < 0.2 or q >= 0.85:
			up = 5.0 * sin(PI * q / 0.2) if q < 0.2 else 0.0
			_look("idle_", "down")
		else:
			pet.jitter = 1.0 if int((q - 0.2) * SHAKE * 30.0) % 2 == 0 else -1.0
			_look("shake_", "down")
	pet.lift = up * TX


func _look(clip: String, dir: String) -> void:
	pet.clip = clip
	pet.face_dir(dir)


func _touch(a: Vector2, b: Vector2) -> void:
	for e in EnemyQueryScript.candidates(pet.get_tree(), b, 80.0):
		if not FokDalga.strikable(e) or _done.has(e.get_instance_id()):
			continue
		var p: Vector2 = (e as Node2D).global_position
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) > HIT_RADIUS + FokDalga.body_of(e):
			continue
		_done[e.get_instance_id()] = true
		if is_instance_valid(_fx):
			_fx.ring(p)
		if not pet.is_puppet and strike(pet.owner_body, e):
			frozen += 1
			BalanceLogScript.on_util(SRC, "freeze", 1.0)


static func strike(o: Node2D, e: Node2D) -> bool:
	var ap: float = maxf(1.0, float(o.get("damage_bonus")) if o.get("damage_bonus") != null else 1.0)
	var dmg: float = ap * PetCatalog.PENGUEN_SLIDE_RATIO
	var crit: bool = false
	if o.has_method("_roll_ability_crit") and o.has_method("_apply_ability_crit"):
		crit = bool(o.call("_roll_ability_crit"))
		dmg = float(o.call("_apply_ability_crit", dmg, crit))
	var ices: bool = e.get("is_boss") != true and e.has_method("apply_freeze_full")
	if ices:
		e.apply_freeze_full(PetCatalog.PENGUEN_FREEZE_TIME)
	BalanceLogScript.tag(StringName(SRC))
	e.take_damage(dmg, crit, 0.0, true)
	return ices


func _active() -> bool:
	var o: Node2D = pet.owner_body
	if HouseSiege.muted(o, pet) or HideBrushScript.is_hidden(o):
		return false
	if o.get("is_dead") == true or o.get("is_downed") == true:
		return false
	if o.has_method("is_safe_zone_frozen") and o.call("is_safe_zone_frozen"):
		return false
	return not (o.has_method("is_indoors_now") and bool(o.call("is_indoors_now")))


static func open_reach(from: Vector2, u: Vector2) -> float:
	var d: float = WALL_STEP
	while d <= SlideFx.REACH:
		if GameManager.is_position_blocked_by_terrain(from + u * d):
			return (d - WALL_STEP) / TX
		d += WALL_STEP
	return SlideFx.LENGTH


static func pick_direction(tree: SceneTree, from: Vector2) -> Dictionary:
	if tree == null:
		return {}
	var near: Array = []
	for e in EnemyQueryScript.candidates(tree, from, SlideFx.REACH + 40.0):
		if FokDalga.strikable(e) and (e as Node2D).global_position.distance_to(from) < SlideFx.REACH + 30.0:
			near.append(e)
	if near.is_empty():
		return {}
	var best: Dictionary = {}
	for i in 8:
		var u: Vector2 = SlideFx.dir_vector(i)
		var open: float = open_reach(from, u)
		if open < MIN_REACH:
			continue
		var score: int = 0
		var side: float = 0.0
		for e: Node2D in near:
			var d: Vector2 = e.global_position - from
			var s: float = d.dot(u)
			var v: float = absf(d.dot(u.orthogonal()))
			if s < 0.0 or s > open * TX or v > HIT_RADIUS:
				continue
			score += BIG_WEIGHT if e.get("is_boss") == true or e.get("is_elite") == true else 1
			side += v
		if score > int(best.get("score", 0)) or (score > 0 and score == int(best.get("score", 0)) and side < float(best["side"])):
			best = {"dir": i, "score": score, "reach": open, "side": side}
	return best
