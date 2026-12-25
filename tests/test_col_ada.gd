extends Node

## ÇÖL YARIMADASI (col_ada, madde 936/937): profil + pişmiş sahne + doğuş karada + ulaşılamayan açık kum yok (adacıktan doğuş olmasın) +
## ortada ana haritanın evi + seçim ekranında (ada ile birlikte). Madde 938: koy yok (kiteleme) + geçilmez anakara kararır, yürünür alan kararmaz.
## Madde 942: kuzeye giden yol + ağzında zafer kapısı (kapalıyken yol kapalı, açılınca yol oyun alanının üst kenarına dek konvoy genişliğinde). Madde 943: yolda taş şerit. Madde 944: çöl tonlu çit shader'ı. Madde 945: turuncu kum + çapraz dalga deseni. Madde 947: kıyıya yakın çimen yamaları. Madde 948: adanın çimen shader'ı.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/col_ada_meta.gd")
const Karartma: GDScript = preload("res://scripts/sinir_karartma.gd")
const ZaferKapisi: GDScript = preload("res://scripts/zafer_kapisi.gd")


func test_profile_and_spawn_on_reachable_sand() -> void:
	assert(MapProfiles.is_selectable("col_ada"), "seçim ekranında (madde 937)")
	var p: Dictionary = MapProfiles.get_profile("col_ada")
	assert(ResourceLoader.exists(str(p["sahne"])) and ResourceLoader.exists(str(p["minimap"])) and ResourceLoader.exists(str(p["su_maskesi"])))
	assert(bool(p.get("denizden_gelir", false)) and bool(p.get("kum_firtinasi", false)), "ada + çöl bayrakları")
	assert(bool((p["ozellik"] as Dictionary).get("ev_acilisi", false)) and not (p["ozellik"] as Dictionary).has("col_fx"), "ev açılışı var, Altın Kumlar'ın küre ışığı yok")
	var play: Rect2i = p["oyun_alani"]
	assert(play == Meta.PLAY_CELLS)
	var spawn_cell := Vector2i(int(Meta.SPAWN.x) / 16, int(Meta.SPAWN.y) / 16)
	assert(play.has_point(spawn_cell), "doğuş oyun alanında")
	var harita: Node = (load(str(p["sahne"])) as PackedScene).instantiate()
	add_child(harita)
	var water := harita.get_node("Su/Su") as TileMapLayer
	var sand := harita.get_node("Yer/Zemin Toprak") as TileMapLayer
	var wall := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	assert((harita.get_node("ev/Ev") as TileMapLayer).get_used_cells().size() > 20, "ortada ana haritanın evi")
	var open := func(c: Vector2i) -> bool:
		return sand.get_cell_source_id(c) != -1 and wall.get_cell_source_id(c) == -1 and water.get_cell_source_id(c) == -1
	assert(open.call(spawn_cell), "doğuş açık kumda")
	var flood := func(passable: Callable) -> Dictionary:
		var out: Dictionary = {spawn_cell: true}
		var stack: Array[Vector2i] = [spawn_cell]
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nc: Vector2i = c + d
				if not out.has(nc) and passable.call(nc):
					out[nc] = true
					stack.append(nc)
		return out
	## kapı KAPALI (TMX olduğu gibi) ve AÇIK (zafer_kapisi.gd'nin sileceği kanat hücreleri geçilir) iki flood
	var gate_node: Node = ZaferKapisi.create(harita, p)
	assert(gate_node != null, "çöl yarımadasında zafer kapısı katmanı (madde 942)")
	harita.add_child(gate_node)
	var gate: Array[Vector2i] = gate_node.call("gate_cells")
	assert(gate.size() >= 5, "kapı kanadı konvoy genişliğinde: %d" % gate.size())
	for c: Vector2i in gate:
		assert(wall.get_cell_source_id(c) != -1, "kapı kapalıyken kanat duvarda: %s" % c)
	## kilitli hücreler (kanat + yol) duvarda, sınır duvarından ayrı karoyla; kapalıyken yol açık bir cep DEĞİL (görev / doğuş düşmesin)
	var locked: Array[Vector2i] = gate_node.call("locked_cells")
	assert(locked.size() > gate.size() + 80, "kapı + yol kilitli: %d" % locked.size())
	var wall_count: int = wall.get_used_cells().size()
	var seen: Dictionary = flood.call(open)
	var seen_open: Dictionary = flood.call(func(c: Vector2i) -> bool: return open.call(c) or (locked.has(c) and sand.get_cell_source_id(c) != -1))
	var road: Array[Vector2i] = []
	for c: Vector2i in seen_open.keys():
		if not seen.has(c) and not gate.has(c):
			road.append(c)
			assert(play.has_point(c), "yol oyun alanı dışına açılmaz: %s" % c)
	assert(road.size() > 80, "kapının arkasında yol: %d hücre" % road.size())
	var rows: Dictionary = {}
	for c: Vector2i in road:
		rows[c.y] = int(rows.get(c.y, 0)) + 1
	assert(rows.has(play.position.y), "yol oyun alanının kuzey kenarına ulaşır")
	for y: int in rows.keys():
		assert(int(rows[y]) >= 5, "yol konvoy genişliğinde (5+ hücre): satır %d = %d" % [y, int(rows[y])])
	var stray := 0
	for c: Vector2i in sand.get_used_cells():
		if open.call(c) and not seen_open.has(c):
			stray += 1
	assert(stray == 0, "ulaşılamayan açık kum (adacık / anakara cebi) doğuş yeri olur: %d" % stray)
	assert(seen.size() > 2000 and seen.size() < 3600, "yürünür alan ada boyunda (±%%30): %d" % seen.size())
	## yarımada: ulaşılan alan oyun alanının içinde (anakara kapalı, oyun alanı dışına sızılmaz)
	for c: Vector2i in seen.keys():
		assert(play.has_point(c), "oyun alanı dışına sızıldı: %s" % c)
	## madde 938: yürünür hiçbir hücre perdelenmez; kapalı anakaranın derini kum perdesinde
	var img: Image = (load(str(p["sinir_karartma"])) as Texture2D).get_image()
	var px: int = Karartma.PX
	for c: Vector2i in seen.keys():
		assert(img.get_pixel(c.x * px + px / 2, c.y * px + px / 2).a == 0.0, "yürünür hücre kararmış: %s" % c)
	for c: Vector2i in road:
		assert(img.get_pixel(c.x * px + px / 2, c.y * px + px / 2).a == 0.0, "yol kararmış: %s" % c)
	var deep: Color = img.get_pixel(play.position.x * px + px / 2, 2 * px)
	assert(deep.a > 0.55 and deep.r > 0.7 and deep.r > deep.b, "anakaranın içi kum perdesiyle örtülü (açık toz rengi)")
	## madde 940: yarımada-anakara sınırı ahşap çit ("Çit/Çit"): her çit hücresi görünmez engelde (içinden geçilmez) ve çitin arkasında
	## (aynı sütunda kuzeyinde) yürünür hücre yok - basamaklarda / uçlarda boşluk kalırsa flood oradan anakaraya sızar
	var fence := harita.get_node("Çit/Çit") as TileMapLayer
	var fmax: Dictionary = {}
	var fence_cells: Array[Vector2i] = fence.get_used_cells()
	fence_cells.append_array((harita.get_node("Çit/Kapı") as TileMapLayer).get_used_cells()) ## kapalı kapı da çit (kanatlar duvarda)
	for c: Vector2i in fence_cells:
		assert(wall.get_cell_source_id(c) != -1, "çit hücresi engelsiz: %s" % c)
		fmax[c.x] = maxi(int(fmax.get(c.x, -1)), c.y)
	assert(fmax.size() > 60, "çit sınır boyunca: %d sütun" % fmax.size())
	## madde 945: turuncu kum - zemin malzemesi çapraz dalga stili + turuncu taban, kum süsleri / filiz aynı malzemede, karolar turuncu kopyalardan
	var gmat := (harita.get_node("Yer/Zemin Toprak") as CanvasItem).material as ShaderMaterial
	assert(gmat != null and int(gmat.get_shader_parameter("kum_stil")) == 1, "çöl yarımadası kumu çapraz dalga stilinde")
	assert((gmat.get_shader_parameter("kum_taban") as Color).is_equal_approx(Color8(209, 151, 95)), "yumuşatılmış turuncu düz kum tabanı")
	for path: String in ["Yer/Kum süsleri", "Yer/Filiz", "Su/Su ayrıntılar 2"]:
		assert((harita.get_node(path) as CanvasItem).material == gmat, "kum deseni zeminle aynı: %s" % path)
	var src := sand.tile_set.get_source(sand.get_cell_source_id(spawn_cell)) as TileSetAtlasSource
	assert(src.texture.resource_path.contains("col_ada_kum"), "kum karosu turuncu kopyadan: %s" % src.texture.resource_path)
	## madde 947: kıyıya yakın birkaç çimen yaması (setin kendi çöl çimeni), denize değmez (arada kum plajı), hepsi yürünür burunda
	var cim := harita.get_node("Yer/Zemin Çimen") as TileMapLayer
	assert(cim.get_used_cells().size() > 120, "kıyıda çimen yamaları: %d" % cim.get_used_cells().size())
	for c: Vector2i in cim.get_used_cells():
		assert(water.get_cell_source_id(c) == -1, "çimen denizde: %s" % c)
		assert(play.has_point(c) and not fmax.has(c.x) or c.y > int(fmax.get(c.x, -1)), "çimen çitin arkasında: %s" % c)
	## madde 948: kıyı çimeni Dört Köşe adasının çimen shader'ında (örnek çayır), çöl setinin zeytin tabanıyla
	var cmat := cim.material as ShaderMaterial
	assert(cmat != null and cmat.shader.resource_path == "res://scenes/çimen yaprak.gdshader", "kıyı çimeni adanın çimen shader'ında")
	assert(bool(cmat.get_shader_parameter("cim_zeytin")) and (cmat.get_shader_parameter("cim_taban") as Color).is_equal_approx(Color8(175, 160, 70)), "zeytin çimeni maskesi + taban")
	## madde 949: çöl rengi (saman yeşili)
	assert((cmat.get_shader_parameter("cim_renk_donus") as Vector3).is_equal_approx(Vector3(100.3253, 0.7866, 1.5463)), "kıyı çimeni saman yeşili dönüşümü")
	assert(int(p.get("cimen_stil", 0)) == 1, "profil çimen stili 1 (map_color_grade cim_stil'i buradan yazar)")
	## çimen karosunda setin kendi düz çimeni (#afa046) var: turuncu kopyalara boyanmadı (madde 945'in sınıflandırıcısı çimeni ayırır)
	var olive: int = 0
	var c0: Vector2i = cim.get_used_cells()[0]
	var csrc := cim.tile_set.get_source(cim.get_cell_source_id(c0)) as TileSetAtlasSource
	var cimg: Image = csrc.texture.get_image()
	assert(cimg != null, "çimen dokusu okunur")
	for iy: int in range(cimg.get_height()):
		for ix: int in range(cimg.get_width()):
			var pc: Color = cimg.get_pixel(ix, iy)
			if pc.a > 0.9 and absf(pc.r - 175.0 / 255.0) < 0.01 and absf(pc.g - 160.0 / 255.0) < 0.01 and absf(pc.b - 70.0 / 255.0) < 0.01:
				olive += 1
	assert(olive > 4000, "çimen setin kendi renginde (#afa046) kaldı: %d piksel" % olive)
	_cit8(harita)
	## madde 944: çitler çöl tonunda (shaders/col_cit.gdshader; ana evin mavi raylı çiti çölde sırıtıyordu)
	for path: String in ["Çit/Çit", "Çit/Kapı"]:
		var fmat := (harita.get_node(path) as CanvasItem).material as ShaderMaterial
		assert(fmat != null and fmat.shader != null and fmat.shader.resource_path == "res://shaders/col_cit.gdshader", "çöl çiti shader'ı: %s" % path)
	## madde 943: kuzey yolunda taş şerit ("Yer/Yol"): kenar çitine binmez, kapının güneyinde buruna taşan ucu yürünür kumda
	var tas := harita.get_node("Yer/Yol") as TileMapLayer
	assert(tas.get_used_cells().size() > 200, "kuzey yolunda taş şerit: %d" % tas.get_used_cells().size())
	var south: int = 0
	for c: Vector2i in tas.get_used_cells():
		assert(fence.get_cell_source_id(c) == -1, "taş yol çite biniyor: %s" % c)
		if c.y > gate[0].y:
			south += 1
			assert(seen.has(c), "kapı önündeki taş yol yürünür kumda: %s" % c)
	assert(south > 10, "taş yol kapının önüne taşar: %d" % south)
	for c: Vector2i in seen.keys():
		assert(not fmax.has(c.x) or c.y > int(fmax[c.x]), "çitin arkasında yürünür hücre: %s" % c)
	## zafer: açıcı kanatları duvardan siler, kapı katmanını gizler; direkler duvar kalır
	gate_node.call("open")
	for c: Vector2i in locked:
		assert(wall.get_cell_source_id(c) == -1, "zaferde kanat / yol açıldı: %s" % c)
	assert(wall.get_used_cells().size() == wall_count - locked.size(), "zafer yalnız kilitli hücreleri siler")
	assert(not (harita.get_node("Çit/Kapı") as CanvasItem).visible, "kapı katmanı gizlendi")
	for c: Vector2i in (harita.get_node("Çit/Kapı") as TileMapLayer).get_used_cells():
		if not gate.has(c):
			assert(wall.get_cell_source_id(c) != -1, "kapı direği duvarda kalır: %s" % c)
	harita.free()


