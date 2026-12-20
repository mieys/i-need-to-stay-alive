extends Node

## Shaman Q "Yuvarlanan Taş" (kullanıcı 2026-12-19: "yuvarlanan taş olsun ama taşın görüntüsü oyundaki doğal taşlara benzesin"):
## yuvarlanır, ezer, büyür, durduğu yerde totem sayılır, tekrar basınca geri döner; uzak oyuncuda hasarsız kopya aynı yolu izler.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const BoulderScene: PackedScene = preload("res://scenes/shaman_boulder.tscn")
const RemoteScene: PackedScene = preload("res://scenes/remote_player.tscn")
const DT := 0.02

var _spawned: Array = []
var _prev_char_id: int = 1
var _prev_character: int = 1


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var hits: Array = []
	var pushes: Array = []
	var burns: Array = []
	var ls_seen: Array = []
	var owner_player: Node = null

	func take_damage(amount: float, _c: bool = false, _p: float = 0.0, _a: bool = false) -> void:
		hits.append(amount)
		if owner_player:
			ls_seen.append(owner_player.evo_hit_lifesteal)

	func apply_skill_push(d: Vector2, dist: float, _ult: bool = false) -> void:
		pushes.append([d, dist])

	func apply_burn(dmg: float, time: float, _tag: String = "") -> void:
		burns.append([dmg, time])


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = 12
	GameManager.selected_character = 27
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.global_position = Vector2(1000.0, 1000.0)
	p.damage_bonus = 100.0
	p.crit_chance_bonus = -p.ABILITY_BASE_CRIT_CHANCE
	p.facing = "right"
	p.item_shield_max = 10000.0
	p.item_shield_hp = 10000.0
	return p


func _enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	e.global_position = pos
	_spawned.append(e)
	return e


func _cleanup() -> void:
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n in get_tree().get_nodes_in_group("shaman_totems"):
		if is_instance_valid(n):
			n.free()
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _run_until(b: ShamanBoulder, ph: int, limit: float = 8.0) -> float:
	var t: float = 0.0
	while t < limit and is_instance_valid(b) and b.phase != ph:
		b._process(DT)
		t += DT
	return t


func _throw(p: Node) -> ShamanBoulder:
	p._shaman_try_boulder()
	return p._shaman_boulder


func test_roll_crushes_once_then_rests_as_totem() -> void:
	var p: Node = _make_player()
	var on_path: FakeEnemy = _enemy(Vector2(1150.0, 1005.0))
	var off_path: FakeEnemy = _enemy(Vector2(1150.0, 1080.0))
	var b: ShamanBoulder = _throw(p)
	assert(b != null and b.is_in_group("shaman_totems"), "kaya totem grubunda (pasif çalışır)")
	assert(p.skill_state == "cooldown" and is_equal_approx(p._skill_cooldown, 8.0 * (1.0 - p.get_cooldown_reduction())), "bekleme atınca başlar: %s %s" % [p.skill_state, p._skill_cooldown])
	_run_until(b, ShamanBoulder.Phase.REST)
	assert(b.phase == ShamanBoulder.Phase.REST, "kaya durur")
	assert(absf(b.global_position.x - 1340.0) < 1.0 and absf(b.global_position.y - 1000.0) < 1.0, "20 + 320 birim sağa gider: %s" % b.global_position)
	assert(on_path.hits.size() == 1 and is_equal_approx(float(on_path.hits[0]), 150.0), "geçişte bir kez, gücün %%150'si: %s" % str(on_path.hits))
	assert(on_path.pushes.size() == 1 and (on_path.pushes[0][0] as Vector2).y > 0.0, "yaratık bulunduğu yana itilir")
	assert(off_path.hits.is_empty(), "yol dışı etkilenmez")
	assert(b.totem_radius == 260.0, "pasif menzili")
	_cleanup()


