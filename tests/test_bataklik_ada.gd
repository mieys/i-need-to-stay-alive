extends Node

## SİSLİ BATAKLIK (bataklik_ada, 2026-12-04; kullanıcı: "mini bataklık adanın %130u ... dışı geçilemeyen ağaçlarla kaplı ... ağaçlarda sis ...
## sınır çitlerle kapatılacak"; seçimler: "B - kıvrılan dere" + yaratıklar "sisli ormandan"). Gerçek bake üzerinde:
##  - profil + dosyalar; açıklık ada boyunun ~%130'u, hepsi oyun alanında, ulaşılamayan açık cep yok; ortada ana haritanın evi;
##  - çit + açıklığın dışı "Orman parçaları/Sis ormanı": oyuncuya (ve ada güvenliğine) kapalı, yaratık ızgarasına (_cells) açık;
##  - yaratık doğuşu sisli ormanda, yaratık yolu açıklığa varır; dere yürünür; yürünür hücre sislenmez, ormanın derini sisli.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/bataklik_ada_meta.gd")
const Karartma: GDScript = preload("res://scripts/sinir_karartma.gd")
const TC: GDScript = preload("res://scripts/terrain_collision.gd")
const IslandSafety: GDScript = preload("res://scripts/island_safety.gd")
const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")

const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var _prev_map: String = ""
var _harita: Node = null


func _setup(map_id: String = "bataklik_ada") -> void:
	_prev_map = GameManager.selected_map
	GameManager.selected_map = map_id
	_harita = (load(str(MapProfiles.get_profile("bataklik_ada")["sahne"])) as PackedScene).instantiate()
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


func _forest() -> TileMapLayer:
	return _harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer


func _sis() -> TileMapLayer:
	return _harita.get_node("Orman parçaları/Sis ormanı") as TileMapLayer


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


func test_profile_files_and_flags() -> void:
	assert(MapProfiles.is_selectable("bataklik_ada"), "seçim ekranında")
	var p: Dictionary = MapProfiles.get_profile("bataklik_ada")
	for key: String in ["sahne", "minimap", "su_maskesi", "sinir_karartma"]:
		assert(ResourceLoader.exists(str(p[key])), "dosya yok: %s" % key)
	assert(bool(p.get("ormandan_gelir", false)) and not bool(p.get("denizden_gelir", false)), "yaratıklar sisli ormandan, denizden değil")
	assert(bool(p.get("su_yurunur", false)) and bool(p.get("bataklik_tehlike", false)), "bataklık suyu yürünür + tehlikeleri")
	assert(p.get("orman_dogus_geri", Vector2i.ZERO) == Meta.SIS_DOGUS_GERI)
	assert(p["oyun_alani"] == Meta.PLAY_CELLS and p["dogus"] == Meta.SPAWN)
	var bosses: Dictionary = p.get("bosslar", {})
	assert(bosses.get(5, []) == ["ucansetan1"] and bosses.get(10, []) == ["banshee1"], "K5 Uçan Şeytan + K10 Banshee")
	assert(not (p["ozellik"] as Dictionary).has("bataklik_fx"), "Kara Bataklık'ın meta'sını okuyan bataklik_fx bu haritada yok (PLAN tuzak 1)")
	var keep: String = GameManager.selected_map
	GameManager.selected_map = "bataklik_ada"
	assert(MapProfiles.creatures_from_forest() and MapProfiles.creatures_from_outside() and not MapProfiles.creatures_from_sea())
	for other: String in ["ana", "dort_kose", "col_ada", "bataklik"]:
		GameManager.selected_map = other
		assert(not MapProfiles.creatures_from_forest(), "yalnız Sisli Bataklık ormandan: %s" % other)
	GameManager.selected_map = keep


