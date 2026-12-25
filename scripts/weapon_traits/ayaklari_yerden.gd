extends "res://scripts/enchant_behavior.gd"


const MincikaMath := preload("res://scripts/mincika_math.gd")
const ComboBoom := preload("res://scripts/combo_boom.gd")
const BUMP_R := 18.0
const BUMP_MAX := 10
const SLOW_DUR := 1.0
const LAND_R := 45.0
const LAND_AP := 0.5
const LAND_MAX := 8

var _air: Dictionary = {}
var _bumps: int = 0
var _lands: int = 0
var _splashed: Dictionary = {}
var _plan_of: Dictionary = {}
var bumped_total: int = 0
var landed_total: int = 0


func push_mult() -> float:
	return f("mk_push", 1.0)


func dragon_chain() -> bool:
	return flag("mk_dragon")


func on_launch(e: Node2D, plan: Dictionary) -> void:
	if not can_act() or (f("mk_domino") <= 0.0 and f("mk_slow") <= 0.0 and not flag("mk_dragon")):
		return
	if not is_same(_plan_of, plan):
		_plan_of = plan
		_bumps = 0
		_lands = 0
		_splashed.clear()
	var old: Dictionary = _air.get(e.get_instance_id(), {})
	_air[e.get_instance_id()] = {"e": e, "t": MincikaMath.air_time(float(plan["hop"])), "big": bool(plan["big"]) or bool(old.get("big", false)),
		"bumped": bool(old.get("bumped", false)), "wait": 0.06}


func process_extra(delta: float) -> void:
	for id: int in _air.keys():
		var a: Dictionary = _air[id]
		if not is_enemy(a["e"]):
			_air.erase(id)
			continue
		a["t"] = float(a["t"]) - delta
		a["wait"] = float(a["wait"]) - delta
		if f("mk_domino") > 0.0 and not bool(a["bumped"]) and float(a["wait"]) <= 0.0 and _bumps < BUMP_MAX:
			_try_bump(a)
		if float(a["t"]) <= 0.0:
			_air.erase(id)
			_land(a)


func _try_bump(a: Dictionary) -> void:
	var e: Node2D = a["e"]
	for o: Node in enemies_near(e.global_position, BUMP_R, e):
		if _air.has(o.get_instance_id()):
			continue
		a["bumped"] = true
		_bumps += 1
		bumped_total += 1
		hit(o, ap() * f("mk_domino"))
		hit(e, ap() * f("mk_domino"))
		return


func _land(a: Dictionary) -> void:
	if not is_enemy(a["e"]) or not bool(a["big"]):
		return
	var e: Node2D = a["e"]
	if f("mk_slow") > 0.0:
		el(e, "slow", {"pct": f("mk_slow"), "dur": SLOW_DUR})
	if not flag("mk_dragon") or _lands >= LAND_MAX:
		return
	_lands += 1
	landed_total += 1
	sprite("kb_toz", e.global_position, ComboBoom.data("kb_toz", LAND_R))
	for o: Node in enemies_near(e.global_position, LAND_R, e):
		if _splashed.has(o.get_instance_id()):
			continue
		_splashed[o.get_instance_id()] = true
		hit(o, ap() * LAND_AP)
