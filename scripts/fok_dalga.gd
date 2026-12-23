extends RefCounted


const HideBrushScript := preload("res://scripts/hide_brush.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")
const WaveFx := preload("res://scripts/fok_dalga_fx.gd")

const SRC := "s:evcil_fok"
const ACT_WAVE := 9
const REAR_TIME := 0.36
const SLAM_TIME := 0.44
const HOLD_TIME := 1.15
const RETRY := 0.25
const PATIENCE := 4.0
const MIN_REACH := 60.0
const WALL_STEP := 8.0
const BIG_WEIGHT := 3
const DIR_NAMES := ["right", "right", "down", "left", "left", "left", "up", "right"]

var pet: Node2D = null
var timer: float = PetCatalog.FOK_WAVE_EVERY * 0.5
var state_t: float = -1.0
var dir_index: int = 0
var reach: float = WaveFx.LENGTH
var pushed: int = 0

var _wait: float = 0.0
var _slammed: bool = false
var _from: Vector2 = Vector2.ZERO
var _glide: Vector2 = Vector2.ZERO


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
	if score < (PetCatalog.FOK_CROWD if _wait < PATIENCE else 1):
		timer = RETRY
		return false
	timer = PetCatalog.FOK_WAVE_EVERY
	_wait = 0.0
	pet.send_act(ACT_WAVE, pet.global_position, float(int(best["dir"]) * 1000 + int(best["reach"])))
	_begin(pet.global_position, int(best["dir"]), float(int(best["reach"])))
	return true


func remote(code: int, pos: Vector2, val: float) -> void:
	if code == ACT_WAVE:
		_begin(pos, int(val) / 1000, float(int(val) % 1000))


func _begin(from: Vector2, index: int, reach_texels: float) -> void:
	_from = from
	_glide = pet.global_position
	dir_index = posmod(index, 8)
	reach = reach_texels
	state_t = 0.0
	_slammed = false


func _perform(delta: float) -> bool:
	state_t += delta
	pet.hold()
	pet.face_dir(DIR_NAMES[dir_index])
	pet.global_position = _glide.lerp(_from, clampf(state_t / REAR_TIME, 0.0, 1.0))
	_pose()
	if not _slammed and state_t >= SLAM_TIME:
		_slammed = true
		_release()
	if state_t < HOLD_TIME:
		return true
	state_t = -1.0
	pet.clip = ""
	pet.nod = 0.0
	pet.jitter = 0.0
	return false


func _pose() -> void:
	var fwd: float = [1.0, 1.0, 0.0, -1.0, -1.0, -1.0, 0.0, 1.0][dir_index]
	pet.nod = 0.0
	pet.jitter = 0.0
	if state_t < 0.08:
		pet.clip = "coil_"
	elif state_t < 0.14:
		pet.clip = "idle_"
	elif state_t < 0.19:
		pet.clip = "rise_"
	elif state_t < REAR_TIME:
		pet.clip = "rear_"
		pet.jitter = -fwd
		pet.nod = -1.0 if state_t > 0.24 else 0.0
	elif state_t < SLAM_TIME:
		pet.clip = "idle_"
		pet.jitter = fwd * 2.0
		pet.nod = -3.0
	elif state_t < SLAM_TIME + 0.24:
		pet.clip = "slam_"
		pet.jitter = fwd * 3.0
	else:
		pet.clip = "walk_"
		pet.jitter = roundf(fwd * maxf(0.0, 3.0 - (state_t - SLAM_TIME - 0.24) * 8.0))


func _release() -> void:
	var a: float = 1.0
	if pet.is_puppet:
		a = AllyFxDensity.mult_for(pet, pet.owner_body)
	var wave: Node2D = WaveFx.spawn(pet.get_tree(), _from, dir_index, reach, a)
	if wave == null or pet.is_puppet:
		return
	pushed = 0
	wave.on_step = hit_step.bind({}, weakref(pet.owner_body), weakref(self))