func test_clearing_fence_and_fog() -> void:
	_setup()
	var forest: TileMapLayer = _forest()
	var sis: TileMapLayer = _sis()
	TC.call("ensure", forest)
	var play: Rect2i = Meta.PLAY_CELLS
	var spawn_cell: Vector2i = TC.call("cell_of", Meta.SPAWN)
	assert(play.has_point(spawn_cell), "doğuş oyun alanında")
	assert((_harita.get_node("ev/Ev") as TileMapLayer).get_used_cells().size() > 20, "ortada ana haritanın evi")
	assert(not forest.visible and not sis.visible, "engel katmanları görünmez")
	## oyuncu: island_safety._is_open ile aynı kural (orman duvarı + gövde / su / sisli orman)
	var open := func(c: Vector2i) -> bool:
		return forest.get_cell_source_id(c) == -1 and not TC.call("is_cell_blocked", c)
	assert(open.call(spawn_cell), "doğuş açık hücrede")
	var seen: Dictionary = _flood(spawn_cell, open)
	print("BATAKLIK_ADA yurunur=%d sis=%d cit=%d" % [seen.size(), sis.get_used_cells().size(), (_harita.get_node("Çit/Çit") as TileMapLayer).get_used_cells().size()])
	assert(seen.size() > 2600 and seen.size() < 3800, "yürünür alan adanın ~%%130'u: %d" % seen.size())
	for c: Vector2i in seen.keys():
		assert(play.has_point(c), "oyun alanı dışına sızıldı: %s" % c)
		assert(sis.get_cell_source_id(c) == -1, "sisli orman hücresi yürünür: %s" % c)
	var stray: int = 0
	for y in range(play.position.y, play.end.y):
		for x in range(play.position.x, play.end.x):
			var c := Vector2i(x, y)
			if open.call(c) and not seen.has(c):
				stray += 1
	assert(stray == 0, "ulaşılamayan açık cep (doğuş / görev düşer): %d" % stray)
	## çit: sisli ormanda (oyuncu geçemez, yaratık geçer), açıklığı çepeçevre sarar
	var fence := _harita.get_node("Çit/Çit") as TileMapLayer
	var fence_cells: Array[Vector2i] = fence.get_used_cells()
	assert(fence_cells.size() > 200, "çit açıklığı sarar: %d" % fence_cells.size())
	for c: Vector2i in fence_cells:
		assert(sis.get_cell_source_id(c) != -1 and TC.call("is_cell_player_only", c), "çit hücresi sisli ormanda değil: %s" % c)
		assert(not seen.has(c), "çit yürünür: %s" % c)
	## madde 966: çamur parçalı + doğal (kullanıcı "bataklıkta hiç çamur v.s yok"): açıklığın ~%26 köşesi çamur (eskisi ~%9); tam çamur
	## hücresi = Zemin Çimen karosu olmayan kara hücresi
	var grass := _harita.get_node("Yer/Zemin Çimen") as TileMapLayer
	var water_l := _harita.get_node("Su/Su") as TileMapLayer
	var mud_n := 0
	for c: Vector2i in seen.keys():
		if grass.get_cell_source_id(c) == -1 and water_l.get_cell_source_id(c) == -1:
			mud_n += 1
	var mud_k: float = float(mud_n) / float(seen.size())
	print("BATAKLIK_ADA tam çamur hücresi %d (%%%.0f)" % [mud_n, mud_k * 100.0])
	assert(mud_k > 0.10 and mud_k < 0.40, "çamur payı: %.2f" % mud_k)
	_cit8(_harita)
	## madde 965: bataklık çiti shader'ı (ıslak koyu ahşap + bölgesel rastgele yosun; kullanıcı prototipten "E2: bölgesel" seçti)
	var fmat := fence.material as ShaderMaterial
	assert(fmat != null and fmat.shader != null and fmat.shader.resource_path == "res://shaders/bataklik_cit.gdshader", "bataklık çiti shader'ı")
	assert(not fmat.shader.code.contains("uniform int stil"), "prototip stil seçimi kalmadı (E2 sabit)")
	## kullanıcı 2026-12-04 "çitler suya girmiş": çit hiçbir su / kıyı karosunda değil
	var water := _harita.get_node("Su/Su") as TileMapLayer
	var shore := _harita.get_node("Su/Su ayrıntılar 2") as TileMapLayer
	var wet_cell := func(c: Vector2i) -> bool:
		return water.get_cell_source_id(c) != -1 or shore.get_cell_source_id(c) != -1
	for c: Vector2i in fence_cells:
		assert(water.get_cell_source_id(c) == -1, "çit suyun içinde: %s" % c)
	## açıklık ile sisli orman arasında hep çit; tek boşluk derenin halkayı DİK kestiği kısa geçit (su / kıyı hücresi, görünmez engel)
	var fence_set: Dictionary = {}
	for c: Vector2i in fence_cells:
		fence_set[c] = true
	var gap: Dictionary = {}
	for c: Vector2i in seen.keys():
		for d: Vector2i in SIDES:
			var n: Vector2i = c + d
			if sis.get_cell_source_id(n) != -1 and not fence_set.has(n):
				assert(wet_cell.call(n), "açıklık çitsiz sisli ormana değiyor (dere geçidi değil): %s -> %s" % [c, n])
				gap[n] = true
	print("BATAKLIK_ADA dere gecidi %d hucre" % gap.size())
	assert(gap.size() > 0 and gap.size() <= 12, "dere geçidi kısa (dik kesiş): %d" % gap.size())
	var wet: int = 0
	for c: Vector2i in water.get_used_cells():
		if seen.has(c):
			wet += 1
	assert(wet > 40, "açıklıkta yürünür dere: %d hücre" % wet)
	## sis: yürünür hücre sislenmez, ormanın derini sisli (ağaçlar seçilir: tam örtü değil)
	var img: Image = (load(str(MapProfiles.get_profile("bataklik_ada")["sinir_karartma"])) as Texture2D).get_image()
	var px: int = Karartma.PX
	for c: Vector2i in seen.keys():
		assert(img.get_pixel(c.x * px + px / 2, c.y * px + px / 2).a == 0.0, "yürünür hücre sisli: %s" % c)
	var deep: Color = img.get_pixel((play.position.x - 12) * px + px / 2, (play.position.y + play.size.y / 2) * px + px / 2)
	var deep_in: Color = img.get_pixel((play.position.x + 2) * px + px / 2, (play.position.y + 2) * px + px / 2)
	print("BATAKLIK_ADA sis derin=%.2f ic_kose=%.2f" % [deep.a, deep_in.a])
	assert(deep.a > 0.4 and deep.a < 0.7 and deep.g >= deep.r, "çerçeve ormanı yeşilimsi sisle örtülü, ağaçlar seçilir")
	assert(deep_in.a > 0.2, "oyun alanının köşesindeki sisli orman da sisli")
	_teardown()


