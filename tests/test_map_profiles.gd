extends Node

## HARİTA SEÇİMİ 1. adım (madde 444): profil kaydı, seçim önceliği, Main'deki harita değişimi. Ana harita seçiliyken HİÇBİR şey değişmemeli.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const ALT := "kadim_derinlikler"
const DD := preload("res://scripts/dungeon/dungeon_data.gd")


func _set_map(id: String) -> void:
	GameManager.selected_map = id


func _fake_main() -> Node:
	var main := Node2D.new()
	main.name = "TestMain"
	for nm: String in ["Once", "Harita", "Sonra"]:
		var n := Node2D.new()
		n.name = nm
		main.add_child(n)
	return main


func test_default_is_main_map() -> void:
	_set_map("ana")
	if OS.get_environment("HARITA") != "":
		return ## ortam değişkeni ezer (geliştirme), bu testi koşturan ortamda olmamalı
	assert(MapProfiles.current_id() == "ana")
	assert(MapProfiles.is_main_map())
	assert(MapProfiles.feature("orman_gorselleri"))
	assert(MapProfiles.feature("ev_acilisi"))
	assert(MapProfiles.feature("tanimsiz_bayrak")) ## tanımsız bayrak ana haritada açık
	## madde 714: diğer haritaların FX'i (ışık / ateş böceği / ısı noktası, kendi koordinatlarında) ana haritaya kurulmaz
	for f: String in ["bataklik_fx", "col_fx", "kis_fx"]:
		assert(not MapProfiles.feature(f))
	assert(MapProfiles.preload_paths().is_empty())


func test_invalid_selection_falls_back_to_main() -> void:
	_set_map("yok_boyle_harita")
	if OS.get_environment("HARITA") == "":
		assert(MapProfiles.current_id() == "ana")
	_set_map("ana")


func test_alternative_profile_flags_and_files() -> void:
	if OS.get_environment("HARITA") != "":
		return
	_set_map(ALT)
	assert(MapProfiles.current_id() == ALT)
	assert(not MapProfiles.is_main_map())
	assert(not MapProfiles.feature("orman_gorselleri"))
	assert(not MapProfiles.feature("tanimsiz_bayrak")) ## tanımsız bayrak diğer haritalarda kapalı
	var paths: Array = MapProfiles.preload_paths()
	assert(paths.size() == 2)
	for p: String in paths:
		assert(ResourceLoader.exists(p))
	assert(not MapProfiles.is_selectable(ALT)) ## madde 445: karışık harita seçimden kalktı
	## madde 937 (kullanıcı 2026-12-03): seçilebilir yalnız ada + çöl yarımadası; ana / Bataklık / Altın Kumlar / Ayaz Dağı / Batık Nekropol PASİF.
	## 2026-12-04: 3. ada haritası Sisli Bataklık (bataklik_ada) eklendi; 2026-12-05: 4. Ayaz Zirvesi (kis_ada).
	assert(MapProfiles.selectable_ids() == ["dort_kose", "col_ada", "bataklik_ada", "kis_ada"])
	assert(MapProfiles.fallback_id() == "dort_kose", "ana harita pasif -> varsayılan seçim ada")
	_set_map("ana")


func test_install_keeps_main_map_untouched() -> void:
	if OS.get_environment("HARITA") != "":
		return
	_set_map("ana")
	var main: Node = _fake_main()
	var before: Node = main.get_node("Harita")
	assert(not MapProfiles.install(main))
	assert(main.get_node("Harita") == before)
	assert(before.get_index() == 1)
	main.free()


func test_install_swaps_map_in_place() -> void:
	if OS.get_environment("HARITA") != "":
		return
	_set_map(ALT)
	var main: Node = _fake_main()
	assert(MapProfiles.install(main))
	var h: Node = main.get_node("Harita")
	assert(h.get_index() == 1) ## çizim sırası korunur
	assert(h.scene_file_path == str(MapProfiles.get_profile(ALT)["sahne"]))
	assert(main.get_child_count() == 3)
	assert(h.find_children("*", "TileMapLayer", true, false).size() >= 8)
	main.free()
	_set_map("ana")


