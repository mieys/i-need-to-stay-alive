extends Node

## DÖRT KÖŞE SAKLANMA ÇALILIĞI (kullanıcı 2026-12-09: "işaretlediğim yerlere saklanılabilecek miktarda saklanılabilir çalılardan ekle";
## işaret = iki L duvarın dirsek iç köşesi; sonra "çalı duvarla birleşik olsun, iki çalı da aynı şekilde olmasın, biri duvarın etrafını da
## sarabilir ufaktan 1 karakter yürüyüşü boyutu"). tools/dort_kose/gen_dort_kose.py place_brush -> "Orman parçaları/Saklanma Çalılığı",
## ana haritanın saklanma_calilik atlası; 3. tur "sağ kısımdaki çalıları kaldırıp duvarla gerçekten birleştir": sağ L'nin DIŞ yan şeridi yok,
## çalı kaya + plato kenar karolarına da taşar. Sol öbek 30 + 12 kenar, sağ öbek 27 + 11 kenar (dikey kolun iç yanı + dibi 2 hücre şerit).

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const HideBrushScript: GDScript = preload("res://scripts/hide_brush.gd")

const Meta: GDScript = preload("res://scripts/dort_kose_meta.gd")

## 2026-12-15 İKİ ADA (gen_dort_kose.py IKI_ADA): duvarlar yeni yerlerde -> sabit hücre koordinatları kalktı, kurallar aynı: iki ayrı öbek,
## ana haritanın çalılık atlası, sütun = açık kenar maskesi, kaya kenarı dışındaki çalı yürünür, doğuş çalıda değil.


func test_brush_in_both_l_corners() -> void:
	var p: Dictionary = MapProfiles.get_profile("dort_kose")
	assert(bool((p["ozellik"] as Dictionary).get("calilik", false)), "adada çalılık bayrağı açık")
	var before: String = GameManager.selected_map
	GameManager.selected_map = "dort_kose"
	var harita: Node = (load(str(p["sahne"])) as PackedScene).instantiate()
	harita.name = "Harita"
	add_child(harita)
	var l: TileMapLayer = HideBrushScript.find_layer(harita)
	assert(l != null, "Saklanma Çalılığı katmanı var")
	assert(harita.get_node_or_null("Orman parçaları/Saklanma Çalılığı") == l, "ana haritadaki yolda")
	var top := harita.get_node("Orman parçaları/Orman parçaları 2") as TileMapLayer
	var forest := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var cells: Array[Vector2i] = l.get_used_cells()
	assert(cells.size() >= 40, "iki öbek saklanacak kadar büyük")
	var src := l.tile_set.get_source(l.get_cell_source_id(cells[0])) as TileSetAtlasSource
	assert(src != null and src.texture.resource_path.ends_with("saklanma_calilik.png"), "ana haritanın çalılık atlası")
	var left: Dictionary = {}
	var comps: int = 0
	for c0: Vector2i in cells:
		if left.has(c0):
			continue
		comps += 1
		var stack: Array[Vector2i] = [c0]
		left[c0] = true
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if cells.has(c + d) and not left.has(c + d):
					left[c + d] = true
					stack.append(c + d)
	assert(comps == 2, "iki ayrı öbek (iki L dirseği)")
	var edge_n: int = 0
	for c: Vector2i in cells:
		var a: Vector2i = l.get_cell_atlas_coords(c)
		assert(a.y >= 0 and a.y <= 3, "yalnız varyant satırları 0-3")
		var at_edge: bool = forest.get_cell_source_id(c) != -1 or top.get_cell_source_id(c) != -1
		if at_edge:
			edge_n += 1
		var open_mask: int = 0
		for pair: Array in [[Vector2i(0, -1), 1], [Vector2i(0, 1), 2], [Vector2i(-1, 0), 4], [Vector2i(1, 0), 8]]:
			var n: Vector2i = c + (pair[0] as Vector2i)
			var wall: bool = top.get_cell_source_id(n) != -1 or forest.get_cell_source_id(n) != -1
			if not (cells.has(n) or (not at_edge and wall)):
				open_mask |= int(pair[1])
		assert(a.x == open_mask, "sütun = açık kenar maskesi (duvar tarafı kapalı, kaya kenarında açık)")
	assert(edge_n > 0, "çalı kaya / plato kenarına taşar (duvara dayanır)")
	var TC: GDScript = load("res://scripts/terrain_collision.gd")
	TC.call("reset")
	TC.call("ensure", forest)
	HideBrushScript.set_layer_override(l)
	for c: Vector2i in cells:
		if forest.get_cell_source_id(c) == -1 and top.get_cell_source_id(c) == -1:
			var w: Vector2 = l.to_global(l.map_to_local(c))
			assert(not bool(TC.call("is_blocked", forest, w)), "kaya kenarı dışındaki çalı hücresi engelde değil")
			assert(bool(HideBrushScript.contains(get_tree(), w)), "çalı hücresi saklar")
	assert(not bool(HideBrushScript.contains(get_tree(), Meta.SPAWN)), "doğuş noktası çalıda değil")
	HideBrushScript.reset()
	TC.call("reset")
	GameManager.selected_map = before
	harita.free()
