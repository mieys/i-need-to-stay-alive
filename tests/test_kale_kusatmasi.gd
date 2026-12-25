extends Node

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Spawner: GDScript = preload("res://scripts/enemy_spawner.gd")
const CastleCore: GDScript = preload("res://scripts/castle_core.gd")


func test_castle_mode_is_separate() -> void:
	assert(MapProfiles.is_castle_mode_id(MapProfiles.KALE_ID))
	assert(not MapProfiles.is_castle_mode_id("dort_kose"), "Dört Köşe eski tek ada olarak kaldı")
	var dk: Dictionary = MapProfiles.get_profile("dort_kose")
	assert(bool(dk.get("denizden_gelir", false)) and not dk.has("yaratik_ussu"), "Dört Köşe'de yaratıklar yine denizden gelir")
	assert(not MapProfiles.selectable_ids().has(MapProfiles.KALE_ID), "mod dünya haritası işaretlerinde değil, kendi düğmesi var")
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	MapProfiles.apply_forced_map()
	assert(GameManager.selected_map == MapProfiles.KALE_ID, "mod seçimi yükleme ekranında korunur")
	assert(MapProfiles.castle_mode())
	GameManager.selected_map = before


func test_castle_core_millions_and_victory() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var stub := Node.new()
	var src := GDScript.new()
	src.source_code = "extends Node\nvar destroyed: int = 0\nfunc castle_destroyed() -> void:\n\tdestroyed += 1\n"
	src.reload()
	stub.set_script(src)
	stub.add_to_group("enemy_spawner")
	add_child(stub)
	var scene: Node = get_tree().current_scene
	var core: Node2D = CastleCore.spawn_for_map(get_tree(), true)
	assert(core != null and core.get_parent() == scene)
	assert(is_equal_approx(float(core.get("max_health")), CastleCore.health_for(GameManager.difficulty, 1)), "kale canı tek yol ayarında")
	var full: float = float(core.get("max_health"))
	assert(Meta.KALE.has_point(core.global_position) and core.global_position.y > Meta.KALE.get_center().y, "çekirdek kale kapısında")
	assert(core.global_position.distance_to(Meta.YARATIK_USSU.get_center()) < 160.0, "avluya bakan kapı")
	core.call("take_damage", 1000.0)
	assert(is_equal_approx(float(core.get("health")), full - 1000.0))
	assert(int(stub.get("destroyed")) == 0)
	core.set("hit_cap_share", 0.0)
	core.call("take_damage", full)
	assert(bool(core.get("is_dead")) and int(stub.get("destroyed")) == 1, "kale yıkılınca zafer")
	stub.free()
	GameManager.selected_map = "dort_kose"
	assert(CastleCore.spawn_for_map(get_tree(), true) == null, "başka haritada kale çekirdeği yok")
	GameManager.selected_map = before


func test_valley_base_and_home() -> void:
	var p: Dictionary = MapProfiles.get_profile(MapProfiles.KALE_ID)
	assert(not bool(p.get("denizden_gelir", false)), "yaratıklar denizden gelmiyor")
	assert(p.get("yaratik_ussu", Rect2()) == Meta.YARATIK_USSU, "üs alanı profilde")
	assert(bool((p["ozellik"] as Dictionary).get("ev_acilisi", false)), "ev açılışı + kuşatma açık")
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	assert(MapProfiles.creatures_from_base() and MapProfiles.creatures_from_outside() and not MapProfiles.creatures_from_sea())
	var harita: Node = _fort_map()
	var ev := harita.get_node("ev/Ev") as TileMapLayer
	assert(ev.get_used_cells().size() > 40, "ev haritada")
	var base: Rect2 = Meta.YARATIK_USSU
	assert(Vector2(ev.get_used_cells()[0] * 16).x < base.position.x - 1500.0, "ev batıda, üs doğuda")
	for path: String in CASTLE_LAYERS:
		assert((harita.get_node(path) as TileMapLayer).get_used_cells().is_empty(), "sağdaki kale ve surları kalktı: %s" % path)
	assert(harita.get_node("Yer/Zemin Taş") == null or (harita.get_node("Yer/Zemin Taş") as TileMapLayer).get_used_cells().filter(func(c: Vector2i) -> bool: return c.x > 184).is_empty(), "doğuda taş avlu yok")
	GameManager.selected_map = before
	harita.free()


