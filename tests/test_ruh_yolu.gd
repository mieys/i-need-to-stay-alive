extends Node

const MU: GDScript = preload("res://scripts/meta_upgrades.gd")
const MP: GDScript = preload("res://scripts/meta_progress.gd")
const ScreenScript: GDScript = preload("res://scripts/ruh_yolu_screen.gd")
const L: GDScript = preload("res://scripts/localization.gd")

var _tmp: String = ""
var _prev_shield: String = ""
var _finished: int = 0
var _opened: Array = []


func _begin(level: int) -> void:
	_tmp = "user://test_ruh_yolu_%d.cfg" % Time.get_ticks_usec()
	MP.set_path_override(_tmp)
	MP.set_unlock_all(true)
	_prev_shield = GameManager.shield_enchant
	MU.set_path_mode(true)
	var data: Dictionary = MP.load_all()
	data["mastery_xp"] = MU.xp_for_level(level)
	MP.commit(data)
	MU.set_view_char(1)


func _end() -> void:
	GameManager.shield_enchant = _prev_shield
	NetworkManager._soul_path_reset()
	NetworkManager.lobby_players = {}
	NetworkManager.is_multiplayer_active = false
	NetworkManager.is_host = false
	NetworkManager._host_peer = 0
	if NetworkManager.soul_path_finished.is_connected(_on_finished):
		NetworkManager.soul_path_finished.disconnect(_on_finished)
	if NetworkManager.soul_path_changed.is_connected(_on_changed):
		NetworkManager.soul_path_changed.disconnect(_on_changed)
	MU.set_view_char(0)
	MP.set_unlock_all(false)
	if _tmp != "" and FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	MP.set_path_override("")


func _pick(row: int, id: String) -> bool:
	for r in row:
		if MU.path_pick(r) == "":
			assert(MU.set_path_pick(r, str(MU.PATH_ROWS[r]["nodes"][0])))
	return MU.set_path_pick(row, id)


func _on_finished() -> void:
	_finished += 1


func _on_changed(open: bool) -> void:
	_opened.append(open)


func _room(host: bool) -> void:
	NetworkManager._soul_path_reset()
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = host
	NetworkManager._host_peer = 1
	NetworkManager.lobby_players = {1: {"name": "A", "char_id": 1, "is_ready": true}, 77: {"name": "B", "char_id": 5, "is_ready": true}}
	_finished = 0
	_opened.clear()
	if not NetworkManager.soul_path_finished.is_connected(_on_finished):
		NetworkManager.soul_path_finished.connect(_on_finished)
	if not NetworkManager.soul_path_changed.is_connected(_on_changed):
		NetworkManager.soul_path_changed.connect(_on_changed)


func test_rows_are_sane() -> void:
	assert(MU.PATH_ROWS.size() == 10)
	var seen: Dictionary = {}
	for r: Dictionary in MU.PATH_ROWS:
		assert((r["nodes"] as Array).size() == 3)
		for id: String in r["nodes"]:
			assert(not seen.has(id) and not MU.node(id).is_empty(), id)
			seen[id] = true
			var t: String = MU.path_text(id)
			assert(t != "" and not t.contains("%s"), "%s: %s" % [id, t])


func test_mastery_opens_rows_and_one_pick_per_row() -> void:
	_begin(9)
	assert(MU.path_open_count() == 2 and MU.path_next_level() == 12)
	var a: String = MU.PATH_ROWS[0]["nodes"][0]
	var b: String = MU.PATH_ROWS[0]["nodes"][1]
	assert(MU.set_path_pick(0, a) and MU.rank(a) == MU.max_rank(a))
	assert(MU.set_path_pick(0, b) and MU.rank(a) == 0 and MU.rank(b) == MU.max_rank(b))
	assert(not MU.set_path_pick(2, MU.PATH_ROWS[2]["nodes"][0]), "kilitli sıra")
	assert(not MU.set_path_pick(1, a), "başka sıranın kartı")
	assert(MU.path_empty_count() == 1)
	MP.set_path_override(_tmp)
	assert(MU.path_pick(0) == b, "kayıttan okunur")
	MU.set_view_char(5)
	assert(MU.path_pick(0) == "", "her karakterin yolu ayrı")
	assert(not MU.set_path_pick(1, MU.PATH_ROWS[1]["nodes"][0]), "önceki sıra boşken seçilemez")
	_end()


