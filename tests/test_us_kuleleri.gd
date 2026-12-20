extends Node

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Tower: GDScript = preload("res://scripts/base_tower.gd")
const March: GDScript = preload("res://scripts/base_march.gd")
const Projectile: GDScript = preload("res://scripts/enemy_projectile.gd")
const WeaponTargetPriority: GDScript = preload("res://scripts/weapon_target_priority.gd")


func test_towers_guard_the_base_mouth() -> void:
	var towers: Array = MapProfiles.get_profile(MapProfiles.KALE_ID).get("kuleler", [])
	assert(towers.size() == 4, "üs girişinde 2 + iki yolda birer düşman kulesi (kullanıcı 2026-12-20)")
	var a: Vector2 = towers[0]
	var b: Vector2 = towers[1]
	assert(a.x == b.x and absf(a.y - b.y) >= 100.0, "yolun iki yanında karşılıklı, aynı sütunda (kullanıcı 2026-12-16 simetri)")
	assert(Tower.RANGE <= 260.0, "menzil kısa (kullanıcı 2026-12-16 \"aşırı yüksek\")")
	for s: Vector2 in Meta.SILAH_STANDLARI:
		assert(a.x - s.x >= 400.0, "kuleler koridorun doğu (üs) ucunda, standlar batıda")
	assert(a.x < Meta.KALE.end.x + 400.0 and a.x > Meta.KALE.position.x - 500.0, "kalenin önünde")
	assert(not MapProfiles.get_profile("dort_kose").has("kuleler"), "yalnız kale modunda")


func test_towers_stand_behind_the_gates() -> void:
	for t: Vector2 in Meta.KULELER.slice(0, 2):
		assert(Meta.KALE_ICI.has_point(t), "kule kale avlusunda (çizimdeki kırmızı): %s" % t)
	for t: Vector2 in Meta.KULELER.slice(2):
		assert(t.x > 2300.0 and not Meta.KALE_ICI.has_point(t), "yol kuleleri sağ yarıda, kalenin dışında: %s" % t)
	assert(Meta.KULELER[0].y < Meta.KALE.position.y and Meta.KULELER[1].y > Meta.KALE.end.y, "biri üst kapıda biri alt kapıda")


func test_creatures_split_between_two_lanes() -> void:
	var up: int = 0
	for i in range(400):
		up += 1 if March.lane_of(i * 131 + 17, 2) == 0 else 0
	assert(up > 130 and up < 270, "iki yola aşağı yukarı eşit: %d" % up)
	var m: Node = March.new()
	var a := PackedVector2Array([Vector2(1000, 0), Vector2(900, -600), Vector2(0, -600), Vector2(0, 0)])
	var b := PackedVector2Array([Vector2(1000, 0), Vector2(900, 600), Vector2(0, 600), Vector2(0, 0)])
	var both: Array[PackedVector2Array] = [a, b]
	m.set("routes", both)
	m.set("route", a)
	for id in range(20):
		assert(m.call("pick_route", id, Vector2(1000, 0)) == both[March.lane_of(id, 2)], "üsten çıkan kendi yolunu tutar")
		assert(m.call("pick_route", id, Vector2(500, -560)) == a and m.call("pick_route", id, Vector2(500, 560)) == b, "yoldaki yaratık öbür yola geçmez")
	m.free()


func test_tower_is_tough_and_hits_hard() -> void:
	assert(Tower.MAX_HEALTH >= 100000.0, "canı çok yüksek")
	assert(Tower.damage_for_tier(1) >= 40.0 and Tower.damage_for_tier(6) > Tower.damage_for_tier(1), "hasarı yüksek, kademeyle artar")
	var t: Node2D = Tower.new()
	add_child(t)
	t.global_position = Vector2(60000, 60000)
	t.call("setup", Tower.MISSION_ID, 0, Tower.MAX_HEALTH, 0.0, true)
	assert(t.is_in_group("enemies") and t.is_in_group(Tower.GROUP), "vurulabilir")
	assert(WeaponTargetPriority.nearest_priority_target(get_tree(), t.global_position, 600.0) == null, "otomatik saldırıyı yaratıklardan çalmaz")
	var p := Node2D.new()
	p.add_to_group("remote_players")
	add_child(p)
	p.global_position = t.call("muzzle_point") + Vector2(200, 0)
	assert(t.call("pick_target") == p, "menzildeki oyuncuyu hedefler")
	p.global_position = t.global_position + Vector2(Tower.RANGE + 80.0, 0)
	assert(t.call("pick_target") == null, "menzil dışını hedeflemez")
	p.queue_free()
	t.queue_free()


func test_tower_lead_and_cannon_side() -> void:
	var body := CharacterBody2D.new()
	add_child(body)
	body.global_position = Vector2(300, 0)
	body.velocity = Vector2(0, 5000)
	var aim: Vector2 = Tower.lead_point(body, Vector2.ZERO)
	assert(aim.y > 0.0 and aim.distance_to(body.global_position) <= Tower.LEAD_MAX + 0.1, "öncülü nişan, sınırlı")
	body.queue_free()
	assert(Tower.muzzle_offset(Vector2.LEFT).x < 0.0 and Tower.muzzle_offset(Vector2.RIGHT).x > 0.0, "top hedefe döner, gülle namludan çıkar")
	assert(Tower.look_for(0) == Tower.CASTLE_LOOK and Tower.look_for(1) == Tower.CASTLE_LOOK and Tower.look_for(2) == Tower.ROAD_LOOK, "kalede çatılı, yolda burçlu kule")
	assert(Projectile.STYLE_CANNON == 3 and Projectile.CANNON_SPEED > 200.0)


