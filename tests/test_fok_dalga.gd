extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const SimplePetScript := preload("res://scripts/simple_pet.gd")
const FokDalga := preload("res://scripts/fok_dalga.gd")
const WaveFx := preload("res://scripts/fok_dalga_fx.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageStatsScript := preload("res://scripts/damage_stats.gd")

var _nodes: Array = []


class FakeOwner extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var damage_bonus: float = 100.0


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var is_elite: bool = false
	var _body_radius: float = 10.0
	var hits: int = 0
	var taken: float = 0.0
	var area: bool = false
	var push_dir: Vector2 = Vector2.ZERO
	var push_len: float = 0.0

	func take_damage(amount: float, _crit: bool = false, _pen: float = 0.0, is_area: bool = false) -> void:
		hits += 1
		taken += amount
		area = is_area

	func apply_skill_push(dir: Vector2, distance: float, _ult: bool = false) -> void:
		push_dir = dir
		push_len = distance


func _end() -> void:
	for n in _nodes + get_tree().get_nodes_in_group("fok_dalga"):
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()


func _owner(at: Vector2) -> FakeOwner:
	var o := FakeOwner.new()
	add_child(o)
	_nodes.append(o)
	o.global_position = at
	return o


func _enemy(at: Vector2, boss: bool = false) -> FakeEnemy:
	var e := FakeEnemy.new()
	add_child(e)
	_nodes.append(e)
	e.add_to_group("enemies")
	e.is_boss = boss
	e.global_position = at
	return e


func _pet(o: Node2D) -> Node2D:
	var pet: Node2D = SimplePetScript.new()
	o.add_child(pet)
	pet.setup(o, "fok", false)
	return pet


func test_numbers_and_clips() -> void:
	assert(is_equal_approx(float(PetCatalog.stats("fok")["all_damage_percent"]), 0.05), "+%5 hasar")
	assert(PetCatalog.FOK_WAVE_EVERY == 15.0 and PetCatalog.FOK_WAVE_RATIO == 0.6, "15 sn, %60")
	assert(PetCatalog.description("fok").contains("15 saniye") and PetCatalog.description("fok").contains("%60"), "metin sayıları")
	assert(DamageStatsScript.PET_SOURCES["fok"] == [FokDalga.SRC], "sayaç kaynağı")
	var sf: SpriteFrames = PetCatalog.frames("fok")
	for c in ["coil_", "rise_", "rear_", "slam_"]:
		for d in ["down", "left", "right", "up"]:
			assert(sf.has_animation(StringName(c + d)), c + d)


func test_all_damage_percent_multiplies_every_hit() -> void:
	var saved: String = GameManager.selected_pet
	GameManager.selected_pet = "fok"
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(is_equal_approx(p.all_damage_percent, 0.05), "pasif uygulandı: %f" % p.all_damage_percent)
	var with_pet: float = float(p.meta_tree_hit(100.0, false)[0])
	p.all_damage_percent = 0.0
	assert(is_equal_approx(with_pet, float(p.meta_tree_hit(100.0, false)[0]) * 1.05), "her vuruş x1,05: %f" % with_pet)
	GameManager.selected_pet = saved
	p.queue_free()


func test_picks_crowd_and_wave_hits_each_once() -> void:
	var o := _owner(Vector2(41000, 30000))
	var pet: Node2D = _pet(o)
	pet.global_position = o.global_position
	var act: RefCounted = pet.act
	assert(act != null, "fok davranışı kurulmalı")
	var crowd: Array = []
	for i in 5:
		crowd.append(_enemy(o.global_position + Vector2(-60.0 - 14.0 * i, 6.0 * (i % 3 - 1))))
	var boss: FakeEnemy = _enemy(o.global_position + Vector2(-100, 4), true)
	var alone: FakeEnemy = _enemy(o.global_position + Vector2(80, 0))
	var far: FakeEnemy = _enemy(o.global_position + Vector2(-WaveFx.REACH - 60.0, 0))
	var best: Dictionary = FokDalga.pick_direction(get_tree(), pet.global_position)
	assert(int(best["dir"]) == 4, "kalabalık solda: %s" % str(best))
	var before: float = float((BalanceLogScript.util_snapshot().get(FokDalga.SRC, {}) as Dictionary).get("push", 0.0))
	act.timer = 0.0
	assert(act.drive(0.016), "dalga sırasında hareketi davranış yönetir")
	assert(is_equal_approx(act.timer, PetCatalog.FOK_WAVE_EVERY), "15 sn bekleme")
	for i in 3:
		pet._process(0.09)
	assert(String(pet.current_clip()) == "rear_left", "doğrulur: %s" % pet.current_clip())
	var none_yet: int = crowd[0].hits
	for i in 200:
		pet._process(1.0 / 60.0)
		for w in get_tree().get_nodes_in_group("fok_dalga"):
			w._process(1.0 / 60.0)
	assert(none_yet == 0, "yere çakmadan vurmaz")
	for e: FakeEnemy in crowd:
		assert(e.hits == 1 and is_equal_approx(e.taken, 60.0) and e.area, "her yaratık bir kez %%60: %d / %f" % [e.hits, e.taken])
		assert(e.push_dir.x < -0.99 and is_equal_approx(e.push_len, PetCatalog.FOK_WAVE_PUSH), "dalga yönünde itilir")
	assert(boss.hits == 1 and boss.push_len == 0.0, "boss hasar alır, itilmez")
	assert(alone.hits == 0 and far.hits == 0, "dalganın dışındakiler etkilenmez")
	assert(act.pushed == 5, "sayaç 5: %d" % act.pushed)
	var after: float = float((BalanceLogScript.util_snapshot().get(FokDalga.SRC, {}) as Dictionary).get("push", 0.0))
	assert(is_equal_approx(after - before, 5.0), "BU OYUNDA itilen yaratık")
	assert(act.state_t < 0.0 and pet.clip == "", "hareket biter, normal animasyona döner")
	_end()


func test_waits_for_crowd_but_not_forever() -> void:
	var o := _owner(Vector2(43000, 30000))
	var pet: Node2D = _pet(o)
	pet.global_position = o.global_position
	_enemy(o.global_position + Vector2(50, 0))
	pet.act.timer = 0.0
	assert(not pet.act.drive(0.016), "tek yaratık için hemen harcamaz")
	var casted: bool = false
	var waited: float = 0.0
	while waited < 8.0 and not casted:
		casted = pet.act.drive(0.1)
		waited += 0.1
	assert(casted and waited > 2.0, "bir süre bekleyip yine atar: %f" % waited)
	_end()


func test_no_enemy_no_wave() -> void:
	var o := _owner(Vector2(45000, 30000))
	var pet: Node2D = _pet(o)
	pet.act.timer = 0.0
	for i in 100:
		assert(not pet.act.drive(0.1), "boşa dalga atmaz")
	_end()


func test_remote_puppet_shows_wave_without_damage() -> void:
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	_nodes.append(rp)
	rp.global_position = Vector2(47000, 30000)
	var e: FakeEnemy = _enemy(rp.global_position + Vector2(60, 0))
	rp.simple_pet_act("fok", FokDalga.ACT_WAVE, rp.global_position, float(0 * 1000 + 192))
	var sp: Node2D = rp.get_node_or_null(SimplePetScript.NODE_NAME)
	assert(sp != null and sp.is_puppet and sp.act.state_t >= 0.0, "olay kuklayı kurar ve dalgayı başlatır")
	for i in 40:
		sp._process(1.0 / 60.0)
	var waves: Array = get_tree().get_nodes_in_group("fok_dalga").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	assert(waves.size() == 1 and waves[0].dir_index == 0 and is_equal_approx(waves[0].reach, 192.0), "dalga uzak oyuncuda da görünür")
	for i in 80:
		sp._process(1.0 / 60.0)
		waves[0]._process(1.0 / 60.0)
	assert(e.hits == 0 and e.push_len == 0.0, "kukla hasar vermez")
	_end()


func test_wave_fades_at_wall() -> void:
	var w: Node2D = WaveFx.spawn(get_tree(), Vector2(49000, 30000), 3, 70.0)
	assert(w != null, "sahne var")
	for i in 60:
		w._process(1.0 / 60.0)
	assert(is_equal_approx(w.head(), 70.0) and not w._wave.visible, "engelde durup söner")
	_end()
