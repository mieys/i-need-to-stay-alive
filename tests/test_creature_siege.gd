extends Node

const Abilities := preload("res://scripts/enemy_abilities.gd")
const Spawner := preload("res://scripts/enemy_spawner.gd")
const Siege := preload("res://scripts/siege_events.gd")
const MapProfiles := preload("res://scripts/map_profiles.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const PlayerScript := preload("res://scripts/player.gd")
const ShotScript := preload("res://scripts/creature_shot.gd")
const SlamScript := preload("res://scripts/creature_slam.gd")
const SporesScript := preload("res://scripts/creature_spores.gd")
const BoulderScript := preload("res://scripts/creature_boulder.gd")
const SurgeScript := preload("res://scripts/creature_surge_fx.gd")
const FX_SCRIPTS := ["creature_fx_draw", "creature_surge_fx", "creature_charge", "creature_warcry", "creature_slam", "creature_boulder",
	"creature_spores", "creature_sprout", "siege_mark", "siege_lane", "siege_events"]


class StubEnemy extends Node2D:
	var contact_damage: float = 10.0
	var ability_move_lock: float = 0.0
	var is_dead: bool = false
	var is_boss: bool = false
	var incapacitated: bool = false
	var fam: String = ""
	var attack_anim_calls: int = 0
	var thrusts: int = 0
	var surges: Array = []

	func _has_line_of_sight(_p: Node) -> bool:
		return true

	func _update_facing(_d: Vector2) -> void:
		pass

	func _play_ability_attack_anim() -> void:
		attack_anim_calls += 1

	func is_incapacitated_now() -> bool:
		return incapacitated

	func apply_knockback_force(_dir: Vector2, _force: float) -> void:
		thrusts += 1

	func creature_family() -> String:
		return fam

	func start_surge(kind: String, dur: float, mult: float) -> void:
		surges.append([kind, dur, mult])

	func surge_active() -> bool:
		return not surges.is_empty()


class StubPlayer extends Node2D:
	var is_dead: bool = false
	var hits: Array = []

	func take_special_damage(amount: float, _src: Node2D, kind: String) -> void:
		hits.append([amount, kind])


func _make(id: String) -> Array:
	var stub := StubEnemy.new()
	stub.fam = EnemyScript.family_of_id(id)
	stub.set_meta("creature_id", id)
	add_child(stub)
	var ab = Abilities.new()
	ab.setup(stub, stub.fam)
	return [stub, ab]


func _player_at(p: Vector2) -> StubPlayer:
	var pl := StubPlayer.new()
	pl.add_to_group("player")
	add_child(pl)
	pl.global_position = p
	return pl


func _drop(pl: Node) -> void:
	pl.remove_from_group("player")
	pl.queue_free()


func _fx(script: GDScript, data: Dictionary, pos: Vector2, auth: bool, src: Node2D, dmg: float) -> Node2D:
	var n := Node2D.new()
	n.set_script(script)
	n.set("data", data)
	n.set("authoritative", auth)
	n.set("source", src)
	n.set("damage", dmg)
	add_child(n)
	n.global_position = pos
	return n


func test_all_new_scripts_compile() -> void:
	for f: String in FX_SCRIPTS:
		var s: GDScript = load("res://scripts/%s.gd" % f)
		assert(s != null and s.can_instantiate(), "%s derlenmeli" % f)


func test_new_families_have_abilities_but_weak_ids_do_not() -> void:
	for fam in ["ork", "golem", "mantar", "rat"]:
		assert(Abilities.family_has_ability(fam), "%s yetenekli" % fam)
	assert(Abilities.NO_ABILITY_IDS.has("rat1") and Abilities.NO_ABILITY_IDS.has("mantar2"))
	assert(Abilities.bursts_on_death("mantar2") and not Abilities.bursts_on_death("mantar3"))


func test_charge_length_reaches_past_target() -> void:
	for d in [80.0, 140.0, 200.0]:
		var t: float = Abilities.charge_time_for(d)
		var l: float = Abilities.charge_length(t)
		assert(l >= d, "hücum hedefi geçmeli: d=%s l=%s" % [d, l])
		assert(l <= d + float(Abilities.ORK_CHARGE["over"]) + 60.0, "hücum fazla uzun: d=%s l=%s" % [d, l])


func test_ork_charge_windup_then_thrust() -> void:
	var pair: Array = _make("ork1")
	var stub: StubEnemy = pair[0]
	var ab = pair[1]
	var pl := _player_at(Vector2(150, 0))
	ab._cd = 0.0
	ab._entry_delay = 0.0
	ab.process(0.016, pl, 150.0)
	assert(stub.ability_move_lock > 0.0 and ab._pending > 0.0, "hücum önce kurulur")
	assert(stub.thrusts == 0)
	for i in 50:
		ab.process(0.016, pl, 150.0)
	assert(stub.thrusts > 0 and stub.attack_anim_calls == 1, "kurulumdan sonra itiş + klip: %s" % stub.thrusts)
	stub.queue_free()
	_drop(pl)


func test_war_cry_surges_self() -> void:
	var pair: Array = _make("ork3")
	var stub: StubEnemy = pair[0]
	var ab = pair[1]
	var pl := _player_at(Vector2(200, 0))
	ab._cd2 = 0.0
	ab._cd = 99.0
	ab.process(0.016, pl, 200.0)
	assert(ab._pending2 > 0.0, "nara kuruluyor")
	for i in 60:
		ab.process(0.016, pl, 200.0)
	assert(stub.surges.size() >= 1 and str(stub.surges[0][0]) == "cry", "nara kendini coşturur: %s" % [stub.surges])
	stub.queue_free()
	_drop(pl)


func test_slam_hits_once_inside_radius_only_when_authoritative() -> void:
	var src := StubEnemy.new()
	add_child(src)
	src.global_position = Vector2(1000, 1000)
	var inside := _player_at(Vector2(1050, 1000))
	var outside := StubPlayer.new()
	outside.add_to_group("remote_players")
	add_child(outside)
	outside.global_position = Vector2(1000 + 200, 1000)
	for auth in [true, false]:
		var n := _fx(SlamScript, {"warn": 0.3, "radius": 78.0, "lvl": 3}, src.global_position, auth, src, 12.0)
		for i in 10:
			n._process(0.016)
		assert(inside.hits.size() == (0 if auth else 1), "uyarıda hasar yok")
		for i in 60:
			n._process(0.016)
		n.queue_free()
	assert(inside.hits.size() == 1 and str(inside.hits[0][1]) == "golem_slam", "tek yetkili isabet: %s" % [inside.hits])
	assert(outside.hits.is_empty(), "yarıçap dışı vurulmaz")
	outside.remove_from_group("remote_players")
	outside.queue_free()
	_drop(inside)
	src.queue_free()


func test_slam_cancels_when_caster_frozen() -> void:
	var src := StubEnemy.new()
	add_child(src)
	src.incapacitated = true
	var pl := _player_at(Vector2(10, 0))
	var n := _fx(SlamScript, {"warn": 0.4, "radius": 78.0, "lvl": 1}, Vector2.ZERO, true, src, 12.0)
	n._process(0.016)
	assert(n.is_queued_for_deletion() and pl.hits.is_empty(), "donan golemin sarsıntısı iptal")
	_drop(pl)
	src.queue_free()


func test_spore_burst_hits_once() -> void:
	var pl := _player_at(Vector2(2030, 2000))
	var n := _fx(SporesScript, {"warn": 0.2, "radius": 46.0}, Vector2(2000, 2000), true, null, 5.0)
	assert(n.is_in_group(Abilities.SPORE_BURST_GROUP))
	for i in 8:
		n._process(0.016)
	assert(pl.hits.is_empty())
	for i in 40:
		n._process(0.016)
	assert(pl.hits.size() == 1 and str(pl.hits[0][1]) == "spore_burst", "%s" % [pl.hits])
	n.queue_free()
	_drop(pl)


func test_boulder_lands_as_boulder_hit() -> void:
	var pl := _player_at(Vector2(3010, 3000))
	var n := _fx(BoulderScript, {"from": Vector2(-120, -40), "warn": 0.3, "radius": 44.0, "lvl": 3}, Vector2(3000, 3000), true, null, 15.0)
	for i in 25:
		n._process(0.016)
	assert(n._landed, "kaya düştü")
	var slam: Node = null
	for c in get_tree().current_scene.get_children():
		if c.get_script() == SlamScript:
			slam = c
	if slam == null:
		for c in get_tree().root.find_children("*", "Node2D", true, false):
			if c.get_script() == SlamScript:
				slam = c
	assert(slam != null, "kaya düşünce çarpma efekti doğar")
	for i in 10:
		slam._process(0.016)
	assert(pl.hits.size() == 1 and str(pl.hits[0][1]) == "boulder", "%s" % [pl.hits])
	slam.queue_free()
	n.queue_free()
	_drop(pl)


func test_fx_images_are_solid() -> void:
	for img: Image in [ShotScript.build_image("spore"), BoulderScript.build_image()]:
		var solid: int = 0
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				if img.get_pixel(x, y).a > 0.5:
					solid += 1
		assert(solid > 20, "doku dolu olmalı: %d" % solid)


func test_surge_fx_runs_and_hides() -> void:
	var host := Node2D.new()
	add_child(host)
	var fx: Node2D = SurgeScript.new()
	host.add_child(fx)
	fx.call("restart", "sprint", 0.3)
	for i in 10:
		host.position += Vector2(4, 0)
		fx._process(0.016)
	assert(fx.visible)
	for i in 120:
		fx._process(0.016)
	assert(not fx.visible and not fx.is_processing(), "coşku bitince gizlenir")
	fx.call("restart", "cry", 0.5)
	assert(fx.visible and fx.is_processing())
	host.queue_free()


func test_player_effects_for_new_kinds() -> void:
	assert(PlayerScript.ENEMY_POISON_BY_KIND.has("spore") and PlayerScript.ENEMY_POISON_BY_KIND.has("spore_burst"))
	assert(not PlayerScript.ENEMY_POISON_BY_KIND.has("golem_slam"), "sarsıntı zehirlemez, yavaşlatır")
	assert(float(Abilities.GOLEM_SLAM["slow"]) > 0.0 and float(Abilities.GOLEM_SLAM["slow_t"]) > 0.0)


func test_ring_leaves_a_gap() -> void:
	var pts := PackedVector2Array()
	for i in range(72):
		pts.append(Vector2.from_angle(float(i) / 72.0 * TAU + 0.01) * 500.0)
	for gap in [0, 5, 11]:
		var spots: PackedVector2Array = Siege.ring_spots(pts, Vector2.ZERO, gap)
		assert(spots.size() == Siege.RING_SECTORS - Siege.RING_GAP, "boşluk dışı her dilimden bir nokta: %d" % spots.size())
		for s: Vector2 in spots:
			var b: int = int(fposmod(s.angle(), TAU) / TAU * float(Siege.RING_SECTORS))
			assert(posmod(b - gap, Siege.RING_SECTORS) >= Siege.RING_GAP, "boşluk diliminde nokta olmamalı")


func test_wall_spots_stay_in_one_arc() -> void:
	var pts := PackedVector2Array()
	for i in range(72):
		pts.append(Vector2.from_angle(float(i) / 72.0 * TAU) * 500.0)
	var spots: PackedVector2Array = Siege.wall_spots(pts, Vector2.ZERO, 0.0)
	assert(spots.size() >= Siege.WALL_MIN_SPOTS and spots.size() <= Siege.WALL_SPOTS)
	for s: Vector2 in spots:
		assert(absf(angle_difference(0.0, s.angle())) <= deg_to_rad(Siege.WALL_ARC_DEG) * 0.5 + 0.01)
	var half := PackedVector2Array()
	for p in pts:
		if p.x < 0.0:
			half.append(p)
	var moved: PackedVector2Array = Siege.wall_spots(half, Vector2.ZERO, 0.0)
	assert(moved.size() >= Siege.WALL_MIN_SPOTS, "bu yönde kıyı yoksa başka yön denenir")


func test_runner_roster_and_sizes() -> void:
	assert(Siege.runner_roster(["golem1", "gnoll2", "lich1"]) == ["gnoll2"])
	assert(Siege.runner_roster(["golem1", "agac2", "bitki1"]).is_empty())
	assert(Siege.size_for("halka", 1) == int(Siege.SIZE["halka"]))
	assert(Siege.size_for("halka", 3) > Siege.size_for("halka", 1))
	for i in 30:
		assert(Siege.pick_kind("akin") != "akin", "aynı kuşatma üst üste gelmez")
	var o := Vector2(100, 0)
	var d := Vector2.RIGHT
	assert(Siege.runner_spot(o, d, 0).x == o.x and Siege.runner_spot(o, d, 4).x < o.x, "sürü yolun gerisine dizilir")
	for k in 14:
		assert(is_equal_approx(Siege.runner_spot(o, d, k).y, o.y), "akın tek sıra: hepsi yol ekseninde")
	assert(is_equal_approx(Siege.runner_spot(o, d, 1).distance_to(Siege.runner_spot(o, d, 2)), Siege.AKIN_ROW) and Siege.AKIN_ROW <= 14.0, "sıra sık")


func test_stampede_tramples_once() -> void:
	var siege: Node = Siege.new()
	add_child(siege)
	var pl := _player_at(Vector2(4000, 4000))
	var runner := StubEnemy.new()
	add_child(runner)
	runner.global_position = Vector2(4010, 4000)
	siege._runners.append({"ref": weakref(runner), "until": 10.0, "hit": {}})
	siege._tick_runners()
	siege._tick_runners()
	assert(pl.hits.size() == 1 and str(pl.hits[0][1]) == "stampede", "%s" % [pl.hits])
	assert(is_equal_approx(float(pl.hits[0][0]), runner.contact_damage * Siege.AKIN_TRAMPLE_MULT))
	siege._clock = 11.0
	siege._tick_runners()
	assert(siege._runners.is_empty(), "koşu bitince takip biter")
	runner.queue_free()
	siege.queue_free()
	_drop(pl)


func test_back_line_profiles() -> void:
	for map_id in ["dort_kose", "col_ada", "bataklik_ada", "kis_ada"]:
		var prof: Dictionary = MapProfiles.get_profile(map_id)
		var back: Dictionary = prof.get("arka_saf", {})
		assert(not back.is_empty(), "%s arka safı olmalı" % map_id)
		for id in back["ids"]:
			assert(Spawner.SCENES.has(id), "%s sahnesi kayıtlı olmalı" % id)
		var from: int = int(back["tier_from"])
		assert(Spawner.back_line_id(prof, from - 1, 0.0) == "", "eşikten önce arka saf yok")
		assert(Spawner.back_line_id(prof, from, 0.0) != "", "eşikte arka saf gelir")
		assert(Spawner.back_line_id(prof, from, 0.99) == "", "pay dışı zar normal yaratık")
