extends Node

const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_rat1.tscn")
const ElementReactions := preload("res://scripts/element_reactions.gd")

const AP := 300.0
const BASE_DPS := 6.0

var _made: Array[Node] = []


func _ensure_scene() -> void:
	NetworkManager.is_multiplayer_active = false
	if get_tree().current_scene == null:
		get_tree().current_scene = self


func _new_enemy() -> Node:
	var e: Node = EnemyScene.instantiate()
	add_child(e)
	_made.append(e)
	e._reaction_ap = AP
	return e


func _clouds() -> Array:
	var out: Array = []
	for c in get_tree().current_scene.get_children():
		if str(c.get("kind")) == "poison_cloud" and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _cleanup() -> void:
	for c in _clouds():
		c.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()


func _poison(e: Node, dps: float, cap: float, stacks: int) -> void:
	e.apply_element_host("poison", {"dps": dps, "cap": cap, "dur": 10.0, "stacks": stacks, "quiet": true}, 0)


func _max_dps(e: Node) -> float:
	var m: float = 0.0
	for d in e._poison_stack_dps:
		m = maxf(m, d)
	return m


func _react(e: Node, power: float) -> Node:
	for c in _clouds():
		c.free()
	e._reaction_cd.clear()
	e._reaction_power = power
	ElementReactions.trigger(e, "yanma+zehir")
	var made: Array = _clouds()
	assert(made.size() == 1, "tepkime tek bulut çıkarmalı: %d" % made.size())
	return made[0]


func _cloud_hits(cloud: Node, e: Node, times: int) -> void:
	for i in times:
		for s in e._poison_stack_time.size():
			e._poison_stack_time[s] -= 0.1
		cloud._elem(e, "poison", {"dps": float(cloud.p["dps"]), "cap": float(cloud.p.get("cap", Enemy.POISON_CHAIN_CAP)),
			"dur": 6.0, "stacks": 1, "quiet": true})


func test_reaction_cloud_does_not_feed_on_itself() -> void:
	_ensure_scene()
	var e: Node = _new_enemy()
	_poison(e, BASE_DPS, 20.0, 20)
	for round_i in 8:
		var cloud: Node = _react(e, 0.5)
		_cloud_hits(cloud, e, 60)
	var top: float = _max_dps(e)
	var count: int = e._poison_stack_dps.size()
	_cleanup()
	assert(is_equal_approx(top, BASE_DPS), "8 tepkime sonunda yığın hasarı büyümemeli: %.1f (başlangıç %.1f)" % [top, BASE_DPS])
	assert(count <= int(ElementReactions.POISON_CLOUD_CAP), "bulut normal yığın sınırını aşmamalı: %d" % count)


func test_reaction_power_lengthens_the_cloud() -> void:
	_ensure_scene()
	var e: Node = _new_enemy()
	_poison(e, BASE_DPS, 20.0, 5)
	var plain: float = float(_react(e, 0.0).p["duration"])
	var strong: float = float(_react(e, 0.5).p["duration"])
	_cleanup()
	assert(is_equal_approx(plain, 3.0) and is_equal_approx(strong, 4.5), "süre 3,0 -> 4,5: %.2f %.2f" % [plain, strong])


func test_cloud_dps_has_a_ceiling_when_stacks_were_inflated_elsewhere() -> void:
	_ensure_scene()
	var e: Node = _new_enemy()
	_poison(e, 5000.0, 20.0, 20)
	var dps: float = float(_react(e, 0.5).p["dps"])
	_cleanup()
	assert(is_equal_approx(dps, AP * ElementReactions.POISON_CLOUD_DPS_CEIL), "bulut tavanı: %.1f" % dps)


func test_cloud_dps_keeps_the_floor_for_weak_poison() -> void:
	_ensure_scene()
	var e: Node = _new_enemy()
	_poison(e, 0.5, 20.0, 3)
	var dps: float = float(_react(e, 0.0).p["dps"])
	_cleanup()
	assert(is_equal_approx(dps, AP * 0.02), "taban SG'nin %%2'si: %.2f" % dps)
