extends Node

## Felix (Assasin) R = Gölge Düğümü (id 16, 2026-12-22; eski Gölge Hücumu'nun yerine).
## Gerçek Player ile: ip çizme, elle / otomatik kapanma, hapis, hasar payları, sıvışma, evrimler, iptal koşulları.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const KnotMath := preload("res://scripts/assasin_knot_math.gd")
const KnotScript: GDScript = preload("res://scripts/assasin_knot.gd")
const ASSASIN_ROSTER_ID := 5


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var is_elite: bool = false
	var anchored: bool = false
	var is_frozen: bool = false
	var health: float = 1000.0
	var max_health: float = 1000.0
	var damage_taken: float = 0.0
	var hits: Array = []
	var carried: int = 0

	func take_damage(amount: float, _crit: bool = false, _pen: float = 0.0, _is_area: bool = false) -> void:
		damage_taken += amount
		hits.append(amount)

	func carry_to(pos: Vector2, _hold: float) -> void:
		carried += 1
		global_position = pos


var _spawned: Array[Node] = []
var _prev_scene: Node = null


func _enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	e.global_position = pos
	_spawned.append(e)
	return e


func _setup() -> CharacterBody2D:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	GameManager.selected_char_id = ASSASIN_ROSTER_ID
	GameManager.selected_character = ASSASIN_ROSTER_ID
	var p: CharacterBody2D = PlayerScene.instantiate()
	add_child(p)
	p.global_position = Vector2(500.0, 500.0)
	p.item_shield_max = 1000.0
	p.item_shield_hp = 1000.0
	p.crit_chance_bonus = -10.0
	_spawned.append(p)
	return p


func _cleanup() -> void:
	for k in _knots():
		k.free()
	for node: Node in _spawned:
		if is_instance_valid(node):
			node.free()
	_spawned.clear()
	get_tree().current_scene = _prev_scene


func _knots() -> Array:
	return get_children().filter(func(n: Node) -> bool: return n.get_script() == KnotScript)


