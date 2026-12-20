extends Node

const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const EnemyScript: GDScript = preload("res://scripts/enemy.gd")
const EnemyWorldBridgeScript: GDScript = preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const SiegeScript: GDScript = preload("res://scripts/house_siege.gd")

const DT := 1.0 / 60.0

var _spawned: Array[Node] = []


func _track(node: Node) -> Node:
	_spawned.append(node)
	return node


func _cleanup() -> void:
	EnemyScript.reset_zone_owners_cache()
	for node: Node in _spawned:
		if is_instance_valid(node):
			node.free()
	_spawned.clear()


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var hits: float = 0.0

	func take_damage(amount: float, _source: Node = null) -> void:
		hits += amount


func _siege() -> HouseSiege:
	var s: HouseSiege = _track(SiegeScript.new())
	add_child(s)
	s.set_process(false)
	s.house_rect = Rect2(Vector2(-80.0, -112.0), Vector2(160.0, 112.0))
	return s


func _player(pos: Vector2) -> FakePlayer:
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	p.global_position = pos
	_track(p)
	return p


func _enemy(pos: Vector2) -> Node2D:
	EnemyScript.reset_zone_owners_cache()
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.global_position = pos
	e.speed = 90.0
	_track(e)
	return e


func _worst_inside(s: HouseSiege, enemies: Array[Node2D]) -> float:
	var worst: float = -INF
	for e: Node2D in enemies:
		if is_instance_valid(e):
			worst = maxf(worst, -s.ward_edge_dist(e.global_position))
	return worst


func test_creatures_cannot_walk_into_the_house_ward() -> void:
	var s: HouseSiege = _siege()
	var c: Vector2 = s.ward_center()
	var r: float = s.ward_radius()
	var p: FakePlayer = _player(c + Vector2(0.0, 10.0))
	var enemies: Array[Node2D] = []
	for k in 16:
		var a: float = TAU * float(k) / 16.0
		enemies.append(_enemy(c + Vector2(cos(a), sin(a) * (0.5 if sin(a) > 0.0 else 1.0)) * (r + 60.0 + 20.0 * float(k % 3))))
	await get_tree().process_frame
	var b: Node = EnemyWorldBridgeScript._instance
	b.set_physics_process(false)
	var worst: float = -INF
	for i in 360:
		b._physics_process(DT)
		worst = maxf(worst, _worst_inside(s, enemies))
	assert(int(b.world.call("block_zone_count")) == 1, "kubbe C++'a engel olarak gider")
	assert(worst <= 3.0, "yaratık kubbenin içine girdi: %.1f px" % worst)
	assert(p.hits == 0.0, "içerideki oyuncuya yakın dövüş ulaşmaz: %s" % p.hits)
	var pressing: int = s.ward_pressers([p]).size()
	assert(pressing >= 3, "oyuncuyu kovalayanlar kubbeye dayanır: %d" % pressing)
	s.shield = 0.0
	s._set_ward_down(true)
	for i in 300:
		b._physics_process(DT)
	assert(int(b.world.call("block_zone_count")) == 0, "kalkan kırılınca engel kalkar")
	assert(_worst_inside(s, enemies) > 20.0, "kırık kalkandan içeri girerler")
	b.set_physics_process(true)
	_cleanup()