static func hit_step(wave: Node2D, done: Dictionary, owner_ref: WeakRef, act_ref: WeakRef) -> void:
	var o: Node2D = owner_ref.get_ref() as Node2D
	if o == null:
		return
	var u: Vector2 = WaveFx.dir_vector(wave.dir_index)
	var at: Vector2 = wave.global_position + u * wave.head() * WaveFx.TEXEL
	var moved: int = 0
	for e in EnemyQueryScript.candidates(wave.get_tree(), at, 70.0):
		if not strikable(e) or done.has(e.get_instance_id()) or not wave.touches((e as Node2D).global_position, body_of(e)):
			continue
		done[e.get_instance_id()] = true
		moved += int(strike(o, e, u))
	if moved > 0:
		BalanceLogScript.on_util(SRC, "push", float(moved))
		var act: Object = act_ref.get_ref()
		if act != null:
			act.pushed += moved


static func strike(o: Node2D, e: Node2D, u: Vector2) -> bool:
	var ap: float = maxf(1.0, float(o.get("damage_bonus")) if o.get("damage_bonus") != null else 1.0)
	var dmg: float = ap * PetCatalog.FOK_WAVE_RATIO
	var crit: bool = false
	if o.has_method("_roll_ability_crit") and o.has_method("_apply_ability_crit"):
		crit = bool(o.call("_roll_ability_crit"))
		dmg = float(o.call("_apply_ability_crit", dmg, crit))
	var shoved: bool = e.get("is_boss") != true and e.has_method("apply_skill_push")
	if shoved:
		e.apply_skill_push(u, PetCatalog.FOK_WAVE_PUSH)
	BalanceLogScript.tag(StringName(SRC))
	e.take_damage(dmg, crit, 0.0, true)
	return shoved


func _active() -> bool:
	var o: Node2D = pet.owner_body
	if HouseSiege.muted(o, pet) or HideBrushScript.is_hidden(o):
		return false
	if o.get("is_dead") == true or o.get("is_downed") == true:
		return false
	if o.has_method("is_safe_zone_frozen") and o.call("is_safe_zone_frozen"):
		return false
	return not (o.has_method("is_indoors_now") and bool(o.call("is_indoors_now")))


static func strikable(e: Variant) -> bool:
	if e == null or not is_instance_valid(e):
		return false
	var n: Node2D = e as Node2D
	return n != null and n.is_inside_tree() and n.get("is_dead") != true and n.get("is_ability_invisible") != true and n.has_method("take_damage")


static func body_of(e: Node2D) -> float:
	var r: Variant = e.get("_body_radius")
	return clampf(float(r) if r != null else 8.0, 0.0, 24.0) * 0.5


static func open_reach(from: Vector2, u: Vector2) -> float:
	var d: float = WALL_STEP
	while d <= WaveFx.REACH:
		if GameManager.is_position_blocked_by_forest(from + u * d):
			return (d - WALL_STEP) / WaveFx.TEXEL
		d += WALL_STEP
	return WaveFx.LENGTH


static func pick_direction(tree: SceneTree, from: Vector2) -> Dictionary:
	if tree == null:
		return {}
	var near: Array = []
	for e in EnemyQueryScript.candidates(tree, from, WaveFx.REACH + 40.0):
		if strikable(e) and (e as Node2D).global_position.distance_to(from) < WaveFx.REACH + 40.0:
			near.append(e)
	if near.is_empty():
		return {}
	var best: Dictionary = {}
	for i in 8:
		var u: Vector2 = WaveFx.dir_vector(i)
		var open: float = open_reach(from, u)
		if open < MIN_REACH:
			continue
		var score: int = 0
		var side: float = 0.0
		for e: Node2D in near:
			var d: Vector2 = (e.global_position - from) / WaveFx.TEXEL
			var s: float = d.dot(u)
			var v: float = absf(d.dot(u.orthogonal()))
			if s < 0.0 or s > open or v > WaveFx.half_at(s) + WaveFx.HIT_SIDE:
				continue
			score += BIG_WEIGHT if e.get("is_boss") == true or e.get("is_elite") == true else 1
			side += v
		if score > int(best.get("score", 0)) or (score > 0 and score == int(best.get("score", 0)) and side < float(best["side"])):
			best = {"dir": i, "score": score, "reach": open, "side": side}
	return best