func _wait(sec: float) -> void:
	for _i in range(ceili(sec * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


func _walk_arc(p: Node2D, c: Vector2, r: float, turns: float, sec: float) -> void:
	var n: int = ceili(sec * Engine.physics_ticks_per_second)
	for i in range(n + 1):
		p.global_position = c + Vector2.from_angle(TAU * turns * float(i) / float(n)) * r
		await get_tree().physics_frame


func test_math() -> void:
	assert(is_equal_approx(KnotMath.hit_share(false) * KnotMath.TICKS + KnotMath.hit_share(true), 1.0), "vuruş payları toplam 1 etmeli")
	assert(is_zero_approx(KnotMath.press(0.0)) and is_equal_approx(KnotMath.press(KnotMath.PRESS_TIME), 1.0) and KnotMath.PRESS_TIME < KnotMath.TRAP_TIME, "tam sıkışma kapanıştan önce biter")
	assert(KnotMath.pack_radius(60.0, 5) < KnotMath.pack_radius(60.0, 40) and KnotMath.pack_radius(60.0, 400) <= 60.0 * KnotMath.PACK_MAX_SHARE, "az yaratık daha dar sıkışır")
	assert(KnotMath.pack_offset(Vector2(50.0, 0.0), 50.0, 10.0).length() <= 10.0 and KnotMath.pack_offset(Vector2(3.0, 0.0), 3.0, 10.0).is_equal_approx(Vector2(3.0, 0.0)), "sıkışma içeri çeker, dışarı itmez")
	for flip: float in [1.0, -1.0]:
		var oval := PackedVector2Array()
		for i in range(40):
			var g: float = TAU * float(i) / 40.0 * flip
			oval.append(Vector2(cos(g) * 90.0, sin(g) * 25.0))
		var ring: PackedVector2Array = KnotMath.noose(oval, 12.0)
		for i in range(40):
			assert(absf(ring[i].length() - 12.0) < 0.01 and ring[i].dot(oval[i]) > 0.0, "ilmek noktası kendi yönünde kapanmalı")
	assert(KnotMath.tick_time(KnotMath.TICKS - 1) < KnotMath.TRAP_TIME, "ara vuruşlar patlamadan önce biter")
	assert(KnotMath.MANUAL_RATIO > KnotMath.AUTO_RATIO and KnotMath.MANUAL_HP > KnotMath.AUTO_HP and KnotMath.MANUAL_HP_BOSS > KnotMath.AUTO_HP_BOSS, "kendin kapatmak avantajlı")
	var eight := PackedVector2Array()
	for i in range(120):
		var a: float = TAU * float(i) / 120.0
		eight.append(Vector2(sin(a) * 100.0, sin(a * 2.0) * 60.0 + 0.01))
	var parts: Array[PackedVector2Array] = KnotMath.simple_loops(KnotMath.resample(eight, 71, true))
	assert(parts.size() == 2, "sekiz çizgisi iki halkaya bölünmeli: %d" % parts.size())
	for q in parts:
		assert(not Geometry2D.triangulate_polygon(q).is_empty(), "her parça üçgenlenebilmeli")


func test_manual_loop_traps_shrinks_and_hits() -> void:
	var p := _setup()
	var c := Vector2(500.0, 500.0)
	var mid := _enemy(c + Vector2(20.0, 0.0))
	var boss := _enemy(c + Vector2(-15.0, 10.0))
	boss.is_boss = true
	var out := _enemy(c + Vector2(200.0, 0.0))
	p.global_position = c + Vector2(50.0, 0.0)
	assert(p.get_skill3_id() == 16, "R id 16")
	var speed0: float = p.get_effective_move_speed()
	p._activate_skill3()
	assert(p.skill3_state == "active", "hedef olmasa da açılmalı")
	assert(is_equal_approx(p.get_effective_move_speed(), speed0 * 1.3), "%30 hız")
	assert(is_equal_approx(p._assasin_knot_dodge(), 0.3) and p.is_ghost_now(), "sıvışma + içinden geçme")
	await _walk_arc(p, c, 50.0, 1.05, 2.5)
	var k: Node2D = _knots()[0]
	assert(k.manual_loops == 1 and k.loop_count() == 1, "bir halka elle kapanmalı: %d / %d" % [k.manual_loops, k.loop_count()])
	await _wait(1.0)
	assert(mid.carried > 0 and mid.global_position.distance_to(c) < 15.0, "halka daraldıkça yaratık içeri çekilmeli: %s" % mid.global_position)
	assert(boss.carried == 0, "boss hapsolmamalı")
	await _wait(1.3)
	var pw: float = p.damage_bonus * 15.0
	assert(mid.hits.size() == 5 and absf(mid.damage_taken - (pw + 200.0)) < 5.0, "4 ara vuruş + kapanış, toplam %%1500 + %%20 can: %s" % str(mid.hits))
	assert(boss.hits.size() == 5 and absf(boss.damage_taken - (pw + 25.0)) < 5.0, "boss: %%1500 + %%2,5 can: %s" % boss.damage_taken)
	assert(out.hits.is_empty(), "dışarıdaki yaratığa vurmamalı")
	_cleanup()


func test_open_rope_joins_itself_and_hits_less() -> void:
	var p := _setup()
	var c := Vector2(500.0, 500.0)
	var mid := _enemy(c)
	p.global_position = c + Vector2(70.0, 0.0)
	p._activate_skill3()
	await _walk_arc(p, c, 70.0, 0.7, 1.5)
	assert(_knots()[0].loop_count() == 0, "açık yay kapanmamalı")
	p.skill3_timer = 0.01
	await _wait(0.1)
	assert(p.skill3_state == "cooldown", "süre bitince beklemeye geçmeli")
	assert(is_zero_approx(p._assasin_knot_dodge()), "sıvışma ultiyle biter")
	await _wait(2.4)
	assert(absf(mid.damage_taken - (p.damage_bonus * 10.0 + 120.0)) < 5.0, "otomatik: %%1000 + %%12: %s" % mid.damage_taken)
	await _wait(0.8)
	assert(_knots().is_empty(), "iş bitince düğüm düğümü silinmeli")
	_cleanup()


func test_standing_still_or_line_makes_no_loop() -> void:
	var p := _setup()
	var e := _enemy(p.global_position + Vector2(50.0, 0.0))
	p._activate_skill3()
	for i in range(60):
		p.global_position += Vector2(2.0, 0.0)
		await get_tree().physics_frame
	p.skill3_timer = 0.01
	await _wait(2.5)
	assert(e.hits.is_empty(), "düz çizgi halka sayılmamalı")
	assert(_knots().is_empty(), "düz ipten sonra düğüm kalmamalı")
	_cleanup()


func test_cancel_when_indoors_and_no_cast_there() -> void:
	var p := _setup()
	var c := Vector2(500.0, 500.0)
	var mid := _enemy(c)
	p.global_position = c + Vector2(60.0, 0.0)
	p._activate_skill3()
	await _walk_arc(p, c, 60.0, 0.8, 1.0)
	p.is_indoors = true
	await _wait(0.1)
	assert(p.skill3_state == "cooldown", "eve girince ulti bitmeli")
	await _wait(2.6)
	assert(mid.hits.is_empty(), "iptalde otomatik birleşme olmamalı")
	p.skill3_state = "ready"
	p._activate_skill3()
	assert(p.skill3_state == "ready", "evde açılmamalı")
	p.is_indoors = false
	_cleanup()


func test_evolutions() -> void:
	var p := _setup()
	assert(is_equal_approx(p.assasin_knot_chain_mult(2), 1.0), "evrimsiz çarpan yok")
	p.apply_skill_evolution("assasin_r1", true)
	assert(is_equal_approx(p.assasin_knot_chain_mult(0), 1.0) and is_equal_approx(p.assasin_knot_chain_mult(2), 1.5), "Sıkı Düğüm %25'er artar")
	var near := _enemy(p.global_position + Vector2(100.0, 5.0))
	var far := _enemy(p.global_position + Vector2(100.0, 70.0))
	p.apply_skill_evolution("assasin_rf", true)
	p._activate_skill3()
	for i in range(100):
		p.global_position += Vector2(2.0, 0.0)
		await get_tree().physics_frame
	await _wait(1.0)
	assert(near.hits.size() >= 2 and near.hits.size() <= 5, "ipe değen yarım saniyede bir vurulmalı: %d" % near.hits.size())
	assert(is_equal_approx(near.hits[0], p.damage_bonus * 0.8), "ip hasarı %80")
	assert(far.hits.is_empty(), "uzaktaki vurulmamalı")
	_cleanup()


func test_open_rope_stops_creatures() -> void:
	var p := _setup()
	var o: Vector2 = p.global_position
	p._activate_skill3()
	for i in range(75):
		p.global_position += Vector2(4.0, 0.0)
		await get_tree().physics_frame
	assert(_knots()[0].loop_count() == 0, "ip açık")
	var slow := _enemy(o + Vector2(150.0, 60.0))
	var fast := _enemy(o + Vector2(90.0, -60.0))
	var slant := _enemy(o + Vector2(40.0, 50.0))
	var boss := _enemy(o + Vector2(200.0, 60.0))
	boss.is_boss = true
	var free := _enemy(o + Vector2(-60.0, 60.0))
	await get_tree().physics_frame
	for i in range(90):
		slow.global_position += Vector2(0.0, -1.5)
		fast.global_position += Vector2(0.0, 12.0)
		slant.global_position += Vector2(1.0, -1.5)
		boss.global_position += Vector2(0.0, -1.5)
		free.global_position += Vector2(0.0, -1.5)
		await get_tree().physics_frame
	assert(slow.global_position.y > o.y + 4.0, "yürüyen yaratık açık ipi geçemez: %s" % (slow.global_position - o))
	assert(fast.global_position.y < o.y - 0.0, "hızlı yaratık da geçemez: %s" % (fast.global_position - o))
	assert(slant.global_position.y > o.y + 4.0 and slant.global_position.x > o.x + 90.0, "çapraz gelen ip boyunca kayar: %s" % (slant.global_position - o))
	assert(boss.global_position.y < o.y - 40.0, "boss geçer")
	assert(free.global_position.y < o.y - 40.0, "ipin olmadığı yerden geçilir")
	p.is_indoors = true
	await _wait(0.6)
	for i in range(60):
		slow.global_position += Vector2(0.0, -1.5)
		await get_tree().physics_frame
	assert(slow.global_position.y < o.y - 40.0, "ip çözülünce yol açılır")
	p.is_indoors = false
	_cleanup()


func test_rope_block_is_cheap_with_horde() -> void:
	var p := _setup()
	var o: Vector2 = p.global_position
	p._activate_skill3()
	for i in range(200):
		p.global_position = o + Vector2(float(i) * 4.0, sin(float(i) * 0.1) * 60.0)
		await get_tree().physics_frame
	for i in range(300):
		_enemy(o + Vector2(float(i % 60) * 13.0, float(i / 60) * 24.0 - 48.0))
	await _wait(0.1)
	var k: Node2D = _knots()[0]
	var t0: int = Time.get_ticks_usec()
	for i in range(20):
		k._block_creatures()
	var ms: float = float(Time.get_ticks_usec() - t0) / 20000.0
	print("KNOT_BLOCK_MS %.3f" % ms)
	assert(ms < 4.0, "300 yaratıkla ip engeli: %.2f ms" % ms)
	_cleanup()


func test_big_horde_loop_is_cheap() -> void:
	var p := _setup()
	var c := Vector2(500.0, 500.0)
	for i in range(150):
		_enemy(c + Vector2.from_angle(float(i)) * (float(i % 15) * 3.0))
	p.global_position = c + Vector2(55.0, 0.0)
	p._activate_skill3()
	await _walk_arc(p, c, 55.0, 1.05, 2.5)
	var k: Node2D = _knots()[0]
	assert(k.loop_count() == 1, "halka kapanmalı")
	var t0: int = Time.get_ticks_usec()
	for i in range(20):
		k._physics_process(0.001)
		k._draw_all()
	var ms: float = float(Time.get_ticks_usec() - t0) / 20000.0
	print("KNOT_FRAME_MS %.3f" % ms)
	assert(ms < 6.0, "150 yaratıkla kare maliyeti: %.2f ms" % ms)
	_cleanup()


func test_remote_copy_follows_events() -> void:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	var rp: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.global_position = Vector2(300.0, 300.0)
	rp.assasin_knot_event("start", {})
	assert(_knots().size() == 1 and _knots()[0].tracking and not _knots()[0].authoritative, "uzak kopya doğmalı")
	var poly := PackedVector2Array()
	for i in range(30):
		poly.append(Vector2(300.0, 300.0) + Vector2.from_angle(TAU * i / 30.0) * 50.0)
	rp.assasin_knot_event("loop", {"p": poly, "a": false, "e": PackedInt32Array(), "r": PackedVector2Array([Vector2(350, 300), Vector2(360, 300)])})
	assert(_knots()[0].loop_count() == 1 and _knots()[0].rope_points().size() == 2, "halka + kalan ip")
	rp.assasin_knot_event("end", {"j": false})
	await _wait(3.2)
	assert(_knots().is_empty(), "uzak kopya kendini silmeli")
	_cleanup()
