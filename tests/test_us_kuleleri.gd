extends Node

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Tower: GDScript = preload("res://scripts/base_tower.gd")
const March: GDScript = preload("res://scripts/base_march.gd")
const Projectile: GDScript = preload("res://scripts/enemy_projectile.gd")
const WeaponTargetPriority: GDScript = preload("res://scripts/weapon_target_priority.gd")
const Difficulty: GDScript = preload("res://scripts/difficulty.gd")


func test_towers_guard_the_base_mouth() -> void:
	var towers: Array = MapProfiles.get_profile(MapProfiles.KALE_ID).get("kuleler", [])
	assert(towers.size() == 3, "tek yolun ortasında sıra sıra üç kule (kullanıcı 2026-12-20)")
	for i in range(1, 3):
		assert(towers[i].y == towers[0].y and towers[i].x > towers[i - 1].x + 200.0, "aynı hizada, kaleye doğru")
	assert(Tower.RANGE <= 260.0, "menzil kısa (kullanıcı 2026-12-16 \"aşırı yüksek\")")
	assert(not MapProfiles.get_profile("dort_kose").has("kuleler"), "yalnız kale modunda")


func test_towers_stand_on_the_road_outside_the_castle() -> void:
	for t: Vector2 in Meta.KULELER:
		assert(not Meta.DOGU_ORMANI.has_point(t) and t.x > Meta.BIZIM_KULELER[1].x + Tower.RANGE, "yolda, ormanın dışında: %s" % t)
		for lane: Array in Meta.YOLLAR:
			assert(March._distance_to_route(t, PackedVector2Array(lane)) > 40.0, "yürüyüş şeridi kulenin yanından geçer")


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
	assert(Tower.FIRE_GAP == 1.0, "sık atar (kullanıcı 2026-12-20)")
	assert(is_equal_approx(Tower.shot_damage(200.0, 2), 200.0 * Tower.SHOT_SHARE * Difficulty.dmg_mult(2)), "atış hedefin can yüzdesi kadar")
	assert(Tower.shot_damage(200.0, 3) > Tower.shot_damage(200.0, 2) and Tower.shot_damage(200.0, 2) < 200.0 * 0.2, "tek atışta öldürmez")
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


func test_tower_ignores_crowd_control() -> void:
	var t: Node2D = Tower.new()
	add_child(t)
	t.global_position = Vector2(60000, 60000)
	t.call("setup", Tower.MISSION_ID, 0, Tower.MAX_HEALTH, 0.0, true)
	t.call("apply_stun", 3.0)
	t.call("apply_freeze_full", 3.0)
	t.call("apply_slow", 0.5, 3.0)
	t.call("apply_knockback_force", Vector2.RIGHT, 200.0)
	assert(not t.call("is_disabled_now"), "sersemlemez, donmaz")
	assert(t.call("slow_factor") == 1.0, "yavaşlamaz")
	assert(t.global_position == Vector2(60000, 60000), "itilmez")
	t.call("apply_burn", 5.0, 3.0)
	assert(t.call("is_burning"), "hasar etkileri işler")
	t.queue_free()


func test_tower_marks_the_player_it_shoots() -> void:
	var before: Node = get_tree().current_scene
	get_tree().current_scene = self
	var t: Node2D = Tower.new()
	add_child(t)
	t.global_position = Vector2(70000, 70000)
	t.call("setup", Tower.MISSION_ID, 0, 100.0, 0.0, true)
	var me := Node2D.new()
	me.add_to_group("player")
	add_child(me)
	me.global_position = t.global_position + Vector2(-100, 0)
	t.call("play_shot", me.global_position, me)
	var mark: Node2D = t.get("_mark")
	assert(mark != null and mark.call("is_mine") and mark.call("is_live"), "hedeflenen oyuncu işaretlenir")
	me.global_position = t.global_position + Vector2(-Tower.RANGE - 100.0, 0)
	assert(not mark.call("is_live"), "menzilden çıkınca söner")
	var ally := Node2D.new()
	ally.add_to_group("remote_players")
	add_child(ally)
	ally.global_position = t.global_position + Vector2(-100, 0)
	t.call("play_shot", ally.global_position, ally)
	assert(mark.call("is_live") and not mark.call("is_mine"), "takım arkadaşının hedeflenişi de görünür")
	t.call("play_shot", ally.global_position, null)
	assert(not mark.call("is_live"), "asker hedeflenince iz kalmaz")
	me.free()
	ally.free()
	t.free()
	get_tree().current_scene = before


func test_tower_lich_side() -> void:
	assert(Tower.muzzle_offset(Vector2.LEFT).x < 0.0 and Tower.muzzle_offset(Vector2.RIGHT).x > 0.0, "Lich hedefe döner, alev asadan çıkar")
	var t: Node2D = Tower.new()
	add_child(t)
	t.global_position = Vector2(50000, 50000)
	t.call("setup", Tower.MISSION_ID, 2, 100.0, 0.0, true)
	assert(t.get("_lich").texture == t.LichScript.SHEETS[2], "3. kulede taçlı Lich")
	t.queue_free()
	assert(Tower.look_for(0) == Tower.CASTLE_LOOK and Tower.look_for(1) == Tower.CASTLE_LOOK and Tower.look_for(2) == Tower.ROAD_LOOK, "kalede çatılı, yolda burçlu kule")
	assert(Projectile.STYLE_CRIMSON == 3 and Projectile.CRIMSON_SPEED > 200.0)


