extends Node

const FxHitBlood := preload("res://scripts/fx_hit_blood.gd")


func _stage() -> Dictionary:
	var main := Node2D.new()
	get_tree().root.add_child(main)
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = main
	var enemy := Node2D.new()
	main.add_child(enemy)
	enemy.global_position = Vector2(40, 60)
	return {"main": main, "prev": prev, "enemy": enemy}


func _unstage(st: Dictionary) -> void:
	get_tree().current_scene = st["prev"]
	(st["main"] as Node).free()


func test_weapon_hit_blood_is_hidden() -> void:
	var st: Dictionary = _stage()
	for path in FxHitBlood.DEATH_SCENES:
		var fx: Node2D = (load(path) as PackedScene).instantiate() as Node2D
		(st["main"] as Node).add_child(fx)
		assert(not fx.visible, "silah vuruşundaki kan görünmemeli: %s" % path)
		assert(not fx.is_in_group(FxHitBlood.DEATH_GROUP))
	_unstage(st)


func test_death_blood_visible_and_capped() -> void:
	var st: Dictionary = _stage()
	var enemy: Node2D = st["enemy"]
	FxHitBlood.spawn_death(enemy, Vector2(40, 50))
	if not FxHitBlood.DEATH_ENABLED:
		assert(get_tree().get_node_count_in_group(FxHitBlood.DEATH_GROUP) == 0, "ölüm kanı kapalıyken çıkmamalı")
		_unstage(st)
		return
	var alive: Array[Node] = get_tree().get_nodes_in_group(FxHitBlood.DEATH_GROUP)
	assert(alive.size() == 1)
	var fx: Node2D = alive[0] as Node2D
	assert(fx.visible)
	assert(fx.global_position.is_equal_approx(Vector2(40, 50)))
	for i in range(FxHitBlood.DEATH_MAX_ALIVE + 8):
		FxHitBlood.spawn_death(enemy, Vector2(40, 50))
	assert(get_tree().get_node_count_in_group(FxHitBlood.DEATH_GROUP) == FxHitBlood.DEATH_MAX_ALIVE)
	_unstage(st)
	assert(get_tree().get_node_count_in_group(FxHitBlood.DEATH_GROUP) == 0)


func test_enemy_die_spawns_death_blood() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/enemy.gd")
	var die_at: int = src.find("\nfunc die() -> void:")
	assert(die_at >= 0)
	var body: String = src.substr(die_at, src.find("\nfunc ", die_at + 5) - die_at)
	assert(body.contains("FxHitBloodScript.spawn_death("))