## madde 966 (kullanıcı 2026-12-04 prototiplerden seçti): çamur = kullanıcının verdiği doku ("U1 hafif umbra"), çimen = ADANIN (Dört Köşe)
## "Örnek çayır" deseni bataklık tonunda ("G3 koyu zeytin"); kıyı karoları da aynı çimen malzemesinde (yoksa dere boyunca açık şerit kalıyordu)
func test_ground_mud_texture_and_island_grass() -> void:
	_setup()
	var mud := _harita.get_node("Yer/Zemin Toprak") as TileMapLayer
	var mm := mud.material as ShaderMaterial
	assert(mm != null and mm.shader.resource_path == "res://scenes/bataklik_zemin.gdshader", "çamur: bataklık zemin shader'ı")
	assert(mm.get_shader_parameter("camur_dokulu") == true, "çamur dokusu açık")
	var tex := mm.get_shader_parameter("camur_doku") as Texture2D
	assert(tex != null and tex.resource_path == "res://assets/map/bataklik_ada_camur.png", "çamur dokusu kullanıcının dokusu")
	var cm := (_harita.get_node("Yer/Zemin Çimen") as TileMapLayer).material as ShaderMaterial
	assert(cm != null and cm.shader.resource_path == "res://scenes/bataklik_ada_cimen.gdshader", "çimen: adanın çimen deseni")
	assert(int(cm.get_shader_parameter("cim_stil")) == 1 and cm.get_shader_parameter("cim_zeytin") == true, "Örnek çayır + zeytin maskesi")
	assert((cm.get_shader_parameter("cim_renk_donus") as Vector3).is_equal_approx(Vector3(92.0, 0.5, 1.08)), "G3 koyu zeytin tonu")
	assert((_harita.get_node("Su/Su ayrıntılar 2") as TileMapLayer).material == cm, "kıyı çimeni de aynı malzeme")
	assert(cm.shader.code.contains("sb_set_su_orani"), "kıyının su pikselleri çimen desenine girmez (bulanık su)")
	## yosun lekeleri + saklanma çalılığı da aynı palette (malzemesizken soluk kare yama); çalılığın sallanan malzemesi ayarları taşır
	for yol: String in ["Yer/Leke", "Orman parçaları/Saklanma Çalılığı"]:
		assert((_harita.get_node(yol) as TileMapLayer).material == cm, "%s çimen malzemesinde" % yol)
	assert((load("res://scenes/saklanma_calilik.gdshader") as Shader).code.contains("cim_renk_esle"), "çalılık shader'ı renk eşler")
	assert((load("res://scripts/hide_brush_visual.gd") as GDScript).source_code.contains("cim_renk_esle"), "sallanan çalılık ayarı taşır")
	_teardown()


