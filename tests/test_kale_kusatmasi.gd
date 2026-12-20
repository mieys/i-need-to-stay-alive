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
	assert(float(core.get("max_health")) >= 1000000.0, "kale canı milyonlarca")
	assert(Meta.KALE.has_point(core.global_position) and core.global_position.y > Meta.KALE.get_center().y, "çekirdek kale kapısında")
	assert(core.global_position.distance_to(Meta.YARATIK_USSU.get_center()) < 160.0, "avluya bakan kapı")
	core.call("take_damage", 1000.0)
	assert(is_equal_approx(float(core.get("health")), CastleCore.MAX_HEALTH - 1000.0))
	assert(int(stub.get("destroyed")) == 0)
	core.call("take_damage", CastleCore.MAX_HEALTH)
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
	assert((harita.get_node("Kale/Kale") as TileMapLayer).get_used_cells().size() > 60, "kale çizili")
	var blocked: Dictionary = _blocked_cells(harita)
	for y in range(int(base.position.y) / 16, int(base.end.y) / 16):
		for x in range(int(base.position.x) / 16, int(base.end.x) / 16):
			assert(not blocked.has(Vector2i(x, y)), "üs avlusu yürünür: %d,%d" % [x, y])
	assert(blocked.has(Vector2i(int(Meta.KALE.get_center().x) / 16, int(Meta.KALE.position.y) / 16 + 4)), "kale gövdesi engel")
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
	assert(seen.size() > 8000, "geniş yürünür alan: %d" % seen.size())
	for c: Vector2i in seen:
		assert(play.grow(-1).has_point(c), "orman sınırında delik yok: %s" % c)
	assert(Meta.SILAH_STANDLARI.size() == 3, "üç stand")
	for v: Vector2 in Meta.SILAH_STANDLARI + Meta.KULELER + Meta.ORMAN_KUTULARI + Meta.ORMAN_BOSS_ALANLARI + [Meta.YARATIK_USSU.get_center()]:
		assert(seen.has(Vector2i(v / 16.0)), "evden ulaşılır: %s" % v)
	assert(MapProfiles.creature_lanes().size() == 2, "üst + alt yol")
	for lane: Array in MapProfiles.creature_lanes():
		for v: Vector2 in lane:
			assert(seen.has(Vector2i(v / 16.0)), "yol durağı açıkta: %s" % v)
	for gate: Array in [[34, 45], [100, 110]]:
		for y in range(gate[0], gate[1]):
			blocked[Vector2i(193, y)] = true
	var home: Dictionary = _reach(blocked, Vector2i(Meta.SPAWN / 16.0), play)
	assert(not home.has(Vector2i(Meta.YARATIK_USSU.get_center() / 16.0)), "kaleye yalnız iki kapıdan girilir")
	assert((harita.get_node("Orman parçaları/Dış orman 1") as TileMapLayer).get_used_cells().size() > 2000, "dışı sık orman")
	assert(ResourceLoader.exists(str(p["sinir_karartma"])), "sis perdesi")
	GameManager.selected_map = before
	harita.free()


func test_respawn_and_mission_ban() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	assert(is_equal_approx(MapProfiles.castle_respawn_seconds(), 15.0), "kalede ölünce 15 sn sonra doğuş noktasında doğar")
	for r: Rect2 in [Meta.KALE, Meta.YARATIK_USSU]:
		assert(MapProfiles.mission_forbidden(r.get_center()), "görev yaratık üssünde çıkmaz")
	for k: Vector2 in Meta.KULELER:
		assert(MapProfiles.mission_forbidden(k), "üs girişi (kuleler) görev alanı değil")
	assert(not MapProfiles.mission_forbidden(Meta.SPAWN), "ev yanı görev alanı")
	assert(MapProfiles.mission_forbidden(Meta.ORMAN_BOSS_ALANLARI[0]), "boss arenasında (Uçan Şeytan) görev çıkmaz")
	assert(not MapProfiles.mission_forbidden(Vector2(1400, 1200)), "orta alan görev alanı")
	GameManager.selected_map = "dort_kose"
	assert(MapProfiles.castle_respawn_seconds() == 0.0 and not MapProfiles.mission_forbidden(Meta.KALE.get_center()), "diğer haritalar etkilenmez")
	GameManager.selected_map = before


func test_castle_ease_after_first_boss() -> void:
	assert(Spawner.castle_ease(5) == 1.0, "ilk bosstan önce yumuşatma yok")
	assert(is_equal_approx(Spawner.castle_ease(6), Spawner.CASTLE_EASE_START), "ilk bosstan sonraki kat yumuşatılır")
	assert(Spawner.castle_ease(7) > Spawner.castle_ease(6) and Spawner.castle_ease(11) < 1.0 and Spawner.castle_ease(15) == 1.0, "yumuşatma kat kat kalkar")


