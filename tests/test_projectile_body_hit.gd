extends Node

const EnemyScript := preload("res://scripts/enemy.gd")
const ShotTable := preload("res://scripts/enemy_shot_table.gd")

var _made: Array[Node] = []


func _cleanup() -> void:
	for n in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()


func test_table_covers_creatures() -> void:
	assert(ShotTable.HALF_PX.size() > 50)
	for k in ShotTable.HALF_PX.keys():
		assert(float(ShotTable.HALF_PX[k]) > 0.0, k)


func test_shot_misses_outside_visible_body() -> void:
	NetworkManager.is_multiplayer_active = false
	var e: Node2D = (load("res://scenes/creatures/enemy_zombie2.tscn") as PackedScene).instantiate()
	add_child(e)
	_made.append(e)
	e.global_position = Vector2(4000.0, 4000.0)
	var p: Node2D = (load("res://scenes/tabanca_projectile.tscn") as PackedScene).instantiate()
	add_child(p)
	_made.append(p)
	p.global_position = Vector2(0.0, 0.0)
	await get_tree().physics_frame
	var shot_r: float = float(e.call("get_shot_radius"))
	var body_r: float = float(e.get("_body_radius"))
	assert(shot_r > 0.0 and shot_r < body_r, "zombi gövdesi çarpışmadan dar: %s / %s" % [shot_r, body_r])
	var feet: Vector2 = e.global_position
	var proj_r: float = preload("res://scripts/enemy_world/enemy_world_hits.gd").shape_radius(p)
	var gap: float = shot_r + proj_r + 2.0
	assert(gap < body_r + proj_r, "eski yarıçap bu atışı sayardı")
	var top: Vector2 = feet + Vector2(gap, -120.0)
	var bottom: Vector2 = feet + Vector2(gap, 40.0)
	assert(not bool(p.call("_shot_hits", e, top, bottom)), "görünen gövdenin yanından geçen atış isabet değil")
	assert(bool(p.call("_shot_hits", e, feet + Vector2(0.0, -120.0), feet + Vector2(0.0, 40.0))), "gövdeden geçen atış isabet")
	assert(bool(p.call("_shot_hits", e, top - Vector2(gap - shot_r * 0.5, 0.0), bottom - Vector2(gap - shot_r * 0.5, 0.0))), "gövde kenarı isabet")
	_cleanup()


func test_flash_is_strong_and_short() -> void:
	assert(is_equal_approx(EnemyScript.HIT_FLASH_PEAK, 1.0))
	assert(is_equal_approx(EnemyScript.hit_flash_amount(EnemyScript.HIT_FLASH_DURATION * 0.3), EnemyScript.HIT_FLASH_PEAK), "sürenin çoğunda tam parlak")