## 2. adım: zindan haritası görünmez duvar katmanı (= orman katmanı yolu), doğuş zeminde, kapalı bayrakların düğümleri kaldırılır.
func test_dungeon_map_wall_layer_spawn_and_stripped_nodes() -> void:
	if OS.get_environment("HARITA") != "":
		return
	_set_map(ALT)
	var main: Node = _fake_main()
	for nm: String in ["HouseInterior", "TravelingMerchant", "WorldEventManager", "EnemySpawner"]:
		var n := Node2D.new()
		n.name = nm
		main.add_child(n)
	assert(MapProfiles.install(main))
	var layer: TileMapLayer = main.get_node("Harita/" + MapProfiles.WALL_LAYER_PARENT + "/" + MapProfiles.WALL_LAYER_NAME)
	assert(layer != null and not layer.visible)
	var d: Resource = MapProfiles.data()
	var walls: int = 0
	for c: int in d.cells:
		if c == DD.CELL_WALL:
			walls += 1
	assert(layer.get_used_cells().size() == walls)
	var sp: Vector2 = MapProfiles.spawn_position()
	assert(sp != Vector2.INF)
	var cell := Vector2i(int(sp.x / 16.0), int(sp.y / 16.0))
	assert(d.cell_at(cell) == DD.CELL_EMPTY) ## doğuş yürünür zeminde
	assert(layer.get_cell_source_id(cell) == -1)
	assert(layer.get_cell_source_id(Vector2i(0, 0)) != -1) ## harita kenarı kaya
	for nm: String in ["HouseInterior", "TravelingMerchant"]:
		assert(main.get_node_or_null(nm) == null)
	assert(main.get_node_or_null("EnemySpawner") != null)
	assert(main.get_node_or_null("WorldEventManager") != null) ## madde 496: zindan haritalarında da görevler ("gorevler": true)
	main.free()
	_set_map("ana")


## Zindan kaydı: zindan haritasında haritanın nesne/saklanma hücreleri köken (0,0)'da, zindan listesi boş; ana haritada da zindan YOK (madde 463).
func test_dungeon_world_registers_map_cells() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var DW: GDScript = load("res://scripts/dungeon/dungeon_world.gd")
	DW.set("test_origin_px", Vector2.ZERO)
	_set_map(ALT)
	DW.call("reset")
	assert(DW.call("ensure"))
	assert((DW.call("dungeons") as Array).is_empty())
	var d: Resource = MapProfiles.data()
	var solid := Vector2i(-1, -1)
	var hide := Vector2i(-1, -1)
	for i in range(d.cells.size()):
		if d.cells[i] == DD.CELL_SOLID and solid.x < 0:
			solid = Vector2i(i % d.size.x, i / d.size.x)
		if d.cells[i] == DD.CELL_HIDE and hide.x < 0:
			hide = Vector2i(i % d.size.x, i / d.size.x)
	assert(solid.x >= 0 and bool(DW.call("is_move_blocked_cell", solid)))
	assert(hide.x >= 0 and bool(DW.call("is_hide_world", (Vector2(hide) + Vector2(0.5, 0.5)) * 16.0)))
	_set_map("ana")
	DW.call("reset")
	assert(DW.call("ensure"))
	assert((DW.call("dungeons") as Array).is_empty() and (DW.call("map_entry") as Dictionary).is_empty())
	assert(not MapProfiles.feature("zindan_etkilesim"))
	DW.call("reset")
	DW.set("test_origin_px", null)