## Kullanıcı çizimi 2026-12-19: üst + alt yol, üç silah standı, iki kule, kuzeyde boss ini; dışarısı geçilmez sisli orman.
func test_valley_layout_is_walkable_and_closed() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var p: Dictionary = MapProfiles.get_profile(MapProfiles.KALE_ID)
	var harita: Node = _fort_map()
	var blocked: Dictionary = _blocked_cells(harita)
	var play: Rect2i = p["oyun_alani"]
	var seen: Dictionary = _reach(blocked, Vector2i(Meta.SPAWN / 16.0), play.grow(4))
	assert(seen.size() > 7500, "geniş yürünür alan: %d" % seen.size())
	for c: Vector2i in seen:
		assert(play.grow(-1).has_point(c), "orman sınırında delik yok: %s" % c)
	for v: Vector2 in Meta.SILAH_STANDLARI + Meta.KULELER + Meta.ORMAN_KUTULARI + Meta.ORMAN_BOSS_ALANLARI:
		var cell := Vector2i(v / 16.0)
		var near: bool = false
		for d: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			near = near or seen.has(cell + d)
		assert(near, "evden ulaşılır: %s" % v)
	assert(MapProfiles.creature_lanes().size() == 2, "aynı yolun üst + alt şeridi")
	for lane: Array in MapProfiles.creature_lanes():
		for v: Vector2 in lane:
			assert(seen.has(Vector2i(v / 16.0)), "yol durağı açıkta: %s" % v)
	var TC: GDScript = load("res://scripts/terrain_collision.gd")
	TC.call("reset")
	TC.call("ensure", harita.get_node("Orman parçaları/Orman parçaları"))
	var player_blocked: Dictionary = blocked.duplicate()
	for y in range(play.position.y, play.end.y):
		for x in range(play.position.x, play.end.x):
			if TC.call("is_cell_player_only", Vector2i(x, y)):
				player_blocked[Vector2i(x, y)] = true
	TC.call("reset")
	var ground: Dictionary = _reach(player_blocked, Vector2i(Meta.SPAWN / 16.0), play)
	var forest_cells := 0
	var band := Rect2i(Meta.YARATIK_USSU.position / 16.0, Meta.YARATIK_USSU.size / 16.0)
	for y in range(band.position.y, band.end.y):
		for x in range(band.position.x, band.end.x):
			assert(not ground.has(Vector2i(x, y)), "oyuncu doğu ormanına giremez: %d,%d" % [x, y])
			forest_cells += 1 if seen.has(Vector2i(x, y)) else 0
	assert(forest_cells > band.get_area() / 2, "yaratıklar ormandan eve yürüyebilir: %d / %d" % [forest_cells, band.get_area()])
	assert((harita.get_node("Orman parçaları/Dış orman 1") as TileMapLayer).get_used_cells().size() > 2000, "dışı sık orman")
	assert(ResourceLoader.exists(str(p["sinir_karartma"])), "sis perdesi")
	GameManager.selected_map = before
	harita.free()


func test_respawn_and_mission_ban() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	assert(is_equal_approx(MapProfiles.castle_respawn_seconds(), 15.0), "kalede ölünce 15 sn sonra doğuş noktasında doğar")
	for r: Rect2 in [Meta.DOGU_ORMANI, Meta.YARATIK_USSU]:
		assert(MapProfiles.mission_forbidden(r.get_center()), "görev yaratık ormanında çıkmaz")
	assert(bool((MapProfiles.get_profile(MapProfiles.KALE_ID)["ozellik"] as Dictionary)["gorevler"]), "kalede görevler açık")
	assert(MapProfiles.mission_forbidden(Meta.ORMAN_BOSS_ALANLARI[0]), "boss arenasında (Uçan Şeytan) görev çıkmaz")
	assert(not MapProfiles.mission_forbidden(Vector2(1400, 1200)), "orta alan görev alanı")
	GameManager.selected_map = "dort_kose"
	assert(MapProfiles.castle_respawn_seconds() == 0.0 and not MapProfiles.mission_forbidden(Meta.KALE.get_center()), "diğer haritalar etkilenmez")
	GameManager.selected_map = before


func test_mission_waves_stay_at_the_mission() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var sp: Node = Spawner.new()
	var center := Vector2(1400, 1200)
	for i in 20:
		var spot: Vector2 = sp.call("_mission_wave_spot", center, 200.0)
		if spot != Vector2.INF:
			assert(spot.distance_to(center) <= 201.0, "görev dalgası görevin yanında doğar: %s" % spot)
	sp.free()
	var march: Node = (load("res://scripts/lane_march.gd") as GDScript).new()
	var stub := Node2D.new()
	var src := GDScript.new()
	src.source_code = "extends Node2D\nvar is_dead := false\nvar is_boss := false\nvar anchored := false\nvar _ew_slot := 1\n"
	src.reload()
	stub.set_script(src)
	add_child(stub)
	assert(march.call("eligible", stub), "normal yaratık yola girer")
	stub.set_meta(&"mission_wave", true)
	assert(not march.call("eligible", stub), "görev yaratığı yola girmez")
	stub.free()
	march.free()
	GameManager.selected_map = before


