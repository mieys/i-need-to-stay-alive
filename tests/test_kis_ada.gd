extends Node

## AYAZ ZİRVESİ (kis_ada, 2026-12-05; kullanıcı: "buzların üstünde bir tepede aşağı inilemeyecek şekilde büyük derin uçurumların olduğu biyer
## olsun" + "bir dağın tepesindeymişiz gibi düşün" + "bir dağın üstünde bir kenarındaki düzlükte duruyormuşuz gibi olmalı"; uçurum önizlemesi 3
## onaylandı: "Olur, haritayı yaz"). Gerçek bake üzerinde:
##  - profil + dosyalar; düzlük adanın ~%130'u, hepsi oyun alanında, ulaşılamayan açık cep yok; ortada ana haritanın evi;
##  - 2026-12-16 DÜZ HARİTA (kullanıcı: "dağı falan iptal et orayı dümdüz biyer yap bataklıktaki gibi çitlerle engel yap"): dağ / uçurum / gök yok,
##    açıklık kapalı çit halkasıyla çevrili, çit + dışındaki sisli çam ormanı "Orman parçaları/Sis ormanı": oyuncuya kapalı, yaratığa açık;
##  - yaratık doğuşu sisli ormanda, yolu açıklığa varır; yürünür hücre sislenmez, orman sisli;
##  - kis_fx.gd ışık / ısı noktalarını profilin metasından okur (PLAN TUZAK 1).

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kis_ada_meta.gd")
const KisMeta: GDScript = preload("res://scripts/kis_meta.gd")
const KisFx: GDScript = preload("res://scripts/kis_fx.gd")
const Gok: GDScript = preload("res://scripts/gok_arka.gd")
const Karartma: GDScript = preload("res://scripts/sinir_karartma.gd")
const TC: GDScript = preload("res://scripts/terrain_collision.gd")
const IslandSafety: GDScript = preload("res://scripts/island_safety.gd")
const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")

const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const ID := "kis_ada"

var _prev_map: String = ""
var _harita: Node = null


func _setup() -> void:
	_prev_map = GameManager.selected_map
	GameManager.selected_map = ID
	_harita = (load(str(MapProfiles.get_profile(ID)["sahne"])) as PackedScene).instantiate()
	_harita.name = "Harita"
	add_child(_harita)
	_reset_caches()


func _teardown() -> void:
	_harita.free()
	_reset_caches()
	GameManager.selected_map = _prev_map


func _reset_caches() -> void:
	GameManager.set("_terrain_layers_searched", false)
	GameManager.set("_map_world_rect_searched", false)
	TC.call("reset")
	IslandSafety.call("reset")


func _layer(path: String) -> TileMapLayer:
	return _harita.get_node(path) as TileMapLayer


func _flood(start: Vector2i, passable: Callable) -> Dictionary:
	var out: Dictionary = {start: true}
	var stack: Array[Vector2i] = [start]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d: Vector2i in SIDES:
			var n: Vector2i = c + d
			if not out.has(n) and passable.call(n):
				out[n] = true
				stack.append(n)
	return out


func _walkable() -> Dictionary:
	var forest: TileMapLayer = _layer("Orman parçaları/Orman parçaları")
	TC.call("ensure", forest)
	var open := func(c: Vector2i) -> bool:
		return forest.get_cell_source_id(c) == -1 and not TC.call("is_cell_blocked", c)
	return _flood(TC.call("cell_of", Meta.SPAWN), open)


func test_profile_files_and_flags() -> void:
	assert(MapProfiles.is_selectable(ID), "seçim ekranında")
	var p: Dictionary = MapProfiles.get_profile(ID)
	for key: String in ["sahne", "minimap", "sinir_karartma"]:
		assert(ResourceLoader.exists(str(p[key])), "dosya yok: %s" % key)
	## kullanıcı 2026-12-16: "dağı falan iptal et orayı dümdüz biyer yap bataklıktaki gibi çitlerle engel yap" -> gök arkası / bulut yok
	assert(not p.has("gok_arka"), "düz harita: uçurum altı gök arkası yok")
	assert(p.get("meta", null) == Meta, "kis_fx metası profilde")
	assert(bool(p.get("ormandan_gelir", false)) and not bool(p.get("denizden_gelir", false)), "yaratıklar sisli ormandan, denizden değil")
	assert(p.get("orman_dogus_geri", Vector2i.ZERO) == Meta.SIS_DOGUS_GERI)
	assert(p["oyun_alani"] == Meta.PLAY_CELLS and p["dogus"] == Meta.SPAWN)
	assert(bool(p.get("soguk", false)) and bool(p.get("kar_yagisi", false)), "Ayaz Dağı iklimi: üşüme + kar")
	assert(bool((p["ozellik"] as Dictionary).get("kis_fx", false)), "ateş ışıkları / ısı noktaları")
	var bosses: Dictionary = p.get("bosslar", {})
	assert(bosses.get(5, []) == ["wendigo1"], "K5 Wendigo")
	assert(bosses.get(10, []) == ["kardes_kilic1", "kardes_ok1", "kardes_buyu1"], "K10 Üç Kardeş")
	var keep: String = GameManager.selected_map
	GameManager.selected_map = ID
	assert(MapProfiles.cold_climate() and MapProfiles.snowfall() and MapProfiles.creatures_from_forest())
	assert(not MapProfiles.creatures_from_sea())
	GameManager.selected_map = keep