## Madde 524: KARA BATAKLIK - açık hava ("orman" türü) ama ana haritanın ev / satıcı / maden / bekçi sistemleri kapalı (tanımsız bayrak
## ana harita KİMLİĞİNE bakar, türe değil); oyun alanı / doğuş / minimap profilden; sahne ana haritanın katman adlarıyla kurulur.
func test_swamp_profile_flags_spawn_and_layers() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var Meta: GDScript = load("res://scripts/bataklik_meta.gd")
	var MapFrame: GDScript = load("res://scripts/map_frame.gd")
	_set_map("ana")
	assert(MapFrame.play_cells() == MapFrame.PLAY_CELLS)
	assert(not MapProfiles.water_walkable())
	_set_map("bataklik")
	assert(MapProfiles.current_id() == "bataklik")
	assert(not MapProfiles.is_main_map())
	## su_efekti (madde 714): bataklık suyu da ana haritanın su shader'ı (sabit renk, profil "su_doku")
	for f: String in ["orman_gorselleri", "hava", "gorevler", "bataklik_fx", "su_efekti"]:
		assert(MapProfiles.feature(f))
	for f: String in ["ev_acilisi", "seyyar_satici", "madenler", "kenar_bekcileri", "zindan_etkilesim", "harita_ayiklama",
			"zemin_gecisi", "tanimsiz_bayrak"]:
		assert(not MapProfiles.feature(f))
	assert(MapFrame.play_cells() == Meta.PLAY_CELLS)
	assert(MapFrame.play_cells().size == Vector2i(214, 214)) ## ana haritanın 256x256 alanının %70'i
	assert(MapProfiles.spawn_position() == Meta.SPAWN)
	assert(MapProfiles.minimap_texture() != null)
	assert(MapProfiles.water_walkable()) ## madde 525: bataklık suyu yürünür
	assert(ResourceLoader.exists(str(MapProfiles.current()["su_maskesi"])))
	var main: Node = _fake_main()
	for nm: String in ["HouseInterior", "TravelingMerchant", "WorldEventManager"]:
		var n := Node2D.new()
		n.name = nm
		main.add_child(n)
	assert(MapProfiles.install(main))
	var h: Node = main.get_node("Harita")
	assert(h.get_index() == 1)
	for path: String in ["Su/Su", "Su/Su ayrıntılar 2", "Orman parçaları/Orman parçaları", "Orman parçaları/Saklanma Çalılığı",
			"Shader Eklenecek/Ağaç 0", "Shader Eklenecek/Animasyonsuz çalılar", "Shader Eklenecek/Çalılar", "Yer/Zemin Çimen"]:
		var l := h.get_node_or_null(path) as TileMapLayer
		assert(l != null and not l.get_used_cells().is_empty())
	var wall: TileMapLayer = h.get_node("Orman parçaları/Orman parçaları")
	assert(not wall.visible) ## görünmez engel katmanı (saydam karolar)
	assert(wall.get_cell_source_id(Vector2i(0, 0)) != -1) ## dış çerçeve geçilmez
	var sc := Vector2i(int(Meta.SPAWN.x / 16.0), int(Meta.SPAWN.y / 16.0))
	assert(wall.get_cell_source_id(sc) == -1) ## doğuş açık
	assert((h.get_node("Su/Su") as TileMapLayer).get_cell_source_id(sc) == -1) ## doğuş suda değil
	assert(main.get_node_or_null("HouseInterior") == null and main.get_node_or_null("TravelingMerchant") == null)
	assert(main.get_node_or_null("WorldEventManager") != null)
	main.free()
	_set_map("ana")


