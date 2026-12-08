extends "res://scripts/enchant_behavior.gd"


const KILL_HASTE_TIME := 3.0
const DEDUPE_MSEC := 2000
var _marked: Dictionary = {}
var _pending_event_rewards: int = 0
var _pending_msec: int = 0


func dot_rolls_lifesteal() -> bool:
	return false


func bleed_look(_stacks: int) -> int:
	return 3


func damage_extra(dmg: float, t: Node2D) -> float:
	if (f("kp_kill_haste") > 0.0 or f("kp_kill_heal") > 0.0) and dot_stacks(t) > 0:
		mark_kill(t, "kp_kill", 0.8)
		var now: int = Time.get_ticks_msec()
		for id in _marked.keys():
			if now - int(_marked[id]) > DEDUPE_MSEC:
				_marked.erase(id)
		_marked[t.get_instance_id()] = now
	return dmg


func hit_extra(t: Node, dmg: float, is_primary: bool, proj: Node2D) -> void:
	if proj != null or not is_enemy(t) or not can_act():
		return
	dot_add(t, ap() * f("kp_ap", 0.20) * (1.0 if is_primary else f("kp_area", 1.0)), f("kp_dur", 3.0), 1)
	if f("kp_leech") > 0.0 and is_primary:
		heal_owner(dmg * f("kp_leech"))


func on_event(event: String, _data: Dictionary) -> void:
	if event == "kp_kill":
		_pending_event_rewards += 1
		_pending_msec = Time.get_ticks_msec()
		_kill_bonus()


func on_dot_victim_died(rec: Dictionary) -> void:
	var now: int = Time.get_ticks_msec()
	var victim: Variant = rec.get("node")
	var vid: int = victim.get_instance_id() if is_instance_valid(victim) else 0
	if vid != 0 and _marked.has(vid):
		var marked_at: int = int(_marked[vid])
		_marked.erase(vid)
		if now - marked_at <= DEDUPE_MSEC and _pending_event_rewards > 0 and now - _pending_msec <= DEDUPE_MSEC:
			_pending_event_rewards -= 1
			return
	_kill_bonus()


func _kill_bonus() -> void:
	if not can_act():
		return
	if f("kp_kill_haste") > 0.0:
		haste(f("kp_kill_haste"), KILL_HASTE_TIME)
	if f("kp_kill_heal") > 0.0:
		heal_owner(max_hp() * f("kp_kill_heal"))
