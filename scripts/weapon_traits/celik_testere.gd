extends "res://scripts/enchant_behavior.gd"


const MIN_TICK := 0.08
const FLIGHT_TIME := 1.1

var saws: int = 0
var hops: int = 0


func _haste_mult() -> float:
	return float(weapon.call("boomerang_haste")) if is_instance_valid(weapon) and weapon.has_method("boomerang_haste") else 1.0


func _saw_tick() -> float:
	return maxf(MIN_TICK, f("saw_tick", 0.2) / _haste_mult())


func throw_gap() -> float:
	return (FLIGHT_TIME / _haste_mult() + f("saw_dur", 1.2) + f("saw_next_dur")) * 0.5


func _contact_ratio() -> float:
	var r: float = float(weapon.get("card_damage_bonus_ratio")) if is_instance_valid(weapon) and "card_damage_bonus_ratio" in weapon else 0.35
	return maxf(0.01, r)


func projectile_extra(proj: Node2D, _target: Node2D, _is_extra: bool) -> void:
	if not ("saw_dur" in proj):
		return
	proj.set("saw_dur", f("saw_dur", 1.2))
	proj.set("saw_tick", _saw_tick())
	proj.set("saw_radius", f("saw_radius", 32.0))
	proj.set("saw_ratio", f("saw_ap", 0.15) / _contact_ratio())
	proj.set("saw_slow", f("saw_slow"))
	proj.set("saw_ramp", f("saw_ramp"))
	proj.set("saw_ramp_max", f("saw_ramp_max", 0.4))
	proj.set("saw_next_dur", f("saw_next_dur"))
	proj.set("saw_next_range", f("saw_next_range", 140.0))
	proj.set("net_pid", randi_range(1, 2147483646))


func look_extra(proj: Node2D, d: Dictionary) -> Dictionary:
	if proj == null or not ("saw_dur" in proj) or float(proj.get("saw_dur")) <= 0.0:
		return d
	var props: Dictionary = (d.get("props", {}) as Dictionary).duplicate()
	for k in ["saw_dur", "saw_tick", "saw_radius", "saw_next_dur", "net_pid"]:
		props[k] = proj.get(k)
	d["props"] = props
	return d


func _send(kind: String, proj: Node2D, extra: Dictionary = {}) -> void:
	if not NetworkManager.net_active(self) or not is_instance_valid(proj):
		return
	var data: Dictionary = extra.duplicate()
	data["pid"] = int(proj.get("net_pid"))
	NetworkManager.broadcast_enchant_area.rpc(kind, proj.global_position, data)


func on_boomerang_saw(proj: Node2D, dur: float) -> void:
	saws += 1
	_send("chakram_saw", proj, {"dur": dur})


func on_boomerang_bounce(proj: Node2D, _from_body: Node, to_body: Node) -> void:
	hops += 1
	if to_body is Node2D:
		_send("chakram_leg", proj, {"to": EnemyAim.point(to_body as Node2D)})


func on_boomerang_apex(proj: Node2D) -> void:
	if is_instance_valid(proj) and (bool(proj.get("saw_cut_short")) or (f("saw_next_dur") > 0.0 and int(proj.get("saws_done")) == 1)):
		_send("chakram_back", proj)