func test_summit_walkable_cliffs_and_mist() -> void:
	_setup()
	var forest: TileMapLayer = _layer("Orman parçaları/Orman parçaları")
	var sis: TileMapLayer = _layer("Orman parçaları/Sis ormanı")
	assert(not forest.visible and not sis.visible, "engel katmanları görünmez")
	assert(_layer("ev/Ev").get_used_cells().size() > 20, "ortada ana haritanın evi")
	var play: Rect2i = Meta.PLAY_CELLS
	var seen: Dictionary = _walkable()
	print("KIS_ADA yurunur=%d sis=%d orman=%d" % [seen.size(), sis.get_used_cells().size(), forest.get_used_cells().size()])
	assert(seen.size() > 3000 and seen.size() < 3900, "yürünür düzlük adanın ~%%130'u: %d" % seen.size())
	var kar0: TileMapLayer = _layer("Yer/Kar 0")
	for c: Vector2i in seen.keys():
		assert(play.has_point(c), "oyun alanı dışına sızıldı: %s" % c)
		assert(sis.get_cell_source_id(c) == -1, "çit / orman hücresi yürünür: %s" % c)
		assert(kar0.get_cell_source_id(c) != -1, "yürünür hücre karlı değil: %s" % c)
	var stray: int = 0
	for y in range(play.position.y, play.end.y):
		for x in range(play.position.x, play.end.x):
			var c := Vector2i(x, y)
			if forest.get_cell_source_id(c) == -1 and not TC.call("is_cell_blocked", c) and not seen.has(c):
				stray += 1
	assert(stray == 0, "ulaşılamayan açık cep (doğuş / görev düşer): %d" % stray)
	## düz: dağ / uçurum yüzü yok, tek kar seviyesi; açıklık kapalı çit halkasıyla çevrili, çit + çit dışı orman yalnız oyuncuya kapalı
	for path: String in ["Yer/Uçurum 0", "Yer/Uçurum 1", "Yer/Kar 1", "Yer/Kar ayak 1"]:
		var l := _harita.get_node_or_null(path) as TileMapLayer
		assert(l == null or l.get_used_cells().is_empty(), "düz haritada dağ / uçurum karosu: %s" % path)
	var cit: TileMapLayer = _layer("Çit/Çit")
	_cit8(cit.get_parent().get_parent())
	assert(cit.get_used_cells().size() > 200, "çit halkası: %d" % cit.get_used_cells().size())
	for c: Vector2i in cit.get_used_cells():
		assert(sis.get_cell_source_id(c) != -1 and not seen.has(c), "çit yalnız oyuncuya engel, yürünmez: %s" % c)
		assert(kar0.get_cell_source_id(c) != -1, "çitin altı kar: %s" % c)
	for c: Vector2i in seen.keys():
		for d: Vector2i in SIDES:
			var n: Vector2i = c + d
			assert(seen.has(n) or cit.get_cell_source_id(n) != -1 or TC.call("is_cell_blocked", n), "açıklık çitsiz yerden dışarı açılıyor: %s" % n)
	var ormanda: int = 0
	for path: String in ["Shader Eklenecek/Ağaç 0", "Shader Eklenecek/Ağaç 1"]:
		ormanda += _layer(path).get_used_cells().size()
	assert(ormanda > 2000, "çit dışı sık çam ormanı: %d" % ormanda)
	for path: String in ["Yer/Kar 0"]:
		var mat := _layer(path).material as ShaderMaterial
		assert(mat != null and mat.shader.resource_path == "res://scenes/kis_zemin.gdshader", "kar shader'ı: %s" % path)
	## sis: yürünür hücre sislenmez, çitin 8 hücre dışı sisli
	var img: Image = (load(str(MapProfiles.get_profile(ID)["sinir_karartma"])) as Texture2D).get_image()
	var px: int = Karartma.PX
	for c: Vector2i in seen.keys():
		assert(img.get_pixel(c.x * px + px / 2, c.y * px + px / 2).a == 0.0, "yürünür hücre sisli: %s" % c)
	var sx: int = (TC.call("cell_of", Meta.SPAWN) as Vector2i).x
	var lip: int = -1
	for c: Vector2i in seen.keys():
		if c.x == sx:
			lip = maxi(lip, c.y)
	var mist: float = img.get_pixel(sx * px + px / 2, (lip + 8) * px + px / 2).a
	print("KIS_ADA orman_sisi=%.2f" % mist)
	assert(mist > 0.4, "çit dışı orman sisli: %.2f" % mist)
	_teardown()