## ALTIN KUMLAR (çöl, 2026-11-09): profil bayrakları, oyun alanı (ana haritanın %90'ı), doğuş, katmanlar (Kayalar 1..3 dahil), vaha suyu
## yürünmez, yağmur yok (hava dönüşümü), kaktüs dokusu katı listede.
func test_desert_profile_flags_spawn_layers_and_weather() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var Meta: GDScript = load("res://scripts/col_meta.gd")
	var MapFrame: GDScript = load("res://scripts/map_frame.gd")
	var TC: GDScript = load("res://scripts/terrain_collision.gd")
	var DO: GDScript = load("res://scripts/depth_occluders.gd")
	_set_map("ana")
	assert(MapProfiles.map_weather(2) == 2 and MapProfiles.map_weather(3) == 3) ## ana harita: yağmur / sağanak aynen
	_set_map("col")
	assert(MapProfiles.current_id() == "col")
	assert(not MapProfiles.is_selectable("col")) ## madde 937: pasif
	## su_efekti: vaha suyu ana haritanın su shader'ını + pişmiş kıyı/akış dokularını kullanır (su.gdshader sabit renk, profil "su_doku"; madde 714)
	for f: String in ["orman_gorselleri", "hava", "gorevler", "calilik", "col_fx", "su_efekti"]:
		assert(MapProfiles.feature(f))
	for f: String in ["ev_acilisi", "seyyar_satici", "madenler", "kenar_bekcileri", "zindan_etkilesim", "harita_ayiklama",
			"zemin_gecisi", "bataklik_fx", "tanimsiz_bayrak"]:
		assert(not MapProfiles.feature(f))
	assert(MapFrame.play_cells() == Meta.PLAY_CELLS)
	assert(MapFrame.play_cells().size == Vector2i(243, 243)) ## ana haritanın 256x256 alanının %90'ı
	assert(MapProfiles.spawn_position() == Meta.SPAWN)
	assert(MapProfiles.minimap_texture() != null)
	assert(not MapProfiles.water_walkable()) ## vaha suyu yürünmez
	assert(MapProfiles.map_weather(0) == 0 and MapProfiles.map_weather(1) == 1)
	assert(MapProfiles.map_weather(2) == 1 and MapProfiles.map_weather(3) == 3) ## çölde yağmur yok; Sağanak = kum fırtınası (madde 718)
	assert(MapProfiles.sandstorm())
	for i in range(Meta.LIGHTS.size()):
		assert(str(Meta.LIGHTS[i][0]) == "kure")
	for k: String in ["Shader Eklenecek/Kayalar 1", "Shader Eklenecek/Kayalar 2", "Shader Eklenecek/Kayalar 3"]:
		assert(DO.OBJECT_LAYERS.has(k) and TC.PROP_LAYERS.has(k))
	assert(TC.SOLID_EVEN_IF_GREEN_TEXTURES.has("c_kaktus.png"))
	var main: Node = _fake_main()
	for nm: String in ["HouseInterior", "TravelingMerchant", "WorldEventManager"]:
		var n := Node2D.new()
		n.name = nm
		main.add_child(n)
	assert(MapProfiles.install(main))
	var h: Node = main.get_node("Harita")
	for path: String in ["Su/Su", "Su/Su ayrıntılar 2", "Su/Su süsleri", "Orman parçaları/Orman parçaları", "Orman parçaları/Saklanma Çalılığı",
			"Shader Eklenecek/Ağaç 0", "Shader Eklenecek/Animasyonsuz çalılar", "Shader Eklenecek/Kayalar 1", "Shader Eklenecek/Çalılar",
			"Yer/Zemin Toprak", "Yer/Zemin Çimen", "Yer/Kum süsleri", "Yer/Filiz", "Yer/Leke"]:
		var l := h.get_node_or_null(path) as TileMapLayer
		assert(l != null and not l.get_used_cells().is_empty())
	var wall: TileMapLayer = h.get_node("Orman parçaları/Orman parçaları")
	assert(not wall.visible)
	assert(wall.get_cell_source_id(Vector2i(0, 0)) != -1) ## dış çerçeve geçilmez
	var sc := Vector2i(int(Meta.SPAWN.x / 16.0), int(Meta.SPAWN.y / 16.0))
	assert(wall.get_cell_source_id(sc) == -1) ## doğuş açık
	assert((h.get_node("Su/Su") as TileMapLayer).get_cell_source_id(sc) == -1) ## doğuş suda değil
	## zemin ve su malzemeleri bake'te kuruldu
	assert(((h.get_node("Yer/Zemin Toprak") as TileMapLayer).material as ShaderMaterial).shader.resource_path == "res://scenes/col_zemin.gdshader")
	assert(((h.get_node("Su/Su") as TileMapLayer).material as ShaderMaterial).shader.resource_path == "res://scenes/su.gdshader")
	assert(((h.get_node("Su/Su") as TileMapLayer).material as ShaderMaterial).get_shader_parameter("sabit_renk") == true)
	assert(main.get_node_or_null("HouseInterior") == null and main.get_node_or_null("TravelingMerchant") == null)
	assert(main.get_node_or_null("WorldEventManager") != null)
	main.free()
	_set_map("ana")


