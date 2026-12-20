extends Node

const EnemyScript := preload("res://scripts/enemy.gd")

var _made: Array[Node] = []


func _cleanup() -> void:
	for n in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()


func _flash_of(e: Node) -> float:
	var target: CanvasItem = e.get("anim_sprite") if e.get("anim_sprite") != null else e.get("frame_sprite")
	var m: ShaderMaterial = target.material as ShaderMaterial
	return float(m.get_shader_parameter("flash_amount")) if m != null else 0.0


func test_dagger_three_parts_each_flash() -> void:
	assert(EnemyScript.HIT_FLASH_MIN_INTERVAL < 0.1, "bıçak parçaları 0,1 sn arayla gelir")
	assert(EnemyScript.HIT_FLASH_DURATION < 0.1, "parlama bir sonraki parçadan önce söner")
	assert(is_equal_approx(EnemyScript.hit_flash_amount(EnemyScript.HIT_FLASH_DURATION), EnemyScript.HIT_FLASH_PEAK))
	assert(EnemyScript.hit_flash_amount(0.0) == 0.0)


func test_yellow_elite_slime_flashes_on_every_part() -> void:
	NetworkManager.is_multiplayer_active = false
	var e: Node2D = (load("res://scenes/creatures/enemy_slime5.tscn") as PackedScene).instantiate()
	add_child(e)
	_made.append(e)
	e.global_position = Vector2(4000.0, 4000.0)
	await get_tree().physics_frame
	e.call("make_elite")
	var flashes: int = 0
	for i in range(3):
		e.set("_last_flash_msec", Time.get_ticks_msec() - 100)
		e.call("take_damage_host", 1.0, false, 0.0)
		if _flash_of(e) >= EnemyScript.HIT_FLASH_PEAK - 0.001:
			flashes += 1
		e.call("_tick_hit_flash", EnemyScript.HIT_FLASH_DURATION)
		assert(_flash_of(e) == 0.0, "parçalar arasında söner")
	assert(flashes == 3, "elit sarı slime 3 parçada 3 kez parlar: %d" % flashes)
	_cleanup()