func test_rows_must_be_picked_in_order() -> void:
	_begin(40)
	var first: String = MU.PATH_ROWS[0]["nodes"][0]
	var second: String = MU.PATH_ROWS[1]["nodes"][0]
	assert(MU.path_clean({0: first, 2: MU.PATH_ROWS[2]["nodes"][0]}, MU.xp_for_level(40)) == {0: first}, "boşluktan sonrası sayılmaz")
	var s: CanvasLayer = ScreenScript.new()
	s.char_id = 1
	add_child(s)
	assert(s._cards[0].opened and not s._cards[3].opened)
	s._cards[3].pressed.emit()
	assert(MU.path_pick(1) == "")
	s._cards[0].pressed.emit()
	assert(s._cards[3].opened and not s._cards[6].opened)
	s._cards[3].pressed.emit()
	assert(MU.path_pick(0) == first and MU.path_pick(1) == second)
	assert(MU.set_path_pick(0, "") and MU.path_pick(1) == "", "alttaki silinince üstü de düşer")
	s.free()
	_end()


func test_shown_numbers_are_the_real_effects() -> void:
	_begin(40)
	assert(_pick(9, "c6b"))
	assert(is_equal_approx(MU.fx_if("dev", "hp"), 0.2) and is_equal_approx(MU.fx_if("dev", "speed"), 0.08))
	for r in MU.PATH_ROWS.size():
		for id: String in MU.PATH_ROWS[r]["nodes"]:
			assert(MU.set_path_pick(r, id) or MU.path_pick(r) == id)
			var n: Dictionary = MU.node(id)
			var fx: String = str(n.get("fx", ""))
			if fx == "":
				continue
			assert(is_equal_approx(MU.fx_mult(fx), 1.0) and MU.PATH_TEXT.has(id), id)
	_end()


func test_user_edits_2026_12_23() -> void:
	_begin(40)
	assert(_pick(5, "t2b") and is_equal_approx(MU.bonus("discount"), 0.15))
	assert(MU.path_text("t2b").contains("15") and MU.path_text("t5").contains("25"))
	assert(MU.set_path_pick(5, "t5") and is_equal_approx(MU.fx_if("yoldas_bagi", "cdr"), 0.25))
	assert(MU.set_path_pick(2, "c3"))
	var p: CharacterBody2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	add_child(p)
	p.set_physics_process(false)
	p.set_process(false)
	assert(is_equal_approx(p.pet_cd_rate() * 0.75, 1.0) and is_equal_approx(p._spirit_cd_rate() * 0.75, 1.0))
	assert(is_equal_approx(load("res://scripts/pet_catalog.gd").cd_rate(p) * 0.75, 1.0) and is_equal_approx(load("res://scripts/pet_catalog.gd").cd_rate(null), 1.0))
	p.max_health = 200.0
	p.health = 150.0
	p._meta_breath_on_hit()
	assert(p._meta_breath_heals.is_empty(), "can yarının üstünde")
	p.health = 50.0
	var base_rate: float = p.get_health_regen_per_sec()
	p._meta_breath_on_hit()
	p._meta_breath_on_hit()
	assert(p._meta_breath_heals.size() == 2, "her vuruş ayrı işler")
	assert(is_equal_approx(p.get_health_regen_per_sec(), base_rate + 2.0 * 150.0 * 0.04 / 8.0), "gösterge İkinci Nefes'i de sayar")
	var sum: float = 0.0
	for i in 81:
		sum += p._meta_breath_step(0.1)
	assert(absf(sum - 2.0 * 150.0 * 0.04) < 0.01 and p._meta_breath_heals.is_empty(), "8 sn toplamı: %f" % sum)
	assert(is_equal_approx(p.get_health_regen_per_sec(), base_rate), "süre bitince gösterge eski değerine döner")
	p.free()
	_end()


func test_agir_zirh_caps_one_hit_and_cuts_regen() -> void:
	_begin(40)
	var PS: PackedScene = load("res://scenes/player.tscn")
	for on: bool in [false, true]:
		assert(_pick(8, "c6a" if on else "k6b"))
		var p: CharacterBody2D = PS.instantiate()
		add_child(p)
		p.set_physics_process(false)
		p.set_process(false)
		p.max_health = 200.0
		p.health = 200.0
		p.item_shield_hp = 0.0
		p.heal_regen_card_bonus = 10.0
		p.item_health_regen = 0.0
		var hit: float = p._meta_hit_cap(90.0)
		var small: float = p._meta_hit_cap(12.0)
		var regen: float = p._stat_regen_amount()
		var early: bool = p._skip_early_softening
		p._skip_early_softening = true
		p.dodge_chance = 0.0
		p.take_damage(120.0, null)
		var lost: float = 200.0 - p.health
		p._skip_early_softening = early
		p.free()
		assert(is_equal_approx(hit, 30.0 if on else 90.0) and is_equal_approx(small, 12.0), "tavan: %f %f" % [hit, small])
		assert(is_equal_approx(regen, 7.0 if on else 10.0), "yenilenme: %f" % regen)
		assert(is_equal_approx(lost, 30.0) if on else lost > 30.0, "vuruş: %f" % lost)
	_end()