## Doğuş yolu: üs haritasında dalga / boss / kuşatma doğuş noktası hep avluda, pusu ve kuşatma olayı yok.
func test_spawner_uses_base_only() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var sp: Node = (load("res://scripts/enemy_spawner.gd") as GDScript).new()
	var base: Rect2 = Meta.YARATIK_USSU
	for i in range(20):
		var p: Vector2 = sp.call("_random_spawn_position", Meta.SPAWN, i % 2 == 0, Vector2.RIGHT)
		assert(base.has_point(p), "doğuş avluda: %s" % p)
		assert(base.has_point(sp.call("outside_spawn_point", Meta.SPAWN, 300.0, 600.0)))
		assert(base.has_point(sp.call("_spawn_position_for", "gonca1", Meta.SPAWN, false)), "kök salan da avluda")
	assert(sp.call("_ambush_spawn_position", Meta.SPAWN, Vector2.RIGHT) == null, "pusu yok")
	sp.free()
	GameManager.selected_map = before


const CASTLE_LAYERS: Array[String] = ["Kale/Kale duvar", "Kale/Kale duvar üst", "Kale/Kale sur", "Kale/Kale", "Kale/Kale kule", "Kale/Kale pencere"]
const FORT := Rect2i(195, 28, 37, 87)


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


## Kullanıcı 2026-12-18: "kalenin içindeki merkez ise yukarısındaki duvarla bir olsun".
func test_castle_is_part_of_north_wall() -> void:
	var harita: Node = _fort_map()
	var forest := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var wall := harita.get_node("Kale/Kale duvar") as TileMapLayer
	var k := Rect2i(Meta.KALE.position / 16.0, Meta.KALE.size / 16.0)
	for x in range(k.position.x - 3, k.end.x + 3):
		for y in range(k.position.y + 3, k.position.y + 8):
			assert(wall.get_cell_source_id(Vector2i(x, y)) != -1, "sur kalenin içinden kesintisiz geçer: %d,%d" % [x, y])
		assert(forest.get_cell_source_id(Vector2i(x, k.position.y + 5)) != -1, "kale ile sur arasında boşluk yok: %d" % x)
	harita.free()


## Avludaki gövdeli süs (kale_sus.gd, madde 1377) da çizimdir.
func _prop_at(c: Vector2i) -> bool:
	for q: Array in Meta.SUSLER:
		if q[3] == 0:
			continue
		var size: Vector2 = (Meta.SUS_PARCALAR[q[0]] as Rect2).size if Meta.SUS_PARCALAR.has(q[0]) else Vector2(62, 67)
		if Rect2(q[1], size).grow(8.0).has_point(Vector2(c) * 16.0 + Vector2(8, 8)):
			return true
	return false


## Çarpışma çizimle örtüşür (görünmez duvar yok) ve derinlik doğru: önünde duran önde, arkasında duran arkada.
func test_fort_collision_matches_art_and_depth() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var harita: Node = _fort_map()
	var forest := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var stone := harita.get_node("Yer/Zemin Taş") as TileMapLayer
	assert(stone.get_used_cells().size() > 600, "üs zemini taş")
	var Depth: GDScript = load("res://scripts/depth_occluders.gd")
	var occ: Node = Depth.new()
	var bases: Array[Dictionary] = []
	for p: String in CASTLE_LAYERS:
		var layer := harita.get_node(p) as TileMapLayer
		var b: Dictionary = occ.call("castle_bases", layer, Meta.KALE_TABANLARI)
		assert(b.size() == layer.get_used_cells().size(), "%s: her hücrenin tabanı var" % p)
		bases.append(b)
	var foot: float = Depth.FEET_OFFSET
	var inside: Dictionary = _reach(_blocked_cells(harita), Vector2i(Meta.YARATIK_USSU.get_center() / 16.0), FORT)
	for y in range(FORT.position.y, FORT.end.y):
		for x in range(FORT.position.x, FORT.end.x):
			var c := Vector2i(x, y)
			if forest.get_cell_source_id(c) == -1 or not (inside.has(c + Vector2i.UP) or inside.has(c + Vector2i.DOWN) or inside.has(c + Vector2i.LEFT) or inside.has(c + Vector2i.RIGHT)):
				continue
			var art := false
			for b: Dictionary in bases:
				art = art or b.has(c + Vector2i.DOWN) or b.has(c)
			var prop: bool = _prop_at(c)
			assert(art or prop, "görünmez duvar: %s" % c)
			if prop:
				continue
			if forest.get_cell_source_id(c + Vector2i.DOWN) == -1:
				var feet: float = float(y + 1) * 16.0 + foot
				for b: Dictionary in bases:
					for k in range(0, 2):
						assert(float(b.get(c + Vector2i(0, k), 0.0)) <= feet, "önünde duran duvarın önünde: %s" % c)
			if forest.get_cell_source_id(c + Vector2i.UP) == -1:
				var behind: float = float(y) * 16.0 + foot
				var top: float = 0.0
				for b: Dictionary in bases:
					top = maxf(top, float(b.get(c, 0.0)))
				assert(top > behind, "arkasında duran duvarın arkasında: %s" % c)
	occ.free()
	GameManager.selected_map = before
	harita.free()