func test_second_press_returns_and_crushes_again() -> void:
	var p: Node = _make_player()
	var e: FakeEnemy = _enemy(Vector2(1150.0, 1000.0))
	var b: ShamanBoulder = _throw(p)
	p._shaman_try_boulder()
	assert(b.phase == ShamanBoulder.Phase.RISE, "üst üste basış kayayı hemen geri çağırmaz")
	_run_until(b, ShamanBoulder.Phase.REST)
	p._toggle_opened_msec["skill"] = -100000
	assert(float(p.get_hud_skill_override("skill").get("progress", 0.0)) == 1.0, "ikon geri çağırmaya hazır görünür")
	p._shaman_try_boulder()
	assert(b.phase == ShamanBoulder.Phase.RETURN, "ikinci basış geri çağırır")
	assert(p.get_hud_skill_override("skill").is_empty(), "dönerken ikon beklemeyi gösterir")
	p.global_position = Vector2(1000.0, 1100.0)
	_run_until(b, ShamanBoulder.Phase.DONE)
	assert(b.phase == ShamanBoulder.Phase.DONE and b.global_position.distance_to(p.global_position) <= ShamanBoulder.CATCH_DISTANCE + 1.0, "oyuncunun yeni yerine döner")
	assert(e.hits.size() == 1, "dönüş yolu dışındaki yaratık ikinci kez ezilmez: %d" % e.hits.size())
	var e2: FakeEnemy = _enemy(Vector2(1150.0, 1100.0))
	p.skill_state = "ready"
	var b2: ShamanBoulder = _throw(p)
	_run_until(b2, ShamanBoulder.Phase.REST)
	b2.recall()
	_run_until(b2, ShamanBoulder.Phase.DONE)
	assert(e2.hits.size() == 2, "gidiş + dönüş iki vuruş: %d" % e2.hits.size())
	_cleanup()


func test_growth_and_big_evolution() -> void:
	var p: Node = _make_player()
	for i in 30:
		_enemy(Vector2(1060.0 + i * 8.0, 1000.0))
	var b: ShamanBoulder = _throw(p)
	var d0: float = b.diameter()
	_run_until(b, ShamanBoulder.Phase.REST)
	assert(b.tier == ShamanBoulder.TIER_MAX and is_equal_approx(b.diameter(), d0 * 1.4), "en fazla %%40 büyür: %d" % b.tier)
	var last: FakeEnemy = _spawned[-1]
	assert(is_equal_approx(float(last.hits[0]), 150.0 * 1.4), "hasar da artar: %s" % str(last.hits))
	p.apply_skill_evolution("shaman_q1", true)
	p.skill_state = "ready"
	b.free()
	assert(is_equal_approx(_throw(p).diameter(), d0 * 1.3), "Koca Kaya %%30 büyük")
	_cleanup()


func test_evolutions_burn_lifesteal_cooldown_quake() -> void:
	var p: Node = _make_player()
	var base_cd: float = float(p._skill_timing_for(27)["cooldown"])
	assert(is_equal_approx(base_cd, 8.0), "8 sn")
	for id in ["shaman_q2", "shaman_q3", "shaman_q4"]:
		p.apply_skill_evolution(id, true)
	assert(is_equal_approx(float(p._skill_timing_for(27)["cooldown"]), 6.4), "Çabuk Kaya -%%20")
	var e: FakeEnemy = _enemy(Vector2(1150.0, 1000.0))
	e.owner_player = p
	var near_end: FakeEnemy = _enemy(Vector2(1340.0, 1100.0))
	var b: ShamanBoulder = _throw(p)
	_run_until(b, ShamanBoulder.Phase.REST)
	assert(e.burns.size() == 1 and is_equal_approx(float(e.burns[0][0]), 10.0) and is_equal_approx(float(e.burns[0][1]), 3.0), "Kızgın Taş: %s" % str(e.burns))
	assert(is_equal_approx(float(e.ls_seen[0]), 0.05) and is_equal_approx(p.evo_hit_lifesteal, 0.0), "Ruh Emici yalnız vuruş anında")
	assert(near_end.hits.is_empty(), "final yokken sarsıntı yok")
	p.apply_skill_evolution("shaman_qf", true)
	b.free()
	p.skill_state = "ready"
	var b2: ShamanBoulder = _throw(p)
	_run_until(b2, ShamanBoulder.Phase.REST)
	assert(near_end.hits.size() == 1 and is_equal_approx(float(near_end.hits[0]), 150.0), "Yer Sarsıntısı durduğu yerde: %s" % str(near_end.hits))
	_cleanup()


