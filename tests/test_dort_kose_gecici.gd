extends Node

## DÖRT KÖŞE adası + GEÇİCİ ayarlar (2026-11-29, madde 813): kullanıcı "oyundaki bütün haritaları kapatıp varsayılan haritayı bu yap (harita seçim
## ekranını da geçici olarak kapat) ayrıca duvarların arkasından görünmeme ve görüş menzili olayını da geçici olarak kapat".
## Geri alınınca (map_profiles.gd FORCED_MAP = "", vision_fog.gd GAME_TEMP_DISABLED = false) bu dosyadaki ilgili testler güncellenmeli.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")
const Meta: GDScript = preload("res://scripts/dort_kose_meta.gd")


## madde 937 (2026-12-03): zorunlu harita KALKTI, seçim ekranı açık (yalnız ada + çöl yarımadası seçilebilir). Pasif bir harita seçili kalmışsa
## (HIZLI BAŞLA / eski kayıt "ana") yükleme ekranı onu adaya çeker; seçilebilir harita ve test haritası olduğu gibi kalır.
func test_forced_map_is_island() -> void:
	assert(MapProfiles.forced_map() == "", "zorunlu harita yok (seçim ekranı açık)")
	var before: String = GameManager.selected_map
	GameManager.selected_map = "ana"
	MapProfiles.apply_forced_map()
	assert(GameManager.selected_map == "dort_kose", "pasif harita seçiliyse yükleme ekranı adaya çeker")
	GameManager.selected_map = "col_ada"
	MapProfiles.apply_forced_map()
	assert(GameManager.selected_map == "col_ada", "seçilebilir harita değişmez")
	GameManager.selected_map = MapProfiles.TEST_ID
	MapProfiles.apply_forced_map()
	assert(GameManager.selected_map == MapProfiles.TEST_ID, "test haritası (debug) değişmez")
	GameManager.selected_map = before


func test_island_profile_and_spawn_on_land() -> void:
	var p: Dictionary = MapProfiles.get_profile("dort_kose")
	assert(ResourceLoader.exists(str(p["sahne"])))
	assert(ResourceLoader.exists(str(p["minimap"])))
	var play: Rect2i = p["oyun_alani"]
	assert(play == Meta.PLAY_CELLS)
	var spawn_cell := Vector2i(int(Meta.SPAWN.x) / 16, int(Meta.SPAWN.y) / 16)
	assert(play.has_point(spawn_cell), "doğuş oyun alanında")
	var harita: Node = (load(str(p["sahne"])) as PackedScene).instantiate()
	add_child(harita)
	var water := harita.get_node("Su/Su") as TileMapLayer
	var grass := harita.get_node("Yer/Zemin Çimen") as TileMapLayer
	assert(water.get_cell_source_id(spawn_cell) == -1, "doğuş suda değil")
	## kara = çimen ya da patika / ev önü avlusu (madde 1540: doğuş artık toprak avluda)
	var coast := harita.get_node("Su/Su ayrıntılar 2") as TileMapLayer
	var land := func(c: Vector2i) -> bool:
		return grass.get_cell_source_id(c) != -1 or (water.get_cell_source_id(c) == -1 and coast.get_cell_source_id(c) == -1)
	assert(land.call(spawn_cell), "doğuş karada")
	var ust := harita.get_node("Yer/Zemin Çimen 2") as TileMapLayer
	assert(ust.get_used_cells().size() > 400 and ust.material is ShaderMaterial, "üst çimen katmanı")
	for c: Vector2i in ust.get_used_cells():
		assert(grass.get_cell_source_id(c) != -1, "üst çimen yalnız çimenin üstünde: %s" % str(c))
	## güney kıyısında batık kaya yamacı var (ana haritanın nehri gibi)
	assert((harita.get_node("Su/Su altı") as TileMapLayer).get_used_cells().size() > 100)
	## ADACIKTAN DOĞUŞ YOK (kullanıcı: "adanın dışına yerleştirdiğin yerlerden de düşmanlar doğuyor"): doğuştan yürüyerek (çimen, engel / su
	## değil) ulaşılamayan her çimen hücresi "Orman parçaları"nda dolu = GameManager.is_position_blocked_by_terrain onu reddeder
	var wall := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var open := func(c: Vector2i) -> bool:
		return play.has_point(c) and land.call(c) and wall.get_cell_source_id(c) == -1 and water.get_cell_source_id(c) == -1
	var seen: Dictionary = {spawn_cell: true}
	var stack: Array[Vector2i] = [spawn_cell]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nc: Vector2i = c + d
			if not seen.has(nc) and open.call(nc):
				seen[nc] = true
				stack.append(nc)
	var stray := 0
	for c: Vector2i in grass.get_used_cells():
		if open.call(c) and not seen.has(c):
			stray += 1
	assert(stray == 0, "ulaşılamayan açık çimen (adacık?) doğuş yeri olur: %d" % stray)
	assert(seen.size() > 2000, "ada yürünebilir")
	harita.free()


