extends Node

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const GuardCamps: GDScript = preload("res://scripts/guard_camps.gd")
const Crate: GDScript = preload("res://scripts/forest_crate.gd")
const WeaponTargetPriority: GDScript = preload("res://scripts/weapon_target_priority.gd")


func test_camps_and_crates_inside_forests() -> void:
	var p: Dictionary = MapProfiles.get_profile(MapProfiles.KALE_ID)
	var camps: Array = p.get("orman_kamplari", [])
	var crates: Array = p.get("orman_kutulari", [])
	assert(camps.is_empty(), "ormanda tarafsız kamp yok (kullanıcı 2026-12-16 \"tarafsız yaratıkları kaldır\")")
	assert(crates.size() >= 5, "haritada kutular")
	assert(Meta.ORMAN_BOSS_ALANLARI.size() == 1, "tek boss ini")
	for pt: Vector2 in crates:
		assert(Rect2(Meta.PLAY_CELLS).has_point(pt / 16.0) and not Meta.DOGU_ORMANI.has_point(pt), "kutu ortak alanda: %s" % pt)
	for i in camps.size():
		for j in range(i + 1, camps.size()):
			assert((camps[i] as Vector2).distance_to(camps[j]) >= 200.0, "kamplar birbirinden uzak")
	assert(not MapProfiles.get_profile("dort_kose").has("orman_kamplari"), "yalnız kale modunda")


func test_neutral_def_is_area_based() -> void:
	var d: Dictionary = GuardCamps.neutral_camp_def(0, Vector2(100, 100))
	assert(bool(d["neutral"]))
	assert(float(d["area"]) < float(d["leash"]), "alandan çıkınca bir süre kovalar, ipten öteye gitmez")
	assert(float(d["clear_radius"]) < GuardCamps.CLEAR_RADIUS)
	assert(GuardCamps.neutral_gold(1) >= 10 and GuardCamps.neutral_gold(6) > GuardCamps.neutral_gold(1), "iyi altın, kademeyle artar")


func test_crate_breaks_and_is_not_priority_target() -> void:
	var c: Node2D = Crate.new()
	add_child(c)
	c.global_position = Vector2(50000, 50000)
	c.call("setup", Crate.MISSION_ID, 0, 40.0, 0.0, true)
	assert(c.is_in_group("enemies") and c.is_in_group("forest_crates"), "otomatik saldırılar hedefler")
	assert(WeaponTargetPriority.nearest_priority_target(get_tree(), c.global_position, 500.0) == null, "kutu öncelikli hedef değil")
	var hit: Array = []
	c.connect("died", func(_t: Node) -> void: hit.append(true))
	var before: bool = GameManager.debug_no_drops
	GameManager.debug_no_drops = true
	c.call("take_damage", 100.0)
	GameManager.debug_no_drops = before
	assert(hit.size() == 1, "kutu kırıldı")
