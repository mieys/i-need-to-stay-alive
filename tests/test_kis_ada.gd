extends Node

## AYAZ ZİRVESİ (kis_ada, 2026-12-05; kullanıcı: "buzların üstünde bir tepede aşağı inilemeyecek şekilde büyük derin uçurumların olduğu biyer
## olsun" + "bir dağın tepesindeymişiz gibi düşün" + "bir dağın üstünde bir kenarındaki düzlükte duruyormuşuz gibi olmalı"; uçurum önizlemesi 3
## onaylandı: "Olur, haritayı yaz"). Gerçek bake üzerinde:
##  - profil + dosyalar; düzlük adanın ~%130'u, hepsi oyun alanında, ulaşılamayan açık cep yok; ortada ana haritanın evi;
##  - güney kenarı 8 karo + sarkıtlı uçurum yüzü, altı boş (gök); uçurum yüzü + dağ "Orman parçaları/Sis ormanı": oyuncuya kapalı, yaratığa açık;
##  - yaratık doğuşu yüzde / dağda, yolu düzlüğe varır; yürünür hücre sislenmez, uçurumun dibi sisli;
##  - kis_fx.gd ışık / ısı noktalarını profilin metasından okur (PLAN TUZAK 1); gök arkası (döşeli, yavaş akan gök + dalgalanan etek bulutları; kameraya bağlı değil) kurulur.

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
	var gok: Dictionary = p.get("gok_arka", {})
	assert(ResourceLoader.exists(str(gok.get("doku", ""))) and ResourceLoader.exists(str(gok.get("bulut", ""))), "gök + bulut dokusu")
	## kullanıcı: kameradan kayan gök "uçan ada" gibi duruyordu -> paralaks yok; sonra "hafif de olsa" hareket -> yavaş akış + küçük dalga
	assert(not gok.has("kayma"), "gök kameraya bağlı kaymaz")
	var hiz: Vector2 = gok.get("suzulme", Vector2.ZERO)
	assert(hiz.length() > 0.0 and hiz.length() <= 4.0, "gök çok yavaş akar: %s" % hiz)
	assert(float(gok.get("salinim", 0.0)) > 0.0 and float(gok.get("salinim", 0.0)) <= 4.0, "etek bulutları hafif dalgalanır")
	assert(p.get("meta", null) == Meta, "kis_fx metası profilde")
	assert(bool(p.get("ormandan_gelir", false)) and not bool(p.get("denizden_gelir", false)), "yaratıklar uçurumdan / dağdan, denizden değil")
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
		assert(sis.get_cell_source_id(c) == -1, "uçurum / dağ hücresi yürünür: %s" % c)
		assert(kar0.get_cell_source_id(c) != -1, "yürünür hücre karlı değil: %s" % c)
	var stray: int = 0
	for y in range(play.position.y, play.end.y):
		for x in range(play.position.x, play.end.x):
			var c := Vector2i(x, y)
			if forest.get_cell_source_id(c) == -1 and not TC.call("is_cell_blocked", c) and not seen.has(c):
				stray += 1
	assert(stray == 0, "ulaşılamayan açık cep (doğuş / görev düşer): %d" % stray)
	## güney uçurumu: doğuşun sütununda düzlüğün son satırının altında 8 karo yüz + sarkıt, sonra BOŞ (gök görünür), hücre herkese engel
	var sx: int = (TC.call("cell_of", Meta.SPAWN) as Vector2i).x
	var lip: int = -1
	for c: Vector2i in seen.keys():
		if c.x == sx:
			lip = maxi(lip, c.y)
	var face: TileMapLayer = _layer("Yer/Uçurum 0")
	for r in range(1, 9):
		var c := Vector2i(sx, lip + r)
		assert(face.get_cell_source_id(c) != -1, "güney uçurum yüzü eksik: %s" % c)
		assert(sis.get_cell_source_id(c) != -1, "uçurum yüzü yalnız oyuncuya kapalı: %s" % c)
	var below := Vector2i(sx, lip + 14)
	for path: String in ["Yer/Uçurum 0", "Yer/Kar 0"]:
		assert(_layer(path).get_cell_source_id(below) == -1, "uçurumun altında karo var (gök görünmeli): %s" % path)
	assert(forest.get_cell_source_id(below) != -1, "uçurumun altı herkese engel")
	## kar katmanları Ayaz Dağı'nın kar shader'ında, yüz katmanı malzemesiz (oyunda renk ayarı takılır)
	for path: String in ["Yer/Kar 0", "Yer/Kar 1", "Yer/Kar ayak 1"]:
		var mat := _layer(path).material as ShaderMaterial
		assert(mat != null and mat.shader.resource_path == "res://scenes/kis_zemin.gdshader", "kar shader'ı: %s" % path)
	assert(_layer("Yer/Uçurum 1").get_used_cells().size() > 100, "kuzeyde dağ duvarı yüzleri")
	## kullanıcı: "katman katman artışı sevmedim direk tek bir dikey artış olsun" -> dağ tek seviye, basamak katmanı yok
	assert(_harita.get_node_or_null("Yer/Kar 2") == null and _harita.get_node_or_null("Yer/Uçurum 2") == null, "dağ tek dik duvar")
	## sis: yürünür hücre sislenmez, uçurum dibi sisli
	var img: Image = (load(str(MapProfiles.get_profile(ID)["sinir_karartma"])) as Texture2D).get_image()
	var px: int = Karartma.PX
	for c: Vector2i in seen.keys():
		assert(img.get_pixel(c.x * px + px / 2, c.y * px + px / 2).a == 0.0, "yürünür hücre sisli: %s" % c)
	var mist: float = img.get_pixel(sx * px + px / 2, (lip + 12) * px + px / 2).a
	print("KIS_ADA ucurum_dibi_sis=%.2f" % mist)
	assert(mist > 0.4, "uçurum dibi sisli: %.2f" % mist)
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


