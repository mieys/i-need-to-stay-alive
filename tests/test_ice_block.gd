extends Node

const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const EnemyWorldBridgeScript: GDScript = preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const DT := 1.0 / 30.0
const SCALE := 0.7

var _spawned: Array[Node] = []


func _cleanup() -> void:
	for node: Node in _spawned:
		if is_instance_valid(node):
			node.free()
	_spawned.clear()


func _make_target(pos: Vector2) -> Node2D:
	var target := Node2D.new()
	target.add_to_group("player")
	add_child(target)
	target.global_position = pos
	_spawned.append(target)
	return target


func _make_enemy(pos: Vector2) -> Node2D:
	var enemy: Node2D = EnemyScene.instantiate()
	add_child(enemy)
	enemy.global_position = pos
	enemy.speed = 90.0
	_spawned.append(enemy)
	return enemy


func _run(mode: String) -> Dictionary:
	var target: Node2D = _make_target(Vector2(400.0, 0.0))
	var blocker: Node2D = _make_enemy(Vector2(200.0, 0.0))
	blocker.speed = 0.0
	var chaser: Node2D = _make_enemy(Vector2(0.0, 0.0))
	await get_tree().physics_frame
	var b: Node = EnemyWorldBridgeScript._instance
	assert(b != null and int(chaser.get("_ew_slot")) >= 0, "köprü hazır, yaratık C++ EnemyWorld'e kayıtlı olmalı")
	b.set_physics_process(false)
	match mode:
		"freeze":
			blocker.call("apply_element", "freeze", {"dur": 30.0})
		"stun":
			blocker.call("apply_element", "stun", {"dur": 30.0})
	blocker.global_position = Vector2(200.0, 0.0)
	var min_d: float = INF
	var reached: bool = false
	for i in range(int(8.0 / DT)):
		b._physics_process(DT)
		min_d = minf(min_d, chaser.global_position.distance_to(blocker.global_position))
		if chaser.global_position.distance_to(target.global_position) <= 80.0:
			reached = true
			break
	b.set_physics_process(true)
	var need: float = (float(chaser.get("_body_radius")) + float(blocker.get("_body_radius"))) * SCALE
	return {"min_d": min_d, "need": need, "reached": reached, "frozen": bool(blocker.get("is_frozen")), "blocker_pos": blocker.global_position}


func test_other_enemies_walk_through_a_frozen_enemy() -> void:
	var r: Dictionary = await _run("freeze")
	assert(bool(r["frozen"]), "donma uygulandı")
	assert(float(r["min_d"]) < float(r["need"]) - 1.5, "donmuş yaratık sert engel değil: en yakın %.1f, eşik %.1f" % [float(r["min_d"]), float(r["need"])])
	assert(bool(r["reached"]), "chaser hedefe varır")
	assert((r["blocker_pos"] as Vector2).distance_to(Vector2(200.0, 0.0)) < 0.5, "donmuş yaratık itilmez, yerinde kalır")
	_cleanup()


func test_frozen_enemy_not_moved_by_crowd() -> void:
	var target: Node2D = _make_target(Vector2(400.0, 0.0))
	var blocker: Node2D = _make_enemy(Vector2(200.0, 0.0))
	blocker.speed = 0.0
	for k in range(16):
		var a: float = TAU * float(k) / 16.0
		_make_enemy(Vector2(200.0, 0.0) + Vector2(cos(a), sin(a)) * (60.0 + 10.0 * float(k % 3)))
	await get_tree().physics_frame
	var b: Node = EnemyWorldBridgeScript._instance
	b.set_physics_process(false)
	blocker.call("apply_element", "freeze", {"dur": 30.0})
	blocker.global_position = Vector2(200.0, 0.0)
	var max_drift: float = 0.0
	for i in range(int(6.0 / DT)):
		b._physics_process(DT)
		max_drift = maxf(max_drift, blocker.global_position.distance_to(Vector2(200.0, 0.0)))
	b.set_physics_process(true)
	assert(bool(blocker.get("is_frozen")), "donma uygulandı")
	assert(max_drift < 0.5, "kalabalık donmuş yaratığı itemez: en çok %.2f px kaydı" % max_drift)
	_cleanup()


func test_stunned_enemy_does_not_block() -> void:
	var r: Dictionary = await _run("stun")
	assert(float(r["min_d"]) < float(r["need"]) - 1.5, "sersemletilmiş yaratık sert engel değil: en yakın %.1f, eşik %.1f" % [float(r["min_d"]), float(r["need"])])
	_cleanup()


func test_unfrozen_enemy_does_not_block() -> void:
	var r: Dictionary = await _run("none")
	assert(float(r["min_d"]) < float(r["need"]) - 1.5, "donmamış yaratık sert engel değil: en yakın %.1f, eşik %.1f" % [float(r["min_d"]), float(r["need"])])
	_cleanup()