## AYAZ DAĞI (kış, 2026-11-12): profil bayrakları, oyun alanı 256x256, doğuş, kar yağışı / hava dönüşümü, ısınma noktaları (ileride üşüme /
## ısınma mekaniği), katmanlar + malzemeler (kar zemini, yürünür buz, sıcak kaynak).
func test_winter_profile_flags_spawn_heat_and_layers() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var Meta: GDScript = load("res://scripts/kis_meta.gd")
	var MapFrame: GDScript = load("res://scripts/map_frame.gd")
	_set_map("ana")
	assert(not MapProfiles.snowfall()) ## ana haritada yağmur yağar
	_set_map("kis")
	assert(MapProfiles.current_id() == "kis")
	assert(not MapProfiles.is_selectable("kis")) ## madde 937: pasif
	for f: String in ["orman_gorselleri", "hava", "gorevler", "calilik", "kis_fx", "su_efekti"]:
		assert(MapProfiles.feature(f))
	for f: String in ["ev_acilisi", "seyyar_satici", "madenler", "kenar_bekcileri", "zindan_etkilesim", "harita_ayiklama",
			"zemin_gecisi", "bataklik_fx", "col_fx", "tanimsiz_bayrak"]:
		assert(not MapProfiles.feature(f))
	assert(MapFrame.play_cells() == Meta.PLAY_CELLS)
	assert(MapFrame.play_cells().size == Vector2i(256, 256)) ## ana haritanın alanı
	assert(MapProfiles.spawn_position() == Meta.SPAWN)
	assert(MapProfiles.minimap_texture() != null)
	assert(not MapProfiles.water_walkable()) ## sıcak kaynak yürünmez (buz zaten collision'a girmez)
	assert(MapProfiles.snowfall())
	assert(MapProfiles.map_weather(2) == 2 and MapProfiles.map_weather(3) == 2) ## kışta sağanak / şimşek yok: kar
	## ısınma noktaları: her türden en az bir tane, yarıçap pozitif, hepsi oyun alanında
	var kinds := {}
	var play := Rect2(Vector2(Meta.PLAY_CELLS.position) * 16.0, Vector2(Meta.PLAY_CELLS.size) * 16.0)
	for h: Array in Meta.HEAT_SOURCES:
		kinds[str(h[0])] = true
		assert(float(h[2]) > 0.0)
		assert(play.has_point(h[1]))
	for k: String in ["kamp_atesi", "buyuk_mangal", "mangal", "mesale", "kaplica"]:
		assert(kinds.has(k))
	## doğuşun yakınında ısınma noktası var (kamp)
	var near := false
	for h: Array in Meta.HEAT_SOURCES:
		if (h[1] as Vector2).distance_to(Meta.SPAWN) < 200.0:
			near = true
	assert(near)
	var main: Node = _fake_main()
	for nm: String in ["HouseInterior", "TravelingMerchant", "WorldEventManager"]:
		var n := Node2D.new()
		n.name = nm
		main.add_child(n)
	assert(MapProfiles.install(main))
	var h: Node = main.get_node("Harita")
	for path: String in ["Su/Su", "Su/Su ayrıntılar 2", "Orman parçaları/Orman parçaları", "Orman parçaları/Saklanma Çalılığı",
			"Shader Eklenecek/Ağaç 0", "Shader Eklenecek/Animasyonsuz çalılar", "Shader Eklenecek/Kayalar 1", "Shader Eklenecek/Çalılar",
			"Yer/Zemin Toprak", "Yer/Zemin Çimen", "Yer/Buz", "Yer/Patika", "Yer/Kar süsleri", "Yer/Leke"]:
		var l := h.get_node_or_null(path) as TileMapLayer
		assert(l != null and not l.get_used_cells().is_empty())
	var wall: TileMapLayer = h.get_node("Orman parçaları/Orman parçaları")
	assert(not wall.visible)
	assert(wall.get_cell_source_id(Vector2i(0, 0)) != -1) ## dış çerçeve geçilmez
	var sc := Vector2i(int(Meta.SPAWN.x / 16.0), int(Meta.SPAWN.y / 16.0))
	assert(wall.get_cell_source_id(sc) == -1) ## doğuş açık
	assert((h.get_node("Su/Su") as TileMapLayer).get_cell_source_id(sc) == -1)
	assert(((h.get_node("Yer/Zemin Toprak") as TileMapLayer).material as ShaderMaterial).shader.resource_path == "res://scenes/kis_zemin.gdshader")
	assert(((h.get_node("Yer/Patika") as TileMapLayer).material as ShaderMaterial).shader.resource_path == "res://scenes/kis_zemin.gdshader")
	assert(((h.get_node("Yer/Buz") as TileMapLayer).material as ShaderMaterial).shader.resource_path == "res://scenes/kis_buz.gdshader")
	assert(((h.get_node("Su/Su") as TileMapLayer).material as ShaderMaterial).shader.resource_path == "res://scenes/su.gdshader")
	assert(((h.get_node("Su/Su") as TileMapLayer).material as ShaderMaterial).get_shader_parameter("sabit_renk") == true)
	assert(main.get_node_or_null("HouseInterior") == null and main.get_node_or_null("TravelingMerchant") == null)
	assert(main.get_node_or_null("WorldEventManager") != null)
	main.free()
	_set_map("ana")


