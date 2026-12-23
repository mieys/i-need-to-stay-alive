extends Node


const PlayerScene := preload("res://scenes/player.tscn")
const RemoteScene := preload("res://scenes/remote_player.tscn")

var _made: Array = []


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var hits: Array = []
	var slow: float = 0.0
	func take_damage(amount: float, _crit: bool = false, _kb: float = 0.0, _skill: bool = false) -> void:
		hits.append(amount)
	func apply_slow(percent: float, _duration: float, _boss: bool = false) -> void:
		slow = percent


func _player() -> Node:
	GameManager.selected_char_id = 9
	GameManager.selected_character = 18
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_made.append(p)
	p.global_position = Vector2(4000, 4000)
	p.set_physics_process(false)
	p.damage_bonus = 10.0
	p.facing = "right"
	return p


func _enemy(at: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	add_child(e)
	e.add_to_group("enemies")
	e.global_position = at
	_made.append(e)
	return e


func _ships() -> Array:
	return get_tree().current_scene.get_children().filter(func(c: Node) -> bool: return c is KorsanGhostShip and not c.is_queued_for_deletion())


func _blasts() -> Array:
	return get_tree().current_scene.get_children().filter(func(c: Node) -> bool: return c.scene_file_path.ends_with("fx_korsan_gemi_patlama.tscn") and not c.is_queued_for_deletion())


func _sail(ship: KorsanGhostShip) -> void:
	for i in 200:
		if not is_instance_valid(ship) or ship._done:
			return
		ship._process(0.02)


func _end() -> void:
	for n: Variant in _made + _ships() + _blasts():
		if is_instance_valid(n):
			(n as Node).free()
	_made.clear()


func test_crowd_choice_waits_for_the_densest_point() -> void:
	var pts := PackedVector2Array([Vector2(130, 0)])
	for i in 8:
		pts.append(Vector2(420.0 + 5.0 * i, 10.0))
	assert(not KorsanGhostShip.should_blow(pts, 130.0, 100.0), "ileride daha kalabalık grup var, tek yaratıkta patlamaz")
	assert(not KorsanGhostShip.should_blow(pts, 20.0, 100.0), "kalkar kalkmaz patlamaz")
	assert(KorsanGhostShip.should_blow(pts, 437.0, 100.0), "grubun ortasında patlar")
	assert(not KorsanGhostShip.should_blow(PackedVector2Array(), 300.0, 100.0), "boşlukta patlamaz, yolun sonuna gider")


func test_ship_sails_to_the_crowd_and_hits_everyone_once() -> void:
	var p: Node = _player()
	var crowd: Array = []
	for i in 6:
		crowd.append(_enemy(p.global_position + Vector2(400.0 + 12.0 * i, 20.0 * (i % 3 - 1))))
	var behind: FakeEnemy = _enemy(p.global_position + Vector2(-300, 0))
	p._skill_korsan_ghost_ship()
	assert(_ships().size() == 1, "tek gemi")
	_sail(_ships()[0])
	assert(_blasts().size() == 1, "bir patlama")
	var at: Vector2 = _blasts()[0].global_position
	assert(absf(at.x - p.global_position.x - 430.0) < 70.0, "patlama kalabalığın üstünde: %s" % str(at - p.global_position))
	await get_tree().create_timer(0.5).timeout
	for e: FakeEnemy in crowd:
		assert(e.hits.size() == 1 and is_equal_approx(float(e.hits[0]), 150.0), "herkes bir kez gücün %%1500'ü: %s" % str(e.hits))
	assert(behind.hits.is_empty(), "arkadaki alan dışında")
	assert(is_equal_approx(crowd[0].slow, 0.0), "evrimsiz yavaşlatma yok")
	_end()


func test_facing_sets_the_course() -> void:
	var p: Node = _player()
	for f: Array in [["up", Vector2.UP], ["down", Vector2.DOWN], ["left", Vector2.LEFT], ["right", Vector2.RIGHT]]:
		p.facing = f[0]
		p._skill_korsan_ghost_ship()
		var ship: KorsanGhostShip = _ships()[0]
		assert(ship.dir.is_equal_approx(f[1]), "%s yönü: %s" % [f[0], str(ship.dir)])
		var row: int = ship._sprite.frame / KorsanGhostShip.FRAMES
		assert(ship.is_vertical() == (f[0] in ["up", "down"]) and row == (1 if f[0] == "down" else 0), "%s giderken doğru yüz" % f[0])
		_sail(ship)
		assert(is_equal_approx(ship._travel, KorsanGhostShip.RANGE), "yaratık yoksa yolun sonunda patlar")
		ship.free()
	_end()


func test_evolutions_widen_slow_and_add_two_ships() -> void:
	var p: Node = _player()
	var base: float = p._korsan_ship_radius()
	for id: String in ["korsan_r1", "korsan_r2", "korsan_rf"]:
		p.apply_skill_evolution(id, true)
	assert(is_equal_approx(p._korsan_ship_radius(), base * 1.3), "Dolu Ambar")
	var e: FakeEnemy = _enemy(p.global_position + Vector2(300, 0))
	p._skill_korsan_ghost_ship()
	assert(_ships().size() == 3, "Hayalet Filo: 3 gemi")
	for s: KorsanGhostShip in _ships():
		_sail(s)
	await get_tree().create_timer(0.6).timeout
	assert(e.hits.any(func(h: float) -> bool: return is_equal_approx(h, 150.0)), "ana gemi tam hasar: %s" % str(e.hits))
	assert(e.hits.filter(func(h: float) -> bool: return is_equal_approx(h, 75.0)).size() == 2, "yan gemiler yarım hasar: %s" % str(e.hits))
	assert(is_equal_approx(e.slow, 0.5), "Ruh Dalgası")
	_end()


func test_remote_copy_sails_and_only_shows_the_blast() -> void:
	NetworkManager.is_multiplayer_active = false
	var r: Node = RemoteScene.instantiate()
	add_child(r)
	_made.append(r)
	r.setup(77, 9, "x")
	var e: FakeEnemy = _enemy(Vector2(2300, 2000))
	r.korsan_ship_event("go", 1, Vector2(2000, 2000), {"d": Vector2.RIGHT})
	r.korsan_ship_event("go", 1, Vector2(2000, 2000), {"d": Vector2.RIGHT})
	assert(_ships().size() == 1 and _ships()[0].network_visual, "tek kopya gemi")
	for i in 60:
		_ships()[0]._process(0.02)
	assert(_blasts().is_empty(), "kopya kendi kendine patlamaz")
	r.korsan_ship_event("boom", 1, Vector2(2310, 2000), {"r": 312.0})
	assert(_blasts().size() == 1 and is_equal_approx(_blasts()[0].blast_radius, 312.0), "patlama gerçek yarıçapla")
	assert(e.hits.is_empty(), "kopya hasar vermez")
	_end()