func test_golem_form_keeps_its_own_q() -> void:
	var p: Node = _make_player()
	var b: ShamanBoulder = _throw(p)
	_run_until(b, ShamanBoulder.Phase.REST)
	p._shaman_golem_active = true
	assert(str(p.get_hud_skill_override("skill").get("icon", "")).contains("sarsici"), "golemde Q ikonu Sarsıcı Darbe")
	p._shaman_golem_active = false
	_cleanup()


func test_remote_copy_follows_without_damage() -> void:
	var p: Node = _make_player()
	var e: FakeEnemy = _enemy(Vector2(1150.0, 1000.0))
	var rp: Node = RemoteScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.global_position = Vector2(1000.0, 1000.0)
	rp.shaman_boulder_event("add", 5, Vector2(1020.0, 1000.0), {"d": Vector2.RIGHT, "l": 320.0, "b": true})
	var c: ShamanBoulder = rp._shaman_boulder_copies[5]
	assert(c._is_network_visual and c.is_in_group("shaman_totems") and c.big, "kopya: görsel, pasif grubunda, boyu doğru")
	rp.shaman_boulder_event("size", 5, Vector2.ZERO, {"t": 3})
	assert(c.tier == 3, "büyüme kopyaya gider")
	_run_until(c, ShamanBoulder.Phase.REST)
	assert(absf(c.global_position.x - 1340.0) < 1.0, "aynı yerde durur: %s" % c.global_position)
	rp.shaman_boulder_event("return", 5, Vector2(1340.0, 1000.0), {"t": 3})
	assert(c.phase == ShamanBoulder.Phase.RETURN, "geri dönüş kopyaya gider")
	for i in 10:
		c._process(DT)
	rp.shaman_boulder_event("gone", 5, Vector2(1010.0, 1000.0), {})
	assert(not rp._shaman_boulder_copies.has(5) and c.phase == ShamanBoulder.Phase.DONE, "kaya kalkınca kopya da kalkar")
	assert(e.hits.is_empty(), "kopya hasar vermez")
	assert(NetworkManager.RELIABLE_PLAYER_VFX.has("shaman_kaya"), "olaylar güvenilir kanaldan")
	assert(p != null)
	_cleanup()


func test_sheet_cells_cover_all_sizes_and_directions() -> void:
	var img: Image = (load("res://assets/shaman/kaya/kaya_sheet.png") as Texture2D).get_image()
	for si in ShamanBoulder.SIZES.size():
		for o in 8:
			var cell: Vector2i = ShamanBoulder.roll_cell(Vector2.from_angle(o * PI / 4.0), 1.3)
			var r: Rect2 = ShamanBoulder.sheet_rect(si, cell)
			assert(Rect2(Vector2.ZERO, img.get_size()).encloses(r), "hücre atlasta: %s" % r)
			var used: Rect2i = img.get_region(Rect2i(r)).get_used_rect()
			assert(absi(used.size.x - ShamanBoulder.SIZES[si]) <= 4, "boy %d: %s" % [ShamanBoulder.SIZES[si], used.size])
	var a: Vector2i = ShamanBoulder.roll_cell(Vector2.RIGHT, 0.5)
	var b: Vector2i = ShamanBoulder.roll_cell(Vector2.LEFT, 0.5)
	assert(a.y == b.y and (a.x + b.x) % ShamanBoulder.FRAMES == 0, "ters yön kareleri tersten oynar")


func test_old_attack_totem_is_not_wired() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/player.gd")
	assert(not src.contains("totem_attack.tscn") and src.contains("27: _skill_shaman_boulder()"), "Q artık kaya")