## EV + DENİZDEN GELEN YARATIKLAR (kullanıcı: "adanın ortasında ana haritadaki ev olsun, yaratıklar sudan yürüyerek gelsinler"): adada ana
## haritanın evi var ve açılış / kuşatma açık; deniz hücresi oyuncu için engel (is_blocked), yaratık yol ızgarası için değil (ensure = _cells).
func test_house_and_sea_for_creatures_only() -> void:
	var p: Dictionary = MapProfiles.get_profile("dort_kose")
	assert(bool(p.get("denizden_gelir", false)))
	assert(bool((p["ozellik"] as Dictionary).get("ev_acilisi", false)), "ev açılışı + kuşatma açık")
	assert(ResourceLoader.exists(str(p["su_maskesi"])), "yaratık ayağı suda maskesi")
	var before: String = GameManager.selected_map
	GameManager.selected_map = "dort_kose"
	var harita: Node = (load(str(p["sahne"])) as PackedScene).instantiate()
	harita.name = "Harita"
	add_child(harita)
	var ev := harita.get_node("ev/Ev") as TileMapLayer
	assert(ev.get_used_cells().size() > 40, "ana haritanın evi adada")
	var play: Rect2i = p["oyun_alani"]
	var ev_cell: Vector2i = ev.get_used_cells()[0]
	assert(play.grow(-15).has_point(ev_cell), "ev adanın ortasında")
	var forest := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var water := harita.get_node("Su/Su") as TileMapLayer
	var coast := harita.get_node("Su/Su ayrıntılar 2") as TileMapLayer
	var TC: GDScript = load("res://scripts/terrain_collision.gd")
	TC.call("reset")
	var cells: Dictionary = TC.call("ensure", forest)
	var sea := Vector2i(-1, -1)
	for c: Vector2i in water.get_used_cells():
		if play.grow(-2).has_point(c) and coast.get_cell_source_id(c) == -1 and forest.get_cell_source_id(c) == -1 \
				and coast.get_cell_source_id(c + Vector2i(0, 1)) == -1 and coast.get_cell_source_id(c - Vector2i(0, 1)) == -1:
			sea = c
			break
	assert(sea != Vector2i(-1, -1), "oyun alanında açık deniz var (yaratıklar orada doğar)")
	assert(not cells.has(sea), "deniz yaratık yol ızgarasında engel değil")
	var world: Vector2 = forest.to_global(forest.map_to_local(sea))
	assert(bool(TC.call("is_blocked", forest, world)), "deniz oyuncu için engel")
	## sudaki yaratık yavaş (kullanıcı: "hız olarak azcık daha yavaş gelsinler sudayken"): enemy.gd _ew_push_state bunu sorar
	assert(bool(TC.call("in_water", world)), "deniz hücresi yavaşlatma için su")
	assert(not bool(TC.call("in_water", Meta.SPAWN)), "kara su değil")
	var EnemyScript: GDScript = load("res://scripts/enemy.gd")
	assert(float(EnemyScript.SEA_SPEED_MULT) < 1.0 and float(EnemyScript.SEA_SPEED_MULT) >= 0.6, "azcık yavaş")
	TC.call("reset")
	GameManager.selected_map = before
	harita.free()


func test_fog_disabled_in_game_only() -> void:
	assert(VisionFogScript.GAME_TEMP_DISABLED)
	var game_fog: CanvasLayer = VisionFogScript.new()
	game_fog.set("in_game", true)
	add_child(game_fog)
	game_fog.set_process(false)
	game_fog.call("update_fog", 0.05)
	assert(not bool(game_fog.call("is_active")), "oyunda sis gündüz / fırtınasız kapalı (yalnız gece + kum fırtınası, madde 1290)")
	assert(bool(game_fog.call("is_world_pos_visible", Vector2(99999, 99999))), "her yer görünür")
	game_fog.free()
	var test_fog: CanvasLayer = VisionFogScript.new()
	add_child(test_fog)
	assert(test_fog.is_processing(), "sisi doğrudan kuran (testler) eskisi gibi çalışır")
	test_fog.free()
