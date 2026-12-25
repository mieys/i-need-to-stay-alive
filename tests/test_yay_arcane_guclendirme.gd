extends Node

## Yay (her atışta düz ok demeti + ikinci demet + 3 demetlik coşku) ve Arcane (her isabette yarık; final = 8 sn'de bir Kara Güneş).

const BowScript: GDScript = preload("res://scripts/weapon_traits/uclu_ok.gd")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const ARROW := "res://scenes/arrow_projectile.tscn"

var _made: Array[Node] = []
var _prev_scene: Node = null
var _saved: Array = []
var _arrows: Array = []


func _begin_run(key: String, upgrades: Dictionary) -> Node:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	_saved = GameManager.owned_weapons.duplicate(true)
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry(key, 1, 0)]
	var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	add_child(p)
	_made.append(p)
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.free()
	p.owned_weapon_nodes.clear()
	p.global_position = Vector2(5000.0, 5000.0)
	assert(p.buy_weapon_copy(key, 1))
	var weapon: Node = p.owned_weapon_nodes[0]
	weapon.set_physics_process(false)
	weapon.set_process(false)
	(weapon.get_node("FireTimer") as Timer).stop()
	(weapon.get("enchant_behavior").get("stats") as Dictionary).merge(upgrades, true)
	child_entered_tree.connect(_count)
	return weapon


func _count(n: Node) -> void:
	if n.scene_file_path == ARROW:
		_arrows.append(n)


func _foe(pos: Vector2) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	_made.append(e)
	e.global_position = pos
	e.set("max_health", 60000.0)
	e.set("health", 60000.0)
	return e


func _finish() -> void:
	child_entered_tree.disconnect(_count)
	GameManager.owned_weapons = _saved
	get_tree().current_scene = _prev_scene
	for n in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	for c in get_children():
		c.queue_free()
	_arrows.clear()
	await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


func test_bundle_is_symmetric() -> void:
	var a: Array = BowScript.bundle_offsets(4)
	assert(a.size() == 4 and is_equal_approx(a[0].y, -a[1].y) and is_equal_approx(a[0].x, a[1].x) and a[2].y > a[0].y and a[2].x < a[0].x)


func _assert_parallel(from: int, to: int) -> void:
	var d: Vector2 = _arrows[from].direction
	for i in range(from, to):
		assert((_arrows[i].direction as Vector2).is_equal_approx(d), "demetteki oklar aynı yöne uçar")


func test_bow_base_fires_three_arrows_every_shot() -> void:
	var w: Node = _begin_run("yay", {})
	var foe: Node2D = _foe(Vector2(5200.0, 5000.0))
	await get_tree().physics_frame
	_arrows.clear()
	for i in 3:
		w.call("_fire_at", foe)
	assert(_arrows.size() == 9, "3 atış x 3 ok: %d" % _arrows.size())
	var main_dmg: float = float(_arrows[0].damage)
	assert(main_dmg > 0.0 and absf(float(_arrows[1].damage) / main_dmg - 0.4) < 0.01, "yan ok %40")
	_assert_parallel(0, 9)
	assert(absf(_arrows[1].global_position.y - _arrows[2].global_position.y) > 12.0, "oklar yan yana, üst üste değil")
	await _wait(0.3)
	assert(_arrows.size() == 9, "geliştirmesiz ikinci demet yok: %d" % _arrows.size())
	await _finish()


func test_bow_full_upgrade_echo_pierce_and_storm() -> void:
	var w: Node = _begin_run("yay", {"fan_extra": 6, "fan_dmg": 0.5, "fan_echo": 0.35, "storm_volleys": 3, "pierce": 1})
	var foe: Node2D = _foe(Vector2(5200.0, 5000.0))
	await get_tree().physics_frame
	_arrows.clear()
	w.call("_fire_at", foe)
	assert(_arrows.size() == 7, "1 + 6 ok: %d" % _arrows.size())
	var main_dmg: float = float(_arrows[0].damage)
	for a in _arrows:
		assert(int(a.pierce_count) == 1, "yan oklar da deler")
	_assert_parallel(0, 7)
	await _wait(0.17)
	assert(_arrows.size() == 14, "ikinci yelpaze 7 ok: %d" % _arrows.size())
	if is_instance_valid(_arrows[7]):
		assert(absf(float(_arrows[7].damage) / main_dmg - 0.35) < 0.01, "ikinci yelpaze %35")
	await _wait(1.2)
	assert(_arrows.size() == 35, "fırtına 3 demet: %d" % _arrows.size())
	w.call("_fire_at", foe)
	await _wait(1.2)
	assert(_arrows.size() == 49, "6 sn dolmadan ikinci fırtına yok: %d" % _arrows.size())
	await _finish()