func test_march_mostly_and_forward_only() -> void:
	var ok: int = 0
	for i in 1000:
		if March.share_ok(i * 131 + 17):
			ok += 1
	assert(ok >= 750 and ok <= 950, "yaratıkların çoğu üsse yürür (%d)" % ok)
	var m: Node = March.new()
	add_child(m)
	m.set("route", PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(200, 0), Vector2(300, 0)]))
	var p: PackedVector2Array = m.call("path_from", Vector2(110, 0))
	assert(p.size() == 2 and p[0] == Vector2(200, 0), "rotada geri dönmez")
	var e := Node2D.new()
	e.add_to_group("mission_copies")
	add_child(e)
	assert(not bool(m.call("eligible", e)), "kule/çekirdek yürümez")
	e.queue_free()
	m.queue_free()


func test_house_adopts_marcher() -> void:
	var h: HouseSiege = HouseSiege.new()
	h.ending = true
	add_child(h)
	h.house_rect = Rect2(0, 0, 64, 64)
	var e := Node2D.new()
	add_child(e)
	e.set_meta(&"raid_done", true)
	assert(h.adopt_raider(e) and h.raider_count() == 1 and e.has_meta(&"raider"), "eve varan yaratık baskına katılır")
	assert(not h.adopt_raider(e), "iki kez eklenmez")
	h.collapsed = true
	var e2 := Node2D.new()
	add_child(e2)
	assert(not h.adopt_raider(e2), "çökmüş eve baskın yok")
	h._raiders.clear()
	e.queue_free()
	e2.queue_free()
	h.queue_free()


func test_castle_creatures_walk_out_instead_of_pressing_the_wall() -> void:
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var yard: Rect2 = MapProfiles.castle_yard_rect()
	assert(yard.has_point(Meta.YARATIK_USSU.get_center()), "doğuş yeri kale avlusunda")
	var spawn: Vector2 = Meta.YARATIK_USSU.get_center()
	assert(March.boxed_in(spawn, []), "dışarıda oyuncu yokken kaledeki yaratık yürüyüş yolunu kullanır")
	assert(not March.boxed_in(Meta.SPAWN, []), "kale dışında normal kurallar")
	var p := Node2D.new()
	add_child(p)
	p.global_position = spawn + Vector2(40, 0)
	assert(not March.boxed_in(spawn, [p]), "oyuncu kaleye girince savaşılır")
	p.queue_free()
	var h: HouseSiege = HouseSiege.new()
	h.ending = true
	add_child(h)
	h.house_rect = Rect2(Meta.SPAWN, Vector2(64, 64))
	assert(not h.holds_besieger(spawn) and h.holds_besieger(Meta.SPAWN + Vector2(-200, 0)), "kuşatmacı eve varana kadar yürüyüşte")
	GameManager.selected_map = "dort_kose"
	assert(h.holds_besieger(spawn), "diğer haritalarda eski kuşatma")
	h.queue_free()
	GameManager.selected_map = before


## Sur köşesi (2026-12-20): yaratık köşeyi dönmeden sonraki noktaya geçmez (duvara sürtünüp dakikalarca kalıyordu).
func test_marchers_round_the_wall_corner_before_moving_on() -> void:
	var pathing: GDScript = load("res://scripts/enemy_pathing.gd")
	var terrain: GDScript = load("res://scripts/terrain_collision.gd")
	var before: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var map: Node2D = (load("res://scenes/kale_vadisi_baked.tscn") as PackedScene).instantiate()
	add_child(map)
	GameManager._terrain_forest_layer = map.get_node("Orman parçaları/Orman parçaları")
	GameManager._terrain_su_layer = null
	GameManager._terrain_ev_layer = null
	GameManager._terrain_layers_searched = true
	terrain.call("reset")
	pathing.call("reset")
	var house: Vector2 = Meta.SPAWN
	var corners: int = 0
	for lane: Array in MapProfiles.creature_lanes():
		var path: PackedVector2Array = March.lane_path(Meta.YARATIK_USSU.get_center(), lane, house)
		assert(path.size() > 3, "yol bulundu")
		for i in range(path.size() - 1):
			assert(not bool(pathing.call("line_blocked", path[i], March.goal_point(path, i, Vector2(22, 0)))), "kişisel sapma duvara düşmez: %d" % i)
			assert(March.may_pass(path[i], path, i, 0.0), "noktaya varan ilerler: %d" % i)
			for k in 16:
				var near: Vector2 = path[i] + Vector2.from_angle(TAU * k / 16.0) * 40.0
				if bool(pathing.call("line_blocked", near, path[i])):
					continue
				var hidden: bool = bool(pathing.call("line_blocked", near, path[i + 1]))
				assert(March.may_pass(near, path, i, 40.0) == not hidden, "sonraki nokta görünmüyorsa beklenir: %d" % i)
				if hidden:
					corners += 1
					assert(not bool(pathing.call("line_blocked", path[i], March.corner_goal(near, path[i]))), "köşe hedefi duvarın içinde değil")
	assert(corners >= 4, "sur köşelerinde duvar dibinden gelen bekletilir (%d)" % corners)
	map.free()
	GameManager._terrain_forest_layer = null
	GameManager._terrain_layers_searched = false
	terrain.call("reset")
	pathing.call("reset")
	GameManager.selected_map = before
