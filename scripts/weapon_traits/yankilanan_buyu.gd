extends "res://scripts/enchant_behavior.gd"


const RiftPull := preload("res://scripts/rift_pull.gd")
const REPEAT_GAP := 0.5
const PULL_FORCE := 4.5
const PULL_STOP := 10.0
const GREED_CAP := 0.5
const SHEET_SCALE := Vector2(1.0 / 1.212, 1.0 / 1.212)
const RIFT_LIFT := 7.0
const POP_SFX := "res://assets/audio/arcane_patlama.mp3"
const POP_SFX_DB := -8.0
const POP_SFX_PITCH := 1.0
const SUN_TIME := 1.55
const SUN_PULLS := [0.4, 1.15]
const SUN_LIFT := 12.0
const SUN_SFX_DB := -3.0
const SUN_SFX_PITCH := 0.72

var suns: int = 0
var _next_sun_msec: int = 0


func hit_extra(t: Node, _dmg: float, is_primary: bool, proj: Node2D) -> void:
	if not is_primary or proj == null or not is_enemy(t) or not can_act():
		return
	var at: Vector2 = (t as Node2D).global_position
	if f("sun_cd") > 0.0 and Time.get_ticks_msec() >= _next_sun_msec:
		_next_sun_msec = Time.get_ticks_msec() + int(f("sun_cd") * 1000.0)
		_open_sun(at)
		return
	sprite("void_rift_open", at + Vector2(0.0, -RIFT_LIFT), {"scale": SHEET_SCALE})
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		NetworkManager.request_rift_pull.rpc_id(NetworkManager._host_peer_id(), at)
	else:
		RiftPull.start(get_tree(), at)
	get_tree().create_timer(f("echo_delay", 0.8), false).timeout.connect(_pop.bind(at, 1.0, n("echo_repeat")))


func _open_sun(at: Vector2) -> void:
	suns += 1
	sprite("kara_gunes_open", at + Vector2(0.0, -SUN_LIFT), {"scale": SHEET_SCALE})
	for sec: float in SUN_PULLS:
		get_tree().create_timer(sec, false).timeout.connect(_pull.bind(at, f("sun_pull", 120.0)))
	get_tree().create_timer(SUN_TIME, false).timeout.connect(_sun_pop.bind(at))


func _pull(at: Vector2, radius: float) -> void:
	if not is_instance_valid(weapon) or not can_act():
		return
	for e in enemies_near(at, radius):
		if status(e, "boss"):
			continue
		var to_c: Vector2 = at - (e as Node2D).global_position
		var gap: float = to_c.length() - PULL_STOP
		if gap > 0.0:
			el(e, "knock", {"dir": to_c.normalized(), "dist": gap * PULL_FORCE, "quiet": true})


func _pop_sheet() -> String:
	return "void_rift_pop_60" if f("echo_radius", 45.0) >= 52.0 else "void_rift_pop_45"


func greed_mult(caught: int) -> float:
	return 1.0 + minf(GREED_CAP, f("echo_greed") * float(caught))


func _pop(at: Vector2, mult: float, repeats_left: int) -> void:
	if not is_instance_valid(weapon) or not can_act():
		return
	sprite(_pop_sheet(), at + Vector2(0.0, -RIFT_LIFT), {"scale": SHEET_SCALE, "sfx": POP_SFX, "sfx_db": POP_SFX_DB,
		"sfx_pitch": POP_SFX_PITCH})
	var victims: Array = enemies_near(at, f("echo_radius", 45.0))
	var amount: float = wdmg() * f("echo_dmg", 0.6) * mult * greed_mult(victims.size())
	for e in victims:
		hit(e, amount)
	if repeats_left > 0:
		get_tree().create_timer(REPEAT_GAP, false).timeout.connect(_pop.bind(at, mult * 0.5, repeats_left - 1))


func _sun_pop(at: Vector2) -> void:
	if not is_instance_valid(weapon) or not can_act():
		return
	sprite("kara_gunes_pop", at + Vector2(0.0, -RIFT_LIFT), {"scale": SHEET_SCALE, "sfx": POP_SFX, "sfx_db": SUN_SFX_DB,
		"sfx_pitch": SUN_SFX_PITCH})
	var victims: Array = enemies_near(at, f("sun_radius", 80.0))
	var amount: float = wdmg() * f("sun_dmg", 2.5) * greed_mult(victims.size())
	for e in victims:
		hit(e, amount)
	for e in victims:
		if is_enemy(e):
			el(e, "stun", {"dur": f("sun_stun", 1.0)})
