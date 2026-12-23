extends Node

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const ChargeScript: GDScript = preload("res://scripts/minotaur_charge.gd")
const MathScript: GDScript = preload("res://scripts/minotaur_math.gd")
const WallScript: GDScript = preload("res://scripts/pembe_wall.gd")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const PM: GDScript = preload("res://scripts/pembe_math.gd")
const DT := 1.0 / 60.0
const ORIGIN := Vector2(7000.0, 7000.0)
const HUGE := 1000000.0

var _made: Array[Node] = []


class StubEnemy extends Node2D:
	var ability_move_lock: float = 0.0
	var contact_damage: float = 100.0
	var is_dead: bool = false

	func _has_line_of_sight(_t: Node2D) -> bool:
		return true

	func _update_facing(_d: Vector2) -> void:
		pass

	func on_ability_vfx(_kind: String, _data: Dictionary) -> void:
		pass


class StubPlayer extends Node2D:
	var is_dead: bool = false
	var velocity: Vector2 = Vector2.ZERO
	var hits: Array = []

	func take_special_damage(amount: float, _source: Node2D, _kind: String) -> void:
		hits.append(amount)

	func take_damage(amount: float, _source: Node2D = null) -> void:
		hits.append(amount)

	func apply_boss_fling(_dir: Vector2, _dist: float) -> void:
		pass


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	for g: String in ["pembe_walls", "pembe_wall_targets", "enemies"]:
		for n: Node in get_tree().get_nodes_in_group(g):
			if is_instance_valid(n):
				n.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()


func _add(n: Node) -> Node:
	add_child(n)
	_made.append(n)
	return n


func _begin() -> void:
	_cleanup()
	if get_tree().current_scene == null:
		get_tree().current_scene = self


func _player(pos: Vector2) -> StubPlayer:
	var p := StubPlayer.new()
	p.add_to_group("player")
	_add(p)
	p.global_position = pos
	return p


func _phys(n: int) -> void:
	for _i in range(n):
		await get_tree().physics_frame


func _wall(id: int, feet: Vector2, dir: Vector2, authority: bool = true) -> Node2D:
	var w: Node2D = NetworkManager.spawn_pembe_wall(self, 0, id, dir, feet, HUGE, false, authority)
	await _phys(50)
	return w


func _center(w: Node2D) -> Vector2:
	return w.global_position + w._center_art * PM.WORLD_TEXEL


func _charge_at_player(wall_dir_from_player: Vector2, behind_boss: bool) -> Array:
	_begin()
	var p: StubPlayer = _player(ORIGIN + Vector2(200.0, 0.0))
	var feet: Vector2 = ORIGIN if behind_boss else p.global_position
	var w: Node2D = await _wall(1, feet, wall_dir_from_player)
	var e := StubEnemy.new()
	_add(e)
	e.global_position = ORIGIN
	var mc: RefCounted = ChargeScript.new()
	mc.setup(e)
	mc._cd = 0.0
	mc.forced_mode = MathScript.MODE_HORN
	var t: float = 0.0
	while t < 4.0 and mc.phase != ChargeScript.Phase.RECOVER:
		mc.process(DT, p, e.global_position.distance_to(p.global_position))
		t += DT
	return [w.is_broken(), p.hits.duplicate(), e.global_position.x - ORIGIN.x]


func test_horn_charge_breaks_the_wall_passes_through_and_hits_30_percent_weaker() -> void:
	var r: Array = await _charge_at_player(Vector2.LEFT, false)
	assert(r[0], "boynuz hücumu duvarı kırar")
	assert(r[1].size() == 1 and is_equal_approx(r[1][0], 100.0 * MathScript.HORN_DAMAGE_MULT * 0.7), "kırıp geçince %%30 az hasar: %s" % str(r[1]))
	assert(r[2] > 300.0, "duvardan geçip şeridin sonuna gider: %s" % r[2])
	_cleanup()