func test_creatures_spawn_in_fog_and_reach_clearing() -> void:
	_setup()
	var forest: TileMapLayer = _forest()
	var sis: TileMapLayer = _sis()
	TC.call("ensure", forest)
	var cells: Dictionary = TC.get("_cells")
	var spawn_cell: Vector2i = TC.call("cell_of", Meta.SPAWN)
	## yaratık ızgarası: orman duvarı + gövde / nesne (_cells); sisli orman ve çit AÇIK
	var creature_open := func(c: Vector2i) -> bool:
		return forest.get_cell_source_id(c) == -1 and not cells.has(c)
	var creach: Dictionary = _flood(spawn_cell, creature_open)
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	sp.call("_ensure_forest_points")
	var spawn_cells: Dictionary = sp.get("_forest_spawn_cells")
	print("BATAKLIK_ADA yaratik_ulasir=%d dogus_hucresi=%d" % [creach.size(), spawn_cells.size()])
	assert(spawn_cells.size() > 500, "sisli ormanda bol doğuş hücresi: %d" % spawn_cells.size())
	var depth: Vector2i = Meta.SIS_DOGUS_GERI
	for c: Vector2i in spawn_cells.keys():
		assert(sis.get_cell_source_id(c) != -1 and TC.call("is_cell_player_only", c), "doğuş sisli ormanda değil: %s" % c)
		assert(not cells.has(c), "doğuş gövde / nesne hücresinde: %s" % c)
		assert(creach.has(c), "doğuştan açıklığa yaratık yolu yok: %s" % c)
		for dy in range(-depth.x + 1, depth.x):
			for dx in range(-depth.x + 1, depth.x):
				var n: Vector2i = c + Vector2i(dx, dy)
				assert(sis.get_cell_source_id(n) != -1 or forest.get_cell_source_id(n) != -1, "doğuş çite / açıklığa çok yakın: %s" % c)
	## spawner yolu: oyuncuya [lo, hi] uzaklıkta sisli ormandan; dalga / kuşatma noktası (outside_spawn_point) da aynı kaynaktan
	for _k in range(30):
		var p: Vector2 = sp.call("outside_spawn_point", Meta.SPAWN, 380.0, 700.0)
		assert(p != Vector2.INF, "doğuş noktası bulunur")
		assert(sp.call("forest_spawn_ok", p), "doğuş sisli orman bandında: %s" % p)
		var d: float = p.distance_to(Meta.SPAWN)
		assert(d >= 370.0 and d <= 710.0, "doğuş uzaklığı: %.1f" % d)
		assert(GameManager.is_position_blocked_by_walls(p), "oyuncu sisli ormana giremez: %s" % p)
	assert(not sp.call("forest_spawn_ok", Meta.SPAWN), "açıklık doğuş bandı değil")
	_teardown()