func _player_with(picks: Dictionary) -> CharacterBody2D:
	assert(MU.set_path_pick(0, ""))
	for r: int in picks:
		if str(picks[r]) != "":
			assert(_pick(r, str(picks[r])))
	GameManager.shield_enchant = "shield_kale"
	var p: CharacterBody2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	add_child(p)
	p.set_physics_process(false)
	p.set_process(false)
	p.mana_shield_on = true
	return p


func test_user_edits_2_values_reach_the_player() -> void:
	_begin(40)
	var base: CharacterBody2D = _player_with({})
	var a: CharacterBody2D = _player_with({0: "s1", 1: "t2a", 2: "c4b", 3: "k2b", 6: "s5"})
	assert(is_equal_approx(a.damage_bonus - base.damage_bonus, 9.0) and is_equal_approx(a.luck - base.luck, 7.0))
	assert(is_equal_approx(a.lifesteal_percent - base.lifesteal_percent, 0.05) and is_equal_approx(a._meta_lifesteal_mult(), 1.3))
	assert(is_equal_approx(a.shield_pen_percent - base.shield_pen_percent, 0.12))
	assert(is_equal_approx(a.cooldown_reduction_percent - base.cooldown_reduction_percent, 0.12))
	a.cooldown_reduction_percent = 0.62
	base.cooldown_reduction_percent = 0.62
	assert(is_equal_approx(a.get_cooldown_reduction(), 0.62) and not a.is_stat_capped("cooldown_reduction_percent"))
	assert(is_equal_approx(base.get_cooldown_reduction(), 0.60) and base.is_stat_capped("cooldown_reduction_percent"))
	a.cooldown_reduction_percent = 0.9
	assert(is_equal_approx(a.get_cooldown_reduction(), 0.65))
	var b: CharacterBody2D = _player_with({0: "c1", 6: "k2c"})
	assert(is_equal_approx(b.max_health - base.max_health, 80.0))
	assert(is_equal_approx(b.item_skill_shield_cost_reduction - base.item_skill_shield_cost_reduction, 0.4))
	var c: CharacterBody2D = _player_with({0: "k1", 4: "k3"})
	base.refresh_shield_stats()
	c.refresh_shield_stats()
	assert(is_equal_approx(c.item_shield_max - base.item_shield_max, 85.0), "%f %f" % [c.item_shield_max, base.item_shield_max])
	assert(is_equal_approx(c._mt_v("kalkan_patlamasi", "stun"), 1.5) and is_equal_approx(c._mt_v("kalkan_patlamasi", "cd"), 30.0))
	for p: Node in [base, a, b, c]:
		p.free()
	_end()


func test_guclu_bariyer_shield_loses_ten_percent_less() -> void:
	_begin(40)
	var left: Array = []
	var hp: Array = []
	for id: String in ["", "b3n"]:
		var p: CharacterBody2D = _player_with({7: id})
		var early: bool = p._skip_early_softening
		p._skip_early_softening = true
		p.dodge_chance = 0.0
		p.max_health = 1000.0
		p.health = 1000.0
		p.item_shield_max = 500.0
		p.item_shield_hp = 500.0
		p.shield_protection = 0.8
		p.take_damage(100.0, null)
		left.append(500.0 - p.item_shield_hp)
		hp.append(1000.0 - p.health)
		p._last_damage_taken_at_msec = -100000
		p.item_shield_hp = 9.0
		p.take_damage(100.0, null)
		assert(p.item_shield_hp == 0.0, "kalkan yine de kırılır: %f" % p.item_shield_hp)
		p._skip_early_softening = early
		p.free()
	assert(float(left[0]) > 50.0 and is_equal_approx(float(left[1]), float(left[0]) * 0.9), str(left))
	assert(is_equal_approx(float(hp[0]), float(hp[1])), "cana geçen hasar aynı: %s" % [hp])
	_end()


func test_katlanilmaz_aci_only_without_shield() -> void:
	_begin(40)
	var p: CharacterBody2D = _player_with({8: "k6b"})
	p.item_shield_max = 100.0
	p.item_shield_hp = 40.0
	assert(is_equal_approx(float(p.meta_tree_hit(100.0, false)[0]), 100.0))
	p.item_shield_hp = 0.0
	assert(is_equal_approx(float(p.meta_tree_hit(100.0, false)[0]), 110.0))
	assert(not p._has_enough_ability_shield(20.0), "yetenek yine kalkan ister")
	p.free()
	_end()