func test_creatures_spawn_on_cliffs_and_reach_summit() -> void:
	_setup()
	var forest: TileMapLayer = _layer("Orman parçaları/Orman parçaları")
	var sis: TileMapLayer = _layer("Orman parçaları/Sis ormanı")
	TC.call("ensure", forest)
	var cells: Dictionary = TC.get("_cells")
	var creature_open := func(c: Vector2i) -> bool:
		return forest.get_cell_source_id(c) == -1 and not cells.has(c)
	var creach: Dictionary = _flood(TC.call("cell_of", Meta.SPAWN), creature_open)
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	sp.call("_ensure_forest_points")
	var spawn_cells: Dictionary = sp.get("_forest_spawn_cells")
	print("KIS_ADA yaratik_ulasir=%d dogus_hucresi=%d" % [creach.size(), spawn_cells.size()])
	assert(spawn_cells.size() > 500, "uçurumda / dağda bol doğuş hücresi: %d" % spawn_cells.size())
	for c: Vector2i in spawn_cells.keys():
		assert(sis.get_cell_source_id(c) != -1 and TC.call("is_cell_player_only", c), "doğuş uçurum / dağ bandında değil: %s" % c)
		assert(not cells.has(c), "doğuş gövde / nesne hücresinde: %s" % c)
		assert(creach.has(c), "doğuştan düzlüğe yaratık yolu yok: %s" % c)
		assert(Meta.PLAY_CELLS.has_point(c), "doğuş oyun alanı dışında: %s" % c)
	for _k in range(30):
		var p: Vector2 = sp.call("outside_spawn_point", Meta.SPAWN, 380.0, 700.0)
		assert(p != Vector2.INF, "doğuş noktası bulunur")
		assert(sp.call("forest_spawn_ok", p), "doğuş bandında: %s" % p)
		assert(GameManager.is_position_blocked_by_walls(p), "oyuncu uçuruma / dağa giremez: %s" % p)
	assert(not sp.call("forest_spawn_ok", Meta.SPAWN), "düzlük doğuş bandı değil")
	assert(IslandSafety.call("ensure"), "ada güvenliği kurulur (atılış / ödül uçurumdan düzlüğe)")
	assert(IslandSafety.call("can_land", Meta.SPAWN) and not IslandSafety.call("is_stranded", Meta.SPAWN))
	_teardown()


func test_winter_fx_reads_profile_meta_and_fires_on_summit() -> void:
	var keep: String = GameManager.selected_map
	GameManager.selected_map = ID
	var m: Dictionary = KisFx.meta_constants()
	assert(m.get("HEAT_SOURCES", []) == Meta.HEAT_SOURCES and m.get("LIGHTS", []) == Meta.LIGHTS, "Ayaz Zirvesi'nde kendi ateşleri")
	assert((Meta.HEAT_SOURCES as Array).size() == 3, "3 kamp ateşi")
	GameManager.selected_map = "kis"
	assert(KisFx.meta_constants().get("HEAT_SOURCES", []) == KisMeta.HEAT_SOURCES, "Ayaz Dağı eski metasını okur")
	GameManager.selected_map = keep
	_setup()
	var seen: Dictionary = _walkable()
	for h: Array in Meta.HEAT_SOURCES:
		var c: Vector2i = TC.call("cell_of", h[1])
		var near: bool = false
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				near = near or seen.has(c + Vector2i(dx, dy))
		assert(near, "ateş düzlükte değil: %s" % c)
	_teardown()


func test_no_sky_backdrop() -> void:
	var n: Node2D = Gok.new()
	add_child(n)
	n.call("setup", MapProfiles.get_profile(ID))
	assert(n.get_child_count() == 0, "düz haritada gök arkası kurulmaz")
	n.free()

func _cit8(harita: Node) -> void:
	var fence := harita.get_node("Çit/Çit") as TileMapLayer
	var tasan := harita.get_node_or_null("Çit/Çit taşan") as TileMapLayer
	assert(tasan != null and tasan.material == fence.material, "8 yönlü çitin taşan pikselleri ayrı katmanda, aynı malzemeyle")
	var kinds: Dictionary = {}
	for c: Vector2i in fence.get_used_cells():
		assert(tasan.get_cell_source_id(c) == -1, "hücre iki çit katmanında: %s" % c)
		kinds[fence.get_cell_atlas_coords(c)] = true
	assert(kinds.size() > 10, "çit çapraz parçalı (4 yönlü set 8 karoydu): %d" % kinds.size())