func test_bow_echo_survives_target_death() -> void:
	var w: Node = _begin_run("yay", {"fan_echo": 0.35})
	var foe: Node2D = _foe(Vector2(5200.0, 5000.0))
	await get_tree().physics_frame
	_arrows.clear()
	w.call("_fire_at", foe)
	_made.erase(foe)
	foe.free()
	await _wait(0.3)
	assert(_arrows.size() == 6, "hedef ölse de ikinci yelpaze çıkar: %d" % _arrows.size())
	await _finish()


func _arcane_scene(upgrades: Dictionary, at: Vector2) -> Array:
	var w: Node = _begin_run("arcane", upgrades)
	var foes: Array = [_foe(at), _foe(at + Vector2(65.0, 0.0)), _foe(at + Vector2(110.0, 0.0)), _foe(at + Vector2(190.0, 0.0))]
	for e: Node2D in foes:
		e.set("speed", 0.0)
		e.set("damage", 0.0)
	var proj := Node2D.new()
	add_child(proj)
	_made.append(proj)
	return [w.get("enchant_behavior"), foes, proj]


func test_arcane_every_hit_opens_a_rift_that_pulls_and_bursts() -> void:
	var at := Vector2(5300.0, 5000.0)
	var s: Array = _arcane_scene({}, at)
	await get_tree().physics_frame
	s[1][1].global_position = at + Vector2(35.0, 0.0)
	s[0].call("hit_extra", s[1][0], 10.0, true, s[2])
	await _wait(0.75)
	var d1: float = s[1][1].global_position.distance_to(at)
	assert(d1 < 30.0 and d1 > 12.0, "yarık yavaşça, kısa mesafe çeker: 35 -> %.1f" % d1)
	assert(s[1][2].global_position.distance_to(at) > 100.0, "uzaktaki yaratık çekilmez")
	await _wait(0.25)
	var want: float = float(s[0].call("wdmg")) * 0.6
	var lost: float = 60000.0 - float(s[1][1].health)
	assert(absf(lost - want) < want * 0.2 + 1.0, "patlama silah hasarının %%60'ı: %.1f / %.1f" % [lost, want])
	assert(float(s[1][3].health) >= 60000.0 and int(s[0].get("suns")) == 0, "menzil dışı etkilenmez, geliştirmesiz Kara Güneş yok")
	await _finish()


func test_arcane_greed_is_capped() -> void:
	var s: Array = _arcane_scene({"echo_greed": 0.05}, Vector2(5300.0, 5000.0))
	assert(is_equal_approx(float(s[0].call("greed_mult", 4)), 1.2) and is_equal_approx(float(s[0].call("greed_mult", 40)), 1.5))
	await _finish()


func test_black_sun_opens_on_interval_pulls_wide_and_bursts() -> void:
	var at := Vector2(5300.0, 5000.0)
	var s: Array = _arcane_scene({"sun_cd": 8.0}, at)
	await get_tree().physics_frame
	for i in 3:
		s[0].call("hit_extra", s[1][0], 10.0, true, s[2])
	assert(int(s[0].get("suns")) == 1, "8 sn dolmadan ikinci güneş yok, diğer isabetler normal yarık")
	await _wait(1.5)
	var d: float = s[1][2].global_position.distance_to(at)
	assert(d < 80.0, "110 birimdeki yaratık çekildi: %.1f" % d)
	var hp: float = float(s[1][2].health)
	await _wait(0.2)
	var lost: float = hp - float(s[1][2].health)
	assert(lost > float(s[0].call("wdmg")) * 2.0, "patlama %%250: %.1f" % lost)
	assert(bool(s[1][2].get("is_stunned")), "sersemler")
	assert(float(s[1][3].health) >= 60000.0, "190 birim etkilenmez")
	await _finish()