func test_shots_and_guarded_players() -> void:
	var s: HouseSiege = _siege()
	var c: Vector2 = s.ward_center()
	var r: float = s.ward_radius()
	var struck: Array = []
	s.ward_struck.connect(func(at: Vector2, _st: float) -> void: struck.append(at))
	var inside := c + Vector2(30.0, 10.0)
	var outside := c + Vector2(0.0, r * 0.5 + 30.0)
	assert(HouseSiege.ward_catches(inside) and not HouseSiege.ward_catches(outside), "elips içi/dışı")
	var before: float = s.shield
	assert(HouseSiege.absorb_shot(inside, 9.0), "kubbeye çarpan atış durur")
	assert(is_equal_approx(s.shield, before - 9.0 * (1.0 - SiegeScript.SHIELD_DAMAGE_REDUCTION)) and struck.size() == 1, "atış hasarı azaltılıp kalkana: %s" % s.shield)
	assert(not HouseSiege.absorb_shot(outside, 37.0), "dışarıdaki atış geçer")
	var behind := c + Vector2(r * 0.6, -r * 0.6)
	assert(HouseSiege.ward_catches(behind) and not HouseSiege.ward_catches(c + Vector2(0.0, -r - 4.0)), "arkada kubbe görünen daire kadar: %s" % behind)
	var from := c + Vector2(-r - 10.0, 0.0)
	assert(HouseSiege.absorb_hit(from, 5.0) and struck.back() == from, "yakın dövüş vuruşu saldırganın yerinden")
	var p: FakePlayer = _player(inside - Vector2(0.0, SiegeScript.PLAYER_FEET))
	var foe: Node2D = _track(Node2D.new())
	add_child(foe)
	foe.global_position = outside
	assert(HouseSiege.guards(p, foe), "içerideki oyuncu dışarıdakinden korunur")
	foe.global_position = inside
	assert(not HouseSiege.guards(p, foe), "içeri girmiş saldırgan vurabilir")
	s.shield = 0.0
	s._set_ward_down(true)
	assert(not HouseSiege.ward_catches(inside) and not HouseSiege.guards(p, foe), "kalkan yokken koruma yok")
	_cleanup()


class HitFoe extends Node:
	var contact_damage: float = 12.0
	var normal_attack_interval: float = 1.2


func test_shield_reduces_crowd_damage() -> void:
	var s: HouseSiege = _siege()
	var foe := HitFoe.new()
	assert(is_equal_approx(HouseSiege.creature_dps(foe), 10.0), "tam yaratık hasarı (12 / 1,2 sn)")
	foe.free()
	s.shield = 5000.0
	s.apply_raid_damage(20, 1.0, 600.0)
	assert(is_equal_approx(s.shield, 5000.0 - 600.0 * (1.0 - SiegeScript.SHIELD_DAMAGE_REDUCTION)) and is_equal_approx(s.hp, SiegeScript.MAX_HP), "kalabalığın hasarı kalkanda azalır: %s" % s.shield)
	s.shield = 0.0
	s._set_ward_down(true)
	s.apply_raid_damage(20, 1.0, 600.0)
	assert(is_equal_approx(s.hp, SiegeScript.MAX_HP - float(SiegeScript.RAID_HIT_CAP) * SiegeScript.RAID_DPS), "evin canı hâlâ yavaş: %s" % s.hp)
	_cleanup()


func test_creatures_damage_ward_only_when_their_swing_lands() -> void:
	var s: HouseSiege = _siege()
	var c: Vector2 = s.ward_center()
	var r: float = s.ward_radius()
	var e: Node2D = _enemy(c + Vector2(r + 6.0, 0.0))
	await get_tree().process_frame
	var b: Node = EnemyWorldBridgeScript._instance
	b.set_physics_process(false)
	var full: float = s.shield
	s.apply_raid_damage(5, 1.0)
	assert(is_equal_approx(s.shield, full), "kubbeye dokunmak hasar vermez: %s" % s.shield)
	var struck: Array = []
	s.ward_struck.connect(func(at: Vector2, _st: float) -> void: struck.append(at))
	assert(e.call("strike_ward", c), "kenardaki yaratık kubbeye saldırır")
	assert(e.call("is_attacking_now"), "saldırı animasyonu oynar")
	assert(not e.call("strike_ward", c), "saldırı aralığı beklenir")
	var delay: float = float(e.call("attack_hit_delay"))
	if delay > 0.05:
		assert(is_equal_approx(s.shield, full), "vuruş karesinden önce hasar yok")
	for i in int(ceilf(delay / DT)) + 3:
		b._physics_process(DT)
	var dmg: float = float(e.get("contact_damage")) * (1.0 - SiegeScript.SHIELD_DAMAGE_REDUCTION)
	assert(is_equal_approx(s.shield, full - dmg), "vuruş inince kalkana yaratığın hasarı: %s / %s" % [s.shield, full - dmg])
	assert(struck.size() == 1 and (struck[0] as Vector2).distance_to(e.global_position) < 1.0, "efekt yaratığın vurduğu yerde")
	b.set_physics_process(true)
	_cleanup()
