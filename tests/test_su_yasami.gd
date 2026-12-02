extends Node

## SU YAŞAMI (2026-11-30): ada haritasının suyunda balıklar + deniz tabanı süsleri (scripts/su_yasami.gd, dokular tools/gen_su_yasami.py).

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const SuYasami: GDScript = preload("res://scripts/su_yasami.gd")
const Atlas: GDScript = preload("res://scripts/su_yasami_atlas.gd")


func _ada() -> Node:
	var p: Dictionary = MapProfiles.get_profile("dort_kose")
	assert(bool((p["ozellik"] as Dictionary).get("su_yasami", false)), "adada su yaşamı açık")
	var harita: Node = (load(str(p["sahne"])) as PackedScene).instantiate()
	add_child(harita)
	return harita


func test_atlas_regions_inside_textures() -> void:
	var taban := load(Atlas.TABAN_TEX) as Texture2D
	var balik := load(Atlas.BALIK_TEX) as Texture2D
	assert(taban != null and balik != null)
	assert(balik.get_width() == Atlas.BALIK_HUCRE.x * 8, "4 sola + 4 sağa kare")
	assert(balik.get_height() == Atlas.BALIK_HUCRE.y * Atlas.BALIK_TUR)
	var anim := 0
	for p: Array in Atlas.PARCALAR:
		assert(int(p[0]) + int(p[2]) * int(p[4]) <= taban.get_width())
		assert(int(p[1]) + int(p[3]) <= taban.get_height())
		if int(p[4]) > 1:
			anim += 1
	assert(anim >= 5, "animasyonlu yosun / kabarcık var")


func test_island_gets_fish_and_decor_in_water() -> void:
	var harita := _ada()
	var n: Node2D = SuYasami.attach(harita)
	assert(n != null)
	assert(SuYasami.attach(harita) == null, "ikinci kez kurulmaz")
	var water := harita.get_node("Su/Su") as TileMapLayer
	## "Su/Su"nun hemen ALTINDA (önce çizilir) -> yarı saydam su üstünden geçer
	assert(n.get_parent() == water.get_parent() and n.get_index() == water.get_index() - 1)
	var baliklar: Array = n.get("_baliklar")
	var durgun: Array = n.get("_durgun")
	var anim: Array = n.get("_anim")
	assert(baliklar.size() >= 10, "balık var: %d" % baliklar.size())
	assert(durgun.size() > 50 and anim.size() > 20, "süs var: %d durgun / %d animasyonlu" % [durgun.size(), anim.size()])
	var grass := harita.get_node("Yer/Zemin Çimen") as TileMapLayer
	for f: Dictionary in baliklar:
		var c := water.local_to_map((f["p"] as Vector2) - water.position)
		assert(water.get_cell_source_id(c) != -1 and grass.get_cell_source_id(c) == -1, "balık suda doğar")
	## Balıklar bir süre yüzünce de suda kalır (kıyıda döner).
	for i in 300:
		for f: Dictionary in baliklar:
			n.call("_balik_guncelle", f, 1.0 / 30.0)
	for f: Dictionary in baliklar:
		var c := water.local_to_map((f["p"] as Vector2) - water.position)
		assert(water.get_cell_source_id(c) != -1 and grass.get_cell_source_id(c) == -1, "balık karaya çıkmaz")
	harita.free()


func test_layout_is_deterministic() -> void:
	## Çok oyunculu: her istemci aynı tabanı görür (sabit tohum + sıralı hücreler).
	var h1 := _ada()
	var a: Node2D = SuYasami.attach(h1)
	var d1: Array = (a.get("_durgun") as Array).duplicate(true)
	h1.free()
	var h2 := _ada()
	var b: Node2D = SuYasami.attach(h2)
	assert(d1 == (b.get("_durgun") as Array), "aynı yerleşim")
	h2.free()


func test_other_maps_have_no_water_life() -> void:
	var p: Dictionary = MapProfiles.get_profile("ana")
	assert(not bool((p.get("ozellik", {}) as Dictionary).get("su_yasami", false)))