## Doğuş yolu: üs haritasında dalga / boss / kuşatma doğuş noktası hep doğu ormanında, pusu ve kuşatma olayı yok.
func test_spawner_uses_base_only() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var sp: Node = (load("res://scripts/enemy_spawner.gd") as GDScript).new()
	var base: Rect2 = Meta.YARATIK_USSU
	for i in range(20):
		var p: Vector2 = sp.call("_random_spawn_position", Meta.SPAWN, i % 2 == 0, Vector2.RIGHT)
		assert(base.has_point(p), "doğuş ormanda: %s" % p)
		assert(base.has_point(sp.call("outside_spawn_point", Meta.SPAWN, 300.0, 600.0)))
		assert(base.has_point(sp.call("_spawn_position_for", "gonca1", Meta.SPAWN, false)), "kök salan da ormanda")
	assert(sp.call("_ambush_spawn_position", Meta.SPAWN, Vector2.RIGHT) == null, "pusu yok")
	sp.free()
	GameManager.selected_map = before


const CASTLE_LAYERS: Array[String] = ["Kale/Kale duvar", "Kale/Kale duvar üst", "Kale/Kale sur", "Kale/Kale", "Kale/Kale kule", "Kale/Kale pencere"]


func _fort_map() -> Node:
	var harita: Node = (load("res://scenes/kale_vadisi_baked.tscn") as PackedScene).instantiate()
	harita.name = "Harita"
	add_child(harita)
	return harita


## genişlik 2: yolda hep yan yana 2 boş hücre olmalı (tek hücrelik aralıkta karakter takılır)
func _reach(blocked: Dictionary, from: Vector2i, area: Rect2i) -> Dictionary:
	var fits := func(c: Vector2i) -> bool:
		for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			if blocked.has(c + d) or not area.has_point(c + d):
				return false
		return true
	var seen: Dictionary = {}
	var stack: Array[Vector2i] = [from]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		if seen.has(c) or not fits.call(c):
			continue
		seen[c] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			stack.append(c + d)
	return seen


func _blocked_cells(harita: Node) -> Dictionary:
	var forest := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var TC: GDScript = load("res://scripts/terrain_collision.gd")
	TC.call("reset")
	var out: Dictionary = (TC.call("ensure", forest) as Dictionary).duplicate()
	for c: Vector2i in forest.get_used_cells():
		out[c] = true
	TC.call("reset")
	return out


## Kullanıcı 2026-12-23: "yaratıklar haritanın sağ tarafından ormandan çıkıp gelsinler rasgele olacak şekilde".
func test_creatures_come_out_of_the_east_forest_at_random_spots() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var harita: Node = _fort_map()
	GameManager._terrain_forest_layer = harita.get_node("Orman parçaları/Orman parçaları")
	GameManager._terrain_su_layer = null
	GameManager._terrain_ev_layer = null
	GameManager._terrain_layers_searched = true
	var TC: GDScript = load("res://scripts/terrain_collision.gd")
	TC.call("reset")
	var pathing: GDScript = load("res://scripts/enemy_pathing.gd")
	pathing.call("reset")
	var sp: Node = Spawner.new()
	var band: Rect2 = Meta.YARATIK_USSU
	var fifths: Dictionary = {}
	for i in range(200):
		var p: Vector2 = sp.call("base_spawn_point")
		assert(band.has_point(p) and bool(sp.call("base_spawn_ok", p)), "doğuş ormanın içinde ve açık: %s" % p)
		assert(not GameManager.is_position_blocked_by_forest(p), "ağaç gövdesinin içinde değil: %s" % p)
		var f: int = int((p.y - band.position.y) / band.size.y * 5.0)
		fifths[f] = int(fifths.get(f, 0)) + 1
		if i % 10 == 0:
			assert((pathing.call("find_path", p, (Meta.YOLLAR[0] as Array)[0]) as PackedVector2Array).size() > 0, "ormandan yola yol var: %s" % p)
	assert(fifths.size() == 5, "ormanın her yerinden çıkar: %s" % str(fifths))
	for f: int in fifths:
		assert(int(fifths[f]) >= 10, "tek noktada toplanmaz: %s" % str(fifths))
	sp.free()
	harita.free()
	GameManager._terrain_forest_layer = null
	GameManager._terrain_layers_searched = false
	TC.call("reset")
	pathing.call("reset")
	GameManager.selected_map = before