func test_rooted_plant_boss_stays_inside_the_fence() -> void:
	var BossKit: GDScript = load("res://scripts/gonca_boss.gd")
	_setup()
	var prev_scene: Node = get_tree().current_scene
	get_tree().current_scene = self
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	var main: Dictionary = {}
	assert(IslandSafety.call("ensure"))
	main = IslandSafety.get("_main")
	var centers: Array[Vector2] = [Meta.SPAWN]
	var landings: PackedVector2Array = IslandSafety.get("_landings")
	for i in range(0, landings.size(), maxi(1, landings.size() / 12)):
		centers.append(landings[i])
	for c: Vector2 in centers:
		for _k in range(8):
			var p: Vector2 = sp.call("_spawn_position_for", "gonca1", c, true)
			assert(main.has(TC.call("cell_of", p)), "yürüyemeyen boss oyuncunun gezdiği alanda doğar: %s" % p)
			assert(not GameManager.is_position_blocked_by_walls(p) and not GameManager.is_position_blocked_by_terrain(p), "kuru, açık zemin: %s" % p)
			assert(p.distance_to(c) > 150.0, "oyuncunun dibinde doğmaz: %.0f" % p.distance_to(c))
			var d: Vector2 = sp.call("rooted_spawn_point", c, 160.0, 260.0)
			assert(main.has(TC.call("cell_of", d)), "test panelinden de çitin içinde: %s" % d)
	for from: Vector2 in landings:
		for i in range(8):
			var to: Vector2 = BossKit.call("free_landing", from, from + Vector2.from_angle(float(i) * PI / 4.0) * 300.0)
			assert(main.has(TC.call("cell_of", to)), "tohum çitin dışına düşmez: %s" % to)
	assert(sp.call("forest_spawn_ok", sp.call("_spawn_position_for", "banshee1", Meta.SPAWN, true)), "yürüyen boss yine sisli ormandan gelir")
	var filiz: Node2D = sp.call("_spawn_creature", "filiz1", landings[0], 778101)
	var root: Vector2 = BossKit.call("keep_rooted", filiz, Vector2.INF)
	assert(root == landings[0], "içerideki Filiz yerinde kalır")
	filiz.call("teleport_to", TC.call("cell_center", _sis().get_used_cells()[0]))
	BossKit.call("keep_rooted", filiz, root)
	assert(filiz.global_position.distance_to(root) < 1.0, "çitin dışına itilen Filiz köküne döner")
	filiz.free()
	sp.free()
	get_tree().current_scene = prev_scene
	_teardown()


func test_island_safety_treats_fog_forest_as_sea() -> void:
	_setup()
	assert(IslandSafety.call("ensure"), "Sisli Bataklık'ta ada güvenliği kurulur")
	assert(IslandSafety.call("can_land", Meta.SPAWN) and not IslandSafety.call("is_stranded", Meta.SPAWN))
	var main: Dictionary = IslandSafety.get("_main")
	assert(main.size() > 2600, "ana alan açıklık: %d" % main.size())
	var sis: TileMapLayer = _sis()
	var checked: int = 0
	for c: Vector2i in sis.get_used_cells():
		if checked >= 200:
			break
		var p: Vector2 = TC.call("cell_center", c)
		assert(not IslandSafety.call("can_land", p), "atılış sisli ormanda biter: %s" % c)
		assert(IslandSafety.call("is_stranded", p), "sisli ormana itilen oyuncu / düşen ödül kurtarılır: %s" % c)
		checked += 1
	## açıklığın kenarından ormana atılış kırpılır
	var clipped: int = 0
	for from: Vector2 in IslandSafety.get("_landings") as PackedVector2Array:
		for i in range(8):
			var to: Vector2 = from + Vector2.from_angle(float(i) * PI / 4.0) * 128.0
			var end: Vector2 = IslandSafety.call("safe_dash_end", from, to)
			assert(IslandSafety.call("can_land", end), "atılış açıklıkta biter: %s -> %s" % [from, to])
			if end != to:
				clipped += 1
	assert(clipped > 0, "kenardan ormana atılışlar kırpılıyor")
	_teardown()


func test_border_fog_sprite() -> void:
	var s: Sprite2D = Karartma.create(MapProfiles.get_profile("bataklik_ada"))
	assert(s != null and s.texture != null and not s.centered and s.scale == Vector2.ONE * (16.0 / Karartma.PX), "Sisli Bataklık'ta orman sisi")
	assert(s.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR and s.z_index > 3, "yumuşak, ağaç/oyuncu katmanlarının üstünde")
	s.free()

func _cit8(harita: Node) -> void:
	var fence := harita.get_node("Çit/Çit") as TileMapLayer
	var tasan := harita.get_node_or_null("Çit/Çit taşan") as TileMapLayer
	assert(tasan != null and tasan.material == fence.material, "8 yönlü çitin taşan pikselleri ayrı katmanda, aynı malzemeyle")
	var kinds: Dictionary = {}
	for c: Vector2i in fence.get_used_cells():
		assert(tasan.get_cell_source_id(c) == -1, "hücre iki çit katmanında: %s" % c)
		kinds[fence.get_cell_atlas_coords(c)] = true
	assert(kinds.size() > 10, "çit çapraz parçalı (4 yönlü set 8 karoydu): %d" % kinds.size())