func test_sky_backdrop() -> void:
	var n: Node2D = Gok.new()
	add_child(n)
	n.call("setup", MapProfiles.get_profile(ID))
	var gok := n.get_node_or_null("Gok") as Sprite2D
	assert(gok != null and gok.z_index < -1 and not gok.z_as_relative, "gök haritanın en alt katmanının altında")
	assert(gok.texture_repeat == CanvasItem.TEXTURE_REPEAT_ENABLED, "gök dokusu döşenir")
	## kullanıcı: kayan / süzülen bulutlar "uçan ada" gibi duruyordu -> gök ve bulutlar dünyaya sabit, kare başına iş yok
	assert(not n.is_processing(), "hareket shader'da, kare başına betik işi yok")
	var gm := gok.material as ShaderMaterial
	assert(gm != null, "gök akış shader'ı")
	var v: Vector2 = gm.get_shader_parameter("suzulme")
	var donus: float = float(ProjectSettings.get_setting("rendering/limits/time/time_rollover_secs", 3600.0))
	assert(is_equal_approx(fposmod(absf(v.x) * donus, 512.0), 0.0) or is_equal_approx(fposmod(absf(v.x) * donus, 512.0), 512.0),
		"akış TIME rollover'ında dikişsiz: %s" % v)
	var alan: Rect2i = Meta.PLAY_CELLS
	var kapsam := Rect2(gok.position, gok.region_rect.size)
	assert(kapsam.grow(-1000.0).encloses(Rect2(Vector2(alan.position) * 16.0, Vector2(alan.size) * 16.0)), "gök haritayı bol taşar")
	var clouds: int = 0
	for c: Node in n.get_children():
		if c is Sprite2D and (c as Sprite2D).region_enabled and c != gok:
			clouds += 1
			assert((c as Sprite2D).z_index > Karartma.Z and (c as Sprite2D).material != null, "etek bulutu sisin önünde, dalgalanır")
	assert(clouds == (Meta.ETEK_BULUT as Array).size() and clouds > 20, "etek bulutları: %d" % clouds)
	n.free()
	var empty: Node2D = Gok.new()
	add_child(empty)
	empty.call("setup", MapProfiles.get_profile("bataklik_ada"))
	assert(empty.get_child_count() == 0, "gök arkası olmayan haritada boş")
	empty.free()
	assert((load("res://scripts/main.gd") as GDScript).source_code.contains("gok_arka.gd"), "main.gd gök arkasını kurar")