class Victim extends Node2D:
	var taken: float = 0.0
	var hits: int = 0
	var is_dead: bool = false
	var is_invisible: bool = false

	func take_damage(amount: float, _source: Node2D = null) -> void:
		taken += amount
		hits += 1


func _victim(at: Vector2, group: String) -> Victim:
	var v := Victim.new()
	v.add_to_group(group)
	add_child(v)
	v.global_position = at
	return v


func _lone_tower(at: Vector2) -> Node2D:
	var t: Node2D = Tower.new()
	add_child(t)
	t.global_position = at
	t.call("setup", Tower.MISSION_ID, 0, 1000.0, 0.0, true)
	t.set_physics_process(false)
	t.set_process(false)
	return t


func test_tower_keeps_the_front_target_until_it_slips_away() -> void:
	var t: Node2D = _lone_tower(Vector2(70000, 70000))
	var home: Vector2 = MapProfiles.current().get("dogus", t.global_position + Vector2.LEFT)
	var ahead: Vector2 = (t.global_position - home).normalized()
	var back: Victim = _victim(t.global_position - ahead * 120.0, "player_allies")
	var front: Victim = _victim(t.global_position - ahead * 60.0, "player_allies")
	assert(t.pick_target() == front, "en öndeki")
	back.global_position = t.global_position - ahead * 10.0
	assert(t.pick_target() == front, "odak bırakılmaz")
	front.is_invisible = true
	assert(t.pick_target() == back, "dokunulmaz olunca sıradaki")
	front.is_invisible = false
	assert(t.pick_target() == back, "yeni odakta kalır")
	back.global_position = t.global_position - ahead * (Tower.RANGE + 40.0)
	assert(t.pick_target() == front, "menzilden çıkınca odak düşer")
	for n: Node in [t, back, front]:
		n.free()


func test_tower_flame_hits_only_its_target() -> void:
	var t: Node2D = _lone_tower(Vector2(80000, 80000))
	var target: Victim = _victim(t.global_position + Vector2(-200, 0), "player_allies")
	var blocker: Victim = _victim(t.global_position + Vector2(-90, -20), "player_allies")
	var proj: Node2D = (load("res://scenes/enemy_projectile.tscn") as PackedScene).instantiate()
	proj.set("style", Projectile.STYLE_CRIMSON)
	proj.set("damage", 75.0)
	proj.set("single", true)
	proj.set("lock", target)
	add_child(proj)
	proj.set_physics_process(false)
	proj.global_position = t.global_position + Vector2(0, -40)
	for i in 200:
		if proj.is_queued_for_deletion():
			break
		if i == 10:
			target.global_position += Vector2(0, 90)
		proj._physics_process(1.0 / 60.0)
	assert(proj.is_queued_for_deletion(), "hedefe vardı")
	assert(target.hits == 1 and target.taken == 75.0, "kaçsa da isabet: %d" % target.hits)
	assert(blocker.hits == 0, "yalnız hedef")
	assert(get_tree().current_scene.get_children().any(func(c: Node) -> bool: return c.get_script() == Projectile.LichImpactScript), "isabet efekti çıkar")
	for n: Node in [t, target, blocker]:
		n.free()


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
	assert(yard.has_point(Meta.YARATIK_USSU.get_center()), "doğuş yeri doğu ormanında")
	var spawn: Vector2 = Meta.YARATIK_USSU.get_center()
	assert(March.boxed_in(spawn, []), "dışarıda oyuncu yokken ormandaki yaratık yürüyüş yolunu kullanır")
	assert(not March.boxed_in(Meta.SPAWN, []), "orman dışında normal kurallar")
	var p := Node2D.new()
	add_child(p)
	p.global_position = spawn + Vector2(40, 0)
	assert(not March.boxed_in(spawn, [p]), "oyuncu dibindeyse savaşılır")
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
	for lane: Array in MapProfiles.creature_lanes() + [[Meta.ORMAN_BOSS_ALANLARI[0]]]:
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


func test_ally_tower_shield_soaks_then_refills() -> void:
	var tower_script: GDScript = load("res://scripts/ally_tower.gd")
	var t: Node2D = tower_script.new()
	t.call("setup", 0)
	get_tree().current_scene.add_child(t)
	t.set_process(false)
	assert(t.shield == 1000.0 and t._bar is Control and t._bar.visible, "kalkan dolu başlar, ev barı görünür")
	t.take_siege_damage(400.0)
	assert(is_equal_approx(t.shield, 720.0) and is_equal_approx(t.health, 3880.0), "kalkan %70 soğurur, %30 cana")
	t.take_siege_damage(1100.0)
	assert(t.shield == 0.0 and is_equal_approx(t.health, 3500.0), "kalkandan artan cana geçer")
	t._regen_shield(t.SHIELD_WAIT - 0.1)
	assert(t.shield == 0.0, "vurulunca bekler")
	t._regen_shield(1.0)
	assert(is_equal_approx(t.shield, 20.0), "saniyede %%2 dolar: %s" % t.shield)
	for i in 52:
		t._regen_shield(1.0)
	assert(t.shield == 1000.0, "tavanda durur")
	t.upgrade()
	assert(t.shield == 1400.0 and is_equal_approx(t.health, 5000.0), "geliştirme farkı anında verir")
	t.take_siege_damage(1.0e6)
	assert(t.is_dead and t.shield == 0.0)
	t.restore()
	assert(not t.is_dead and t.shield == 0.0 and t.health == 4000.0, "yeni kurulan kulenin kalkanı sıfırdan dolar")
	t.free()
