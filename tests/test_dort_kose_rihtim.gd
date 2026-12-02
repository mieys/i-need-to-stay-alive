extends Node

## RIHTIM + SANDAL (madde 867, kullanıcı 2026-12-01: "işaretlediğim kısma doğru küçük bir rıhtım yapıp bir sal ekle"): adanın kuzeydoğu kıyısında
## "Köprü/Köprü alt" güverte (tools/dort_kose/gen_dort_kose.py place_dock). Güverte suyun üstünde YÜRÜNÜR (terrain_collision köprü altını açar),
## yanındaki deniz oyuncuya kapalı kalır, güverte tek köprü dikdörtgeni (uzun ekseni x: karadan uçtan girilir), sandal suda animasyonlu.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const BridgeDeckScript: GDScript = preload("res://scripts/bridge_deck.gd")

const DECK_MID := Vector2i(120, 31)   ## gen_dort_kose.py DOCK_X0..X1 = 117..123, satır 30..33 (kara ucu x 115-116)
const SEA_NORTH := Vector2i(120, 27)
const LAND_WEST := Vector2i(114, 31)  ## patika


func test_dock_walkable_over_sea() -> void:
	var p: Dictionary = MapProfiles.get_profile("dort_kose")
	var before: String = GameManager.selected_map
	GameManager.selected_map = "dort_kose"
	var harita: Node = (load(str(p["sahne"])) as PackedScene).instantiate()
	harita.name = "Harita"
	add_child(harita)
	var deck := harita.get_node("Köprü/Köprü alt") as TileMapLayer
	var posts := harita.get_node("Köprü/Köprü üst") as TileMapLayer
	var water := harita.get_node("Su/Su") as TileMapLayer
	var forest := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	assert(deck.get_used_cells().size() == 28, "güverte 7x4 karo")
	assert(water.get_cell_source_id(DECK_MID) != -1, "güverte denizin üstünde")
	var TC: GDScript = load("res://scripts/terrain_collision.gd")
	TC.call("reset")
	TC.call("ensure", forest)
	var at := func(c: Vector2i) -> Vector2: return forest.to_global(forest.map_to_local(c))
	assert(not bool(TC.call("is_blocked", forest, at.call(DECK_MID))), "güvertede yürünür")
	assert(not bool(TC.call("in_water", at.call(DECK_MID))), "güverte su sayılmaz (yavaşlatma yok)")
	assert(bool(TC.call("is_blocked", forest, at.call(SEA_NORTH))), "güvertenin yanındaki deniz oyuncuya kapalı")
	assert(not bool(TC.call("is_blocked", forest, at.call(LAND_WEST))), "güverteye karadan çıkılır")
	## köprü dikdörtgeni: alt + üst tek bileşen, yatay; karadan (batı) gelen uçtan girmiş sayılır -> güvertede
	var cells: Dictionary = {}
	for l: TileMapLayer in [deck, posts]:
		for c: Vector2i in l.get_used_cells():
			cells[c] = Vector2(c) * 16.0
	var rects: Array[Rect2] = BridgeDeckScript.component_rects(cells, 16.0)
	assert(rects.size() == 1, "rıhtım tek köprü yapısı")
	assert(rects[0].size.x > rects[0].size.y, "uzun ekseni x")
	var west: Vector2 = Vector2(LAND_WEST) * 16.0 + Vector2(8, 8)
	assert(bool(BridgeDeckScript.entered_from_end(west, rects[0])), "karadan gelen güverteye çıkar")
	## sandal: suda, 3x6 karo, sallanma animasyonu (12 kare)
	var boat := harita.get_node("Su/Su ayrıntılar 3") as TileMapLayer
	var boat_cell := Vector2i(120, 35)
	var src := boat.tile_set.get_source(boat.get_cell_source_id(boat_cell)) as TileSetAtlasSource
	assert(src != null and src.texture.resource_path.ends_with("Small_boat_v1_1.png"), "sandal karosu")
	assert(src.get_tile_animation_frames_count(boat.get_cell_atlas_coords(boat_cell)) == 12, "sandal sallanır")
	TC.call("reset")
	GameManager.selected_map = before
	harita.free()