func test_wall_behind_the_charge_stays_and_damage_is_full() -> void:
	var r: Array = await _charge_at_player(Vector2.LEFT, true)
	assert(not r[0], "arkadaki duvar kırılmaz")
	assert(r[1].size() == 1 and is_equal_approx(r[1][0], 100.0 * MathScript.HORN_DAMAGE_MULT), "tam hasar: %s" % str(r[1]))
	_cleanup()


func test_boss_melee_swing_breaks_in_one_hit_but_normal_creature_only_chips() -> void:
	_begin()
	var w: Node2D = await _wall(2, ORIGIN, Vector2.RIGHT)
	var proxy: Node2D = get_tree().get_nodes_in_group("pembe_wall_targets")[0]
	var e: Node2D = EnemyScene.instantiate()
	_add(e)
	e.global_position = proxy.global_position + Vector2(10.0, 0.0)
	e._apply_melee_hit(proxy)
	assert(not w.is_broken() and is_equal_approx(float(w.hp), HUGE - float(e.contact_damage)), "sıradan yaratık yalnız hasar verir: %s" % w.hp)
	e.is_boss = true
	e._apply_melee_hit(proxy)
	assert(w.is_broken(), "boss yakın vuruşu tek seferde kırar")
	_cleanup()


func test_boss_swing_at_a_player_through_the_wall_breaks_it() -> void:
	_begin()
	var w: Node2D = await _wall(3, ORIGIN, Vector2.RIGHT)
	var c: Vector2 = _center(w)
	var p: StubPlayer = _player(c - Vector2(12.0, 0.0))
	var e: Node2D = EnemyScene.instantiate()
	_add(e)
	e.is_boss = true
	e.global_position = c + Vector2(12.0, 0.0)
	e._apply_melee_hit(p)
	assert(w.is_broken(), "duvarın içinden geçen vuruş duvarı kırar")
	assert(p.hits.size() == 1, "oyuncuya vuruş eskisi gibi: %s" % str(p.hits))
	_cleanup()


func test_area_swings_respect_range_cone_and_host_copy() -> void:
	_begin()
	var w: Node2D = await _wall(4, ORIGIN, Vector2.RIGHT)
	var c: Vector2 = _center(w)
	var from: Vector2 = c + Vector2(80.0, 0.0)
	assert(not WallScript.smash_around(get_tree(), from, 60.0), "menzil dışı kırılmaz")
	assert(not WallScript.smash_around(get_tree(), from, 120.0, Vector2.RIGHT, deg_to_rad(40.0)), "koninin arkasındaki kırılmaz")
	assert(WallScript.smash_around(get_tree(), from, 120.0, Vector2.LEFT, deg_to_rad(40.0)) and w.is_broken(), "konideki kırılır")
	var copy: Node2D = await _wall(5, ORIGIN + Vector2(600.0, 0.0), Vector2.RIGHT, false)
	assert(not WallScript.smash_around(get_tree(), _center(copy), 100.0) and not copy.is_broken(), "host olmayan kopyayı yalnız host yayını kırar")
	_cleanup()


func _swept_boss_breaks_wall(id: String) -> bool:
	_begin()
	var sp: Node = SpawnerScript.new()
	_add(sp)
	sp.max_concurrent_enemies = 100000
	var p: StubPlayer = _player(ORIGIN)
	var b: Node2D = sp._spawn_boss_group([id], 10)[0]
	b.global_position = ORIGIN + Vector2(40.0, 0.0)
	await _phys(2)
	var w: Node2D = NetworkManager.spawn_pembe_wall(self, 0, 6, Vector2.RIGHT, p.global_position, HUGE, false, true)
	var frames: int = 0
	while frames < 600 and not w.is_broken():
		await get_tree().physics_frame
		frames += 1
	var broke: bool = w.is_broken()
	_cleanup()
	return broke


func test_pushed_bosses_reach_the_wall_and_break_it_even_the_big_ones() -> void:
	## madde 1078: gonca1 köklü/sabit (F_ANCHORED) - itilmez, yürümez; bu yüzden listede değil (test_gonca_boss sabitliği sınar)
	for id: String in ["wendigo1", "balkabagi1"]:
		assert(await _swept_boss_breaks_wall(id), "%s itildiği duvara yetişip kırar" % id)
