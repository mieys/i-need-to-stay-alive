extends RefCounted


const HideBrushScript := preload("res://scripts/hide_brush.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")
const HoneyFx := preload("res://scripts/ari_bal_fx.gd")

const SRC := "s:evcil_ari"
const ACT_HONEY := 12
const APPROACH := 0.25
const SETTLE := 0.5
const REST := Vector2(-23.0, 12.0)
const FRONT_BIAS := 60.0
const BEHIND_UNTIL := 0.5
const BEHIND_X := 15.0
const BEE_HEIGHT := 19.5
const FEET := 15.0
const TX := EntityScale.SIZE

var pet: Node2D = null
var timer: float = PetCatalog.ARI_HONEY_EVERY * 0.5
var state_t: float = -1.0

var _from: Vector2 = Vector2.ZERO
var _fx_on: bool = false
var _given: bool = false


func _init(p: Node2D) -> void:
	pet = p


func drive(delta: float) -> bool:
	_pin_depth()
	if state_t >= 0.0:
		return _perform(delta)
	if pet.is_puppet or not _active():
		return false
	timer -= delta * PetCatalog.cd_rate(pet.owner_body)
	if timer > 0.0:
		return false
	timer = PetCatalog.ARI_HONEY_EVERY
	pet.send_act(ACT_HONEY, pet.global_position, 0.0)
	_begin()
	return _perform(0.0)


func remote(code: int, _pos: Vector2, _val: float) -> void:
	if code == ACT_HONEY:
		_begin()


func _begin() -> void:
	state_t = 0.0
	_from = pet.global_position
	_fx_on = false
	_given = false


func _perform(delta: float) -> bool:
	var o: Node2D = pet.owner_body
	if o.get("is_dead") == true or o.get("is_downed") == true:
		_finish()
		return false
	state_t += delta
	var d: float = state_t - APPROACH
	if d >= 0.0 and not _fx_on:
		_fx_on = true
		HoneyFx.play(o, AllyFxDensity.mult_for(pet, o) if pet.is_puppet else 1.0)
	if d >= HoneyFx.ABSORB and not _given:
		_given = true
		if not pet.is_puppet and o.has_method("apply_honey_buff"):
			o.apply_honey_buff()
	if d >= HoneyFx.BEE_END + SETTLE and _given:
		_finish()
		return false
	if d >= HoneyFx.BEE_END:
		pet.hold()
		var back: float = smoothstep(0.0, SETTLE, d - HoneyFx.BEE_END)
		pet.global_position = _ground_at(HoneyFx.BEE_END).lerp(o.global_position + REST, back)
		pet.lift = _lift_at(HoneyFx.BEE_END) * (1.0 - back)
		pet.face_dir("left" if back < 0.8 else "right")
		_set_depth(true)
		return true
	pet.hold()
	var at: Vector2 = _ground_at(maxf(d, 0.0))
	if d < 0.0:
		var k: float = smoothstep(0.0, 1.0, state_t / APPROACH)
		pet.global_position = _from.lerp(at, k)
		pet.lift = _lift_at(0.0) * k
		pet.face_dir(pet._dir_of(at - _from))
		return true
	pet.global_position = at
	pet.lift = _lift_at(d)
	var a: Vector3 = HoneyFx.bee_at(d)
	var b: Vector3 = HoneyFx.bee_at(d + 0.02)
	_set_depth(d > BEHIND_UNTIL or a.z >= 0.0 or absf(a.x) > BEHIND_X)
	if d < HoneyFx.BEE_END - 0.03:
		pet.face_dir(pet._dir_of(Vector2(b.x - a.x, b.y - a.y)))
	return true


func _ground_at(time: float) -> Vector2:
	var q: Vector3 = HoneyFx.bee_at(time)
	return pet.owner_body.global_position + Vector2(q.x * TX, FEET + 8.5 * q.z * TX)


func _lift_at(time: float) -> float:
	var q: Vector3 = HoneyFx.bee_at(time)
	return FEET + 8.5 * q.z * TX - BEE_HEIGHT * TX - (q.y - 3.0) * TX


func _finish() -> void:
	state_t = -1.0
	pet.lift = 0.0
	_set_depth(false)


func _pin_depth() -> void:
	var proxy: Node2D = pet._proxy
	if is_instance_valid(proxy) and not proxy.has_meta("_foot_visual"):
		_set_depth(false)


func _set_depth(front: bool) -> void:
	var proxy: Node2D = pet._proxy
	if is_instance_valid(proxy):
		proxy.set_meta("_foot_visual", pet._sprite)
		proxy.set_meta("_foot_local", FRONT_BIAS if front else 0.0)


func _active() -> bool:
	var o: Node2D = pet.owner_body
	if HouseSiege.muted(o, pet) or HideBrushScript.is_hidden(o):
		return false
	if o.get("is_dead") == true or o.get("is_downed") == true:
		return false
	if o.has_method("is_safe_zone_frozen") and o.call("is_safe_zone_frozen"):
		return false
	return not (o.has_method("is_indoors_now") and bool(o.call("is_indoors_now")))
