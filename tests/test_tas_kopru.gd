extends Node

## TAŞ KÖPRÜ (2026-12-16, kullanıcı: "3 ada arasındaki köprünün taştan bir köprü olarak yapılmasını istiyorum", "ortası da köprü olmalı",
## "yukarı giden köprü de ... diğerleri kadar"): Kale Kuşatması haritasında koridor + orman boğazı deniz; ev adası -> üs adası tek yatay
## taş köprü, ortasından ormana aynı genişlikte dikey köprü (T). bridge_deck.gd T'yi iki dikdörtgene böler, köprüler arası geçişte güvertede
## kalınır, yanlardan inmek yine engelli.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const DeckScript := preload("res://scripts/bridge_deck.gd")
const DepthScript := preload("res://scripts/depth_occluders.gd")

const BAR := Rect2(0, 160, 320, 80)
const STEM := Rect2(128, 0, 80, 160)


func _t_cells() -> Dictionary:
	var cells: Dictionary = {}
	for x in range(0, 20):
		for y in range(10, 15):
			cells[Vector2i(x, y)] = Vector2(x, y) * 16.0
	for x in range(8, 13):
		for y in range(0, 10):
			cells[Vector2i(x, y)] = Vector2(x, y) * 16.0
	return cells


func _rects() -> Array[Rect2]:
	return DeckScript.component_rects(_t_cells(), 16.0)


func test_t_splits_into_bar_and_stem() -> void:
	var rects: Array[Rect2] = _rects()
	assert(rects.size() == 2, "T iki dikdörtgen: %s" % str(rects))
	assert(rects.has(BAR) and rects.has(STEM), "yatay gövde + dikey kol: %s" % str(rects))
	var full: Dictionary = {}
	for x in range(0, 6):
		for y in range(0, 3):
			full[Vector2i(x, y)] = Vector2(x, y) * 16.0
	full.erase(Vector2i(5, 0))
	var one: Array[Rect2] = DeckScript.component_rects(full, 16.0)
	assert(one.size() == 1 and one[0] == Rect2(0, 0, 96, 48), "dolu köprü (direk boşluklu) eskisi gibi tek dikdörtgen")


func test_walk_between_bar_and_stem_stays_on_deck() -> void:
	var rects: Array[Rect2] = _rects()
	var st: Dictionary = {}
	for p: Vector2 in [Vector2(-8, 200), Vector2(8, 200), Vector2(160, 200), Vector2(160, 170), Vector2(160, 150), Vector2(160, 40)]:
		st = DeckScript.step_state(st, p, rects)
	assert(bool(st["deck"]), "gövdeden kola geçen güvertede kalır")
	st = {}
	for p: Vector2 in [Vector2(160, -8), Vector2(160, 8), Vector2(160, 150), Vector2(160, 170), Vector2(40, 200)]:
		st = DeckScript.step_state(st, p, rects)
	assert(bool(st["deck"]), "koldan gövdeye inen güvertede kalır")
	st = {}
	for p: Vector2 in [Vector2(100, 80), Vector2(132, 80)]:
		st = DeckScript.step_state(st, p, rects)
	assert(not bool(st["deck"]), "kola yandan giren altında")


func test_junction_exit_open_sides_blocked() -> void:
	var rects: Array[Rect2] = _rects()
	var dep: Node = DepthScript.new()
	dep.bridge_rects = rects
	var n := Node2D.new()
	add_child(n)
	n.global_position = Vector2(160, 176) - Vector2(0.0, DepthScript.FEET_OFFSET)
	dep._deck[n.get_instance_id()] = {"idx": rects.find(BAR), "deck": true}
	assert(not bool(dep.deck_blocks(n, Vector2(160, 150))), "gövdeden kola kuzeye geçilir")
	assert(bool(dep.deck_blocks(n, Vector2(40, 150))), "gövdenin kol dışındaki kuzey kenarı engelli")
	assert(bool(dep.deck_blocks(n, Vector2(160, 250))), "gövdenin güney kenarı engelli")
	n.global_position = Vector2(140, 150) - Vector2(0.0, DepthScript.FEET_OFFSET)
	dep._deck[n.get_instance_id()] = {"idx": rects.find(STEM), "deck": true}
	assert(not bool(dep.deck_blocks(n, Vector2(140, 170))), "koldan gövdeye inilir")
	assert(not bool(dep.deck_blocks(n, Vector2(120, 170))), "kolun dibinden gövdeye yana geçilir")
	assert(bool(dep.deck_blocks(n, Vector2(120, 80))), "kolun yanı (deniz) engelli")
	n.free()
	dep.free()


func test_end_standers_not_under_bridge() -> void:
	assert(not DeckScript.within_span(BAR, Vector2(-6, 200)), "yatay köprünün ucundaki karada duran köprü altında sayılmaz")
	assert(DeckScript.within_span(BAR, Vector2(160, 250)), "köprü boyunca yanında duran altında sayılabilir")
	assert(not DeckScript.within_span(STEM, Vector2(160, -6)), "dikey köprünün ucundaki altında sayılmaz")
	assert(not bool(MapProfiles.get_profile(MapProfiles.KALE_ID).get("kopru_uclari_kara", false)), "Kale Vadisi'nde köprü yok")
	assert(not bool(MapProfiles.get_profile("dort_kose").get("kopru_uclari_kara", false)), "vadi köprülü / rıhtımlı haritalar eski davranışta")


func test_teleported_onto_deck_counts_as_on_deck() -> void:
	var rects: Array[Rect2] = _rects()
	var dep: Node = DepthScript.new()
	dep.bridge_rects = rects
	dep.bridge_ends_on_land = true
	assert(bool(dep._inside_deck(rects.find(STEM), Vector2(160, 80))), "kolun ortasına ışınlanan güvertede sayılır")
	assert(bool(dep._inside_deck(rects.find(BAR), Vector2(60, 200))), "gövdenin ortasına doğan güvertede sayılır")
	assert(not bool(dep._inside_deck(rects.find(BAR), Vector2(-6, 200))), "uçtaki karada duran güvertede sayılmaz")
	assert(not bool(dep._inside_deck(rects.find(BAR), Vector2(60, 164))), "arka korkuluk şeridi güverte değil")
	assert(not bool(dep._inside_deck(-1, Vector2(60, 200))), "köprü dışı")
	var st: Dictionary = DeckScript.step_state({}, Vector2(160, 80), rects)
	assert(not bool(st["deck"]), "geçmişsiz konum tek başına güverte vermez (yardımcı kural devreye girer)")
	dep.free()
