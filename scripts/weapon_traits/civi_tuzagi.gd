extends "res://scripts/enchant_behavior.gd"


const CiviToss := preload("res://scripts/ninja_civi_toss.gd")
const CiviMath := preload("res://scripts/ninja_civi_math.gd")

var throws: int = 0
var rings: int = 0
var _last_ring_msec: int = -1000000


func _nail_props() -> Dictionary:
	return {"nail_seed": randi_range(1, 2147483646), "nail_count": n("nails", CiviMath.COUNT), "nail_life": f("life", CiviMath.LIFE),
		"nail_uses": n("uses", 1), "nail_slow": f("nail_slow", 0.35), "nail_slow_dur": f("nail_slow_dur", 2.0),
		"nail_wait_bonus": f("wait_bonus")}


func projectile_extra(proj: Node2D, target: Node2D, _is_extra: bool) -> void:
	if not ("nail_seed" in proj):
		return
	throws += 1
	var props: Dictionary = _nail_props()
	for k: String in props:
		proj.set(k, props[k])
	proj.set("player_node", owner_player())
	if is_instance_valid(target):
		proj.set("target_position", CiviMath.lead_point(proj.global_position, _crowd_point(target)))


func _crowd_point(target: Node2D) -> Vector2:
	if target.get("is_boss") == true or not is_enemy(target) or not is_instance_valid(weapon):
		return target.global_position
	var owner_node: Node2D = owner_player() as Node2D
	if owner_node == null:
		return target.global_position
	var near: Array = enemies_near(owner_node.global_position, float(weapon.get("attack_range")))
	near.shuffle()
	var best: Node2D = target
	var best_score: float = _crowd_score(target, owner_node.global_position)
	var looked: int = 0
	for e: Node2D in near:
		if looked >= CiviMath.CLUSTER_SAMPLES:
			break
		if not bool(weapon.call("_can_target", e)):
			continue
		looked += 1
		var s: float = _crowd_score(e, owner_node.global_position)
		if s > best_score:
			best_score = s
			best = e
	return best.global_position


func _crowd_score(e: Node2D, origin: Vector2) -> float:
	return float(enemies_near(e.global_position, CiviMath.CLUSTER_RADIUS).size()) - e.global_position.distance_to(origin) / 90.0


func look_extra(proj: Node2D, d: Dictionary) -> Dictionary:
	if proj == null or not ("nail_seed" in proj):
		return d
	var props: Dictionary = (d.get("props", {}) as Dictionary).duplicate()
	for k in ["nail_seed", "nail_count", "nail_life", "nail_uses", "nail_slow_dur", "nail_ring"]:
		props[k] = proj.get(k)
	d["props"] = props
	return d


func after_fire(target: Node2D, is_extra: bool) -> void:
	super.after_fire(target, is_extra)
	if is_extra or f("ring_every") <= 0.0 or not is_instance_valid(weapon):
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_ring_msec < int(f("ring_every") * 1000.0):
		return
	_last_ring_msec = now
	rings += 1
	var props: Dictionary = _nail_props()
	props["nail_count"] = n("ring_nails", CiviMath.RING_COUNT)
	props["nail_ring"] = true
	if is_instance_valid(target):
		props["nail_from"] = CiviToss.release_point(weapon.global_position, (target.global_position - weapon.global_position).normalized())
	var from: Vector2 = (owner_player() as Node2D).global_position if owner_player() is Node2D else weapon.global_position
	var proj: Node2D = weapon.call("_spawn_enchant_projectile_now", from, Vector2.RIGHT, wdmg(), [], {"props": props}, {})
	if proj != null:
		proj.set("player_node", owner_player())
