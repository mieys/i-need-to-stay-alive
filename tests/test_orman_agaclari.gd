extends Node

## KIRILABİLİR ORMAN AĞAÇLARI (2026-12-16, kullanıcı: "yukarıdaki adayı ağaçla zenginleştir tarafsız yaratıkları kaldır. ağaçların yakınına
## gelip durunca ağaçları kırabilelim"): Kale Kuşatması ormanındaki ağaçlar (gen_dort_kose.py FOREST_TREES -> meta ORMAN_AGACLARI) karo olarak
## kalır; scripts/forest_trees.gd yanında duran yerel oyuncu CHOP_SECONDS sonra kırar (host), karolar + derinlik kopyası silinir, çarpışma +
## yaratık yol ızgarası açılır, RESPAWN sonra yeniden çıkar. MP: istemci request_tree_chop, host sync_tree_state (+ kalp atışı = geç katılan).

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const TreesScript: GDScript = preload("res://scripts/forest_trees.gd")


func test_breakable_trees_stand_in_the_open() -> void:
	var list: Array = MapProfiles.get_profile(MapProfiles.KALE_ID).get("orman_agaclari", [])
	assert(list.size() >= 10, "açıklıkta kırılabilir ağaçlar: %d" % list.size())
	for e: Array in list:
		assert(Rect2(Meta.PLAY_CELLS).has_point((e[0] as Vector2) / 16.0) and not Meta.DOGU_ORMANI.has_point(e[0]), "ağaç açıklıkta: %s" % str(e[0]))
		assert((e[1] as Array).size() >= 4, "ağacın karoları")
	assert(not MapProfiles.get_profile("dort_kose").has("orman_agaclari"), "yalnız kale modunda")


func test_chop_breaks_and_regrows() -> void:
	var p: Dictionary = MapProfiles.get_profile(MapProfiles.KALE_ID)
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var harita: Node = (load(str(p["sahne"])) as PackedScene).instantiate()
	harita.name = "Harita"
	add_child(harita)
	var forest := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var layer := harita.get_node(TreesScript.TREE_LAYER) as TileMapLayer
	var TC: GDScript = load("res://scripts/terrain_collision.gd")
	TC.call("reset")
	TC.call("ensure", forest)
	var m: Node = TreesScript.new()
	m.set("forest_override", forest)
	m.set("trees", TreesScript._defs(p["orman_agaclari"]))
	add_child(m)
	var trees: Array = m.get("trees")
	var with_gcs: int = 0
	for t: Dictionary in trees:
		assert((t["tiles"] as Array).size() >= 4, "ağaç karoları katmanda bulundu")
		if not (t["gcs"] as Array).is_empty():
			with_gcs += 1
	assert(with_gcs >= trees.size() * 0.8, "ağaçların gövde çarpışması eşlendi: %d / %d" % [with_gcs, trees.size()])
	var idx: int = -1
	for t: Dictionary in trees:
		if not (t["gcs"] as Array).is_empty():
			idx = int(t["index"])
			break
	var t0: Dictionary = trees[idx]
	var gc: Vector2i = t0["gcs"][0]
	var cell: Vector2i = t0["tiles"][0]["cell"]
	assert(bool(TC.call("is_blocked", forest, TC.call("cell_center", gc))), "ağaç gövdesi engel")
	assert(m.call("nearest", (t0["trunk"] as Vector2) + Vector2(20, 4)) == idx, "yanında duran ağacı bulur")
	assert(m.call("nearest", (t0["trunk"] as Vector2) + Vector2(80, 0)) != idx, "uzaktaki ağacı kırmaz")
	m.call("register_chop", idx)
	assert(bool(t0["broken"]), "host tek oyunculu: kırıldı")
	assert(layer.get_cell_source_id(cell) == -1, "ağaç karosu silindi")
	assert(not bool(TC.call("is_blocked", forest, TC.call("cell_center", gc))), "gövde yolu açıldı")
	assert(m.call("broken_indices") == [idx], "durum listesi (MP yayını)")
	assert(m.call("nearest", (t0["trunk"] as Vector2) + Vector2(20, 4)) != idx, "kırık ağaç yeniden kırılmaz")
	t0["respawn_left"] = 0.0
	m.call("_tick_host", 0.1)
	assert(not bool(t0["broken"]) and layer.get_cell_source_id(cell) != -1, "süre dolunca ağaç yeniden çıkar")
	assert(bool(TC.call("is_blocked", forest, TC.call("cell_center", gc))), "gövde yeniden engel")
	m.call("_apply_state", [idx])
	assert(bool(t0["broken"]), "istemci durum yayınını uygular")
	m.call("_apply_state", [])
	assert(not bool(t0["broken"]))
	m.free()
	TC.call("reset")
	GameManager.selected_map = before
	harita.free()


func test_chop_needs_standing_still() -> void:
	assert(TreesScript.CHOP_SECONDS >= 1.5 and TreesScript.CHOP_SECONDS <= 4.0, "kısa ama anlık değil")
	var m: Node = TreesScript.new()
	var p := CharacterBody2D.new()
	p.velocity = Vector2(40, 0)
	assert(not bool(m.call("_can_chop", p)), "yürürken kesmez")
	p.velocity = Vector2.ZERO
	assert(bool(m.call("_can_chop", p)), "durunca keser")
	p.free()
	m.free()


class FakeChopper extends Node:
	var anim: AnimatedSprite2D = null


func test_axe_lands_once_per_swing() -> void:
	var who := FakeChopper.new()
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = load("res://assets/characters/demirci_frames.tres")
	who.anim = sprite
	add_child(who)
	who.add_child(sprite)
	sprite.play("chop_down")
	var m: Node = TreesScript.new()
	var hits: int = 0
	for f: int in [0, 1, 2, 3, 3, 3, 0, 1, 2, 3]:
		sprite.frame = f
		if bool(m.call("_axe_landed", who)):
			hits += 1
	assert(hits == 2, "her savurmada tek ses: %d" % hits)
	m.free()
	who.free()