func test_old_tree_is_kept_as_backup() -> void:
	_begin(20)
	MU.set_path_mode(false)
	assert(MU.buy("s1"))
	var r: int = MU.rank("s1")
	MU.set_path_mode(true)
	assert(MU.rank("s1") == 0 and MU.set_path_pick(0, "c1"))
	MU.set_path_mode(false)
	assert(MU.rank("s1") == r and MU.rank("c1") == 0, "eski ağaç bozulmaz")
	MU.set_path_mode(true)
	_end()


func test_screen_picks_and_text_fits() -> void:
	_begin(40)
	for lang: String in ["tr", "en"]:
		L.apply(lang)
		var s: CanvasLayer = ScreenScript.new()
		s.char_id = 1
		add_child(s)
		assert(s._cards.size() == 30)
		for c: Control in s._cards:
			assert(c.line_count() <= 2, "%s %s taşıyor: %s" % [lang, c.nid, c.plain])
		s.free()
	L.apply("tr")
	var t: CanvasLayer = ScreenScript.new()
	t.char_id = 1
	add_child(t)
	t._cards[1].pressed.emit()
	assert(MU.path_pick(0) == "c1" and t._cards[1].chosen and not t._cards[0].chosen)
	t.free()
	_end()


func test_host_all_ready_finishes_early() -> void:
	_begin(8)
	_room(true)
	assert(is_equal_approx(NetworkManager.SOUL_PATH_TIMEOUT, 30.0) and is_equal_approx(NetworkManager.WORLD_MAP_VOTE_TIMEOUT, 10.0))
	assert(NetworkManager.host_begin_soul_path() and _opened == [true])
	NetworkManager._host_record_soul_path_ready(1, true)
	assert(_finished == 0)
	NetworkManager._host_record_soul_path_ready(77, true)
	assert(_finished == 1)
	NetworkManager.update_soul_path_timer(40.0)
	assert(_finished == 1, "bir kez biter")
	NetworkManager.host_close_soul_path()
	assert(not NetworkManager.soul_path_open and _opened == [true, false])
	_end()


func test_host_timeout_leave_and_cancel() -> void:
	_begin(8)
	_room(true)
	NetworkManager.host_begin_soul_path()
	NetworkManager.update_soul_path_timer(29.0)
	assert(_finished == 0)
	NetworkManager.update_soul_path_timer(1.1)
	assert(_finished == 1, "30 sn dolunca devam")
	_room(true)
	NetworkManager.host_begin_soul_path()
	NetworkManager._host_record_soul_path_ready(1, true)
	NetworkManager.lobby_players.erase(77)
	NetworkManager._on_soul_path_player_left(77)
	assert(_finished == 1, "beklenen oyuncu ayrıldı")
	_room(true)
	NetworkManager.host_begin_soul_path()
	NetworkManager.host_close_soul_path()
	NetworkManager.update_soul_path_timer(40.0)
	assert(_finished == 0, "iptal: harita açılmaz")
	NetworkManager.lobby_players.erase(77)
	assert(not NetworkManager.host_begin_soul_path(), "tek kişi: süre yok")
	_end()


func test_solo_check_confirms_once() -> void:
	_begin(8)
	assert(MU.path_check_needed())
	var s: CanvasLayer = ScreenScript.new()
	s.check = true
	s.char_id = 1
	add_child(s)
	var n: Array = [0]
	s.confirmed.connect(func() -> void: n[0] += 1)
	s._ready_btn.pressed.emit()
	s._ready_btn.pressed.emit()
	assert(n[0] == 1)
	s.free()
	_end()
	_begin(3)
	assert(not MU.path_check_needed(), "açık sıra yoksa ekran çıkmaz")
	_end()


func test_solo_ready_button_opens_world_map() -> void:
	_begin(8)
	var loadout: String = "user://last_loadout.cfg"
	var had: bool = FileAccess.file_exists(loadout)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(loadout) if had else PackedByteArray()
	var prev_char: int = GameManager.selected_char_id
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	add_child(scene)
	scene._on_character_pressed(1)
	scene._on_start_pressed()
	var first: CanvasLayer = scene._soul_path
	first._back_btn.pressed.emit()
	assert(scene._soul_path == null and not first.is_inside_tree() and scene._world_map == null, "GERİ karakter seçimine döner")
	scene._on_start_pressed()
	var path: CanvasLayer = scene._soul_path
	assert(path != null and scene._world_map == null)
	path._ready_btn.pressed.emit()
	assert(scene._soul_path == null and scene._world_map != null, "HAZIRIM dünya haritasını açar")
	assert(not path.is_inside_tree(), "Ruh Yolu ekranı haritanın üstünde kalmaz")
	scene.free()
	if had:
		var f := FileAccess.open(loadout, FileAccess.WRITE)
		f.store_buffer(bytes)
		f.close()
	elif FileAccess.file_exists(loadout):
		DirAccess.remove_absolute(loadout)
	GameManager.set_run_character(prev_char)
	_end()
