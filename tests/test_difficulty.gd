extends Node

const DifficultyScript: GDScript = preload("res://scripts/difficulty.gd")
const SkullIconScript: GDScript = preload("res://scripts/skull_icon.gd")
const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const SkullsRowScript: GDScript = preload("res://scripts/difficulty_skulls.gd")

var _made: Array[Node] = []


func _cleanup() -> void:
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	for g: String in ["enemies", "boss"]:
		for e: Node in get_tree().get_nodes_in_group(g):
			if is_instance_valid(e):
				e.free()
	GameManager.difficulty = DifficultyScript.DEFAULT


func test_six_levels_one_more_skull_each() -> void:
	assert(DifficultyScript.COUNT == 6, "6 zorluk")
	assert(DifficultyScript.NAMES == ["RAHAT", "KOLAY", "NORMAL", "ZOR", "ÖLÜMCÜL", "CEHENNEM"], "sıra ve adlar")
	for i in range(DifficultyScript.COUNT):
		assert(DifficultyScript.skulls(i) == i + 1, "zorluk %d = %d kafatası" % [i, i + 1])
	assert(DifficultyScript.skulls(-4) == 1 and DifficultyScript.skulls(99) == 6, "sınır dışı değer kıstırılır")
	assert(DifficultyScript.is_hell(5) and not DifficultyScript.is_hell(4), "yalnız Cehennem kırmızı")
	assert(DifficultyScript.is_neutral(2) and DifficultyScript.hp_mult(2) == 1.0 and DifficultyScript.dmg_mult(2) == 1.0, "Normal = eski denge")
	for i in range(1, DifficultyScript.COUNT):
		assert(DifficultyScript.hp_mult(i) > DifficultyScript.hp_mult(i - 1), "can çarpanı artar (%d)" % i)
		assert(DifficultyScript.dmg_mult(i) > DifficultyScript.dmg_mult(i - 1), "hasar çarpanı artar (%d)" % i)


func test_hell_turns_every_run_skull_red_but_not_menu_ones() -> void:
	GameManager.difficulty = DifficultyScript.CEHENNEM
	assert(SkullIconScript.hell, "Cehennem seçilince bayrak açık")
	for small: bool in [false, true]:
		assert(SkullIconScript.tex(false, small) == SkullIconScript.tex(true, small), "koşu kafatası kırmızı (small=%s)" % small)
		var plain_tex: Texture2D = SkullIconScript.SMALL if small else SkullIconScript.BIG
		assert(SkullIconScript.tex(false, small, true) == plain_tex, "menü kafatası (plain) eski renk")
		assert(SkullIconScript.tex(false, small) != plain_tex, "koşu kafatası kırmızıya döndü")
	GameManager.difficulty = DifficultyScript.OLUMCUL
	assert(not SkullIconScript.hell and SkullIconScript.tex() == SkullIconScript.BIG, "Ölümcül'de kırmızı yok")
	GameManager.difficulty = 77
	assert(GameManager.difficulty == 5 and SkullIconScript.hell, "atama kıstırılır")
	GameManager.difficulty = DifficultyScript.DEFAULT
	assert(not SkullIconScript.hell, "Normal'e dönünce bayrak kapanır")


func test_selector_row_lights_level_plus_one_skulls() -> void:
	var row: Control = SkullsRowScript.new()
	add_child(row)
	_made.append(row)
	for i in range(DifficultyScript.COUNT):
		row.call("set_level", i, 3)
		assert(row.call("get_level") == i, "satır seviyeyi tutar")
	assert(row.custom_minimum_size == SkullsRowScript.row_size(3), "satır boyu")


func test_creatures_and_bosses_follow_the_difficulty_and_stay_synced() -> void:
	_cleanup()
	get_tree().current_scene = self
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	_made.append(sp)
	var base: Node = sp.call("_spawn_regular_at", "rat1", Vector2(100, 100), 4, 4, false)
	for level: int in [DifficultyScript.RAHAT, DifficultyScript.ZOR, DifficultyScript.CEHENNEM]:
		GameManager.difficulty = level
		var e: Node = sp.call("_spawn_regular_at", "rat1", Vector2(100, 100), 4, 4, false)
		assert(is_equal_approx(e.max_health / base.max_health, DifficultyScript.hp_mult(level)), "yaratık canı (zorluk %d)" % level)
		assert(is_equal_approx(e.contact_damage / base.contact_damage, DifficultyScript.dmg_mult(level)), "yaratık hasarı (zorluk %d)" % level)
		assert(e.health == e.max_health and e.xp_value == base.xp_value, "can dolu, XP aynı")
	GameManager.difficulty = DifficultyScript.NORMAL
	var b0: Node = sp.call("_spawn_creature", "minotaur1", Vector2(200, 200), 8100)
	b0.add_to_group("boss")
	sp.call("_setup_boss_enemy", b0, "minotaur1", 5, 1)
	GameManager.difficulty = DifficultyScript.OLUMCUL
	var b1: Node = sp.call("_spawn_creature", "minotaur1", Vector2(200, 200), 8101)
	b1.add_to_group("boss")
	sp.call("_setup_boss_enemy", b1, "minotaur1", 5, 1)
	assert(is_equal_approx(b1.max_health / b0.max_health, DifficultyScript.hp_mult(DifficultyScript.OLUMCUL)), "boss canı")
	assert(is_equal_approx(float(b1.get_meta("boss_damage_mult")) / float(b0.get_meta("boss_damage_mult")),
			DifficultyScript.dmg_mult(DifficultyScript.OLUMCUL)), "boss yetenek hasarı")
	_cleanup()


func test_run_start_rpcs_carry_the_difficulty() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/network_manager.gd")
	assert(src.contains("_rpc_start_game.rpc(GameManager.selected_map, GameManager.difficulty)"), "başlatma RPC'si zorluğu yollar")
	assert(src.contains("_rpc_join_in_progress_game.rpc_id(sender_id, GameManager.selected_map, GameManager.difficulty)"), "geç katılan zorluğu alır")
	assert(src.count("GameManager.difficulty = difficulty") == 2, "iki RPC de zorluğu uygular")