## madde 823 -> 832: ada harita gölgesi kullanıcı isteğiyle KAPALI (profil "harita_golgesi" yorumda); genel bayrak (madde 484) kapalı, ana harita gölgesiz.
## Doku dosyası duruyor + attach() yolu çalışıyor (geri açılırsa diye).
func test_island_map_shadow_on_main_map_off() -> void:
	const MapShadows := preload("res://scripts/map_shadows.gd")
	const Flag := preload("res://scripts/shadows_flag.gd")
	assert(String(MapProfiles.get_profile("dort_kose").get("harita_golgesi", "")) == "")
	var tex: String = "res://assets/map/dort_kose_golgeleri.png"
	assert(ResourceLoader.exists(tex))
	assert(String(MapProfiles.get_profile("ana").get("harita_golgesi", "")) == "")
	assert(not Flag.map)
	var h1 := Node2D.new()
	for nm: String in ["Yer", "Su", "Orman parçaları"]:
		var n := Node2D.new()
		n.name = nm
		h1.add_child(n)
	var spr: Sprite2D = MapShadows.attach(h1, tex)
	assert(spr != null and spr.get_parent() == h1 and spr.get_index() == 2) ## zemin + suyun hemen üstü, objelerin altı
	assert(spr.texture != null and spr.texture.get_width() == 4096)
	h1.free()
	var h2 := Node2D.new()
	assert(MapShadows.attach(h2, "") == null) ## ana harita: bayrak kapalı -> düğüm yok
	h2.free()