func test_border_darkening_sprite() -> void:
	var s: Sprite2D = Karartma.create(MapProfiles.get_profile("col_ada"))
	assert(s != null and s.texture != null and not s.centered and s.scale == Vector2.ONE * (16.0 / Karartma.PX), "çöl yarımadasında karartma")
	assert(s.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR and s.z_index > 3, "yumuşak, ağaç/oyuncu katmanlarının üstünde")
	s.free()
	assert(Karartma.create(MapProfiles.get_profile("dort_kose")) == null, "adada kapalı anakara yok")

func _cit8(harita: Node) -> void:
	var fence := harita.get_node("Çit/Çit") as TileMapLayer
	var tasan := harita.get_node_or_null("Çit/Çit taşan") as TileMapLayer
	assert(tasan != null and tasan.material == fence.material, "8 yönlü çitin taşan pikselleri ayrı katmanda, aynı malzemeyle")
	var kinds: Dictionary = {}
	for c: Vector2i in fence.get_used_cells():
		assert(tasan.get_cell_source_id(c) == -1, "hücre iki çit katmanında: %s" % c)
		kinds[fence.get_cell_atlas_coords(c)] = true
	assert(kinds.size() > 10, "çit çapraz parçalı (4 yönlü set 8 karoydu): %d" % kinds.size())
