extends "res://scripts/enchant_behavior.gd"


const DAZZLE_SCALE := 1.0 / 1.212
const DAZZLE_Z := 26
const BOSS_WEAKEN := 0.2

var _hold: Dictionary = {}


func process_extra(delta: float) -> void:
	if not is_instance_valid(weapon) or not weapon.has_method("beam_targets"):
		return
	var now: int = Time.get_ticks_msec()
	var seen: Dictionary = {}
	for e in weapon.beam_targets():
		if not is_enemy(e):
			continue
		var id: int = e.get_instance_id()
		seen[id] = true
		var rec: Dictionary = _hold.get(id, {})
		if rec.is_empty():
			rec = {"node": e, "t": 0.0, "block": 0}
			_hold[id] = rec
		if now < int(rec["block"]):
			continue
		rec["t"] = float(rec["t"]) + delta
		if float(rec["t"]) >= f("dz_need", 3.0):
			rec["t"] = 0.0
			rec["block"] = now + int(f("dz_dur", 1.5) * 1000.0)
			_dazzle(e)
	for id in _hold.keys():
		if not seen.has(id):
			_hold.erase(id)


func beam_glow(t: Node) -> float:
	if not is_instance_valid(t):
		return 0.0
	var rec: Dictionary = _hold.get(t.get_instance_id(), {})
	if rec.is_empty():
		return 0.0
	if Time.get_ticks_msec() < int(rec["block"]):
		return 2.0
	return clampf(float(rec["t"]) / maxf(0.1, f("dz_need", 3.0)), 0.0, 1.0)


func _tough(e: Node) -> bool:
	return e.get("is_boss") == true or e.get("is_elite") == true


func advance_dazzle(e: Node, sec: float) -> void:
	if not is_enemy(e):
		return
	var rec: Dictionary = _hold.get(e.get_instance_id(), {})
	if rec.is_empty() or Time.get_ticks_msec() < int(rec["block"]):
		return
	rec["t"] = float(rec["t"]) + sec


func _dazzle(e: Node) -> void:
	var pos: Vector2 = (e as Node2D).global_position
	combo_emit("dazzle", {"t": e, "pos": pos, "dur": f("dz_dur", 1.5)})
	sprite("rainbow_dazzle", EnemyAim.point(e as Node2D), {"scale": Vector2.ONE * DAZZLE_SCALE, "z": DAZZLE_Z})
	_apply_daze(e, f("dz_dur", 1.5))
	if f("dz_burst") > 0.0:
		for o in enemies_near(pos, f("dz_burst_r", 70.0), e):
			hit(o, ap() * f("dz_burst"))
			_apply_daze(o, f("dz_burst_stun", 0.75))


func _apply_daze(e: Node, dur: float) -> void:
	if not is_enemy(e):
		return
	if _tough(e):
		el(e, "weaken", {"pct": f("dz_boss_pct", BOSS_WEAKEN), "dur": f("dz_boss", 3.0) * dur / maxf(0.1, f("dz_dur", 1.5))})
		return
	el(e, "stun", {"dur": dur})
	if f("dz_vuln") > 0.0:
		el(e, "vuln", {"pct": f("dz_vuln"), "dur": dur})
