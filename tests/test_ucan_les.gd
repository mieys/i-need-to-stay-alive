extends Node

## Uçan Leş (Arbalet özelliği, Balista yerine; kullanıcı prototipten seçti 2026-12-24, "sadece" = Domino YOK).
## Gerçek oyuncu + gerçek arbalet + gerçek yaratıklar: cıvatayla ölen yaratık fırlar, yolundakilere bir kez vurur, leşin öldürdüğü fırlamaz.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_goblin1.tscn")
const LesFx := preload("res://scripts/fx_ucan_les.gd")
const ORIGIN := Vector2(2000.0, 2000.0)

var _spawned: Array[Node] = []
var _prev_scene: Node = null
var _saved_weapons: Array = []


func _begin() -> void:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	GameManager.owned_items = []


func _finish() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	for n in get_tree().get_nodes_in_group(LesFx.GROUP):
		n.free()
	GameManager.owned_weapons = _saved_weapons
	if _prev_scene != null and is_instance_valid(_prev_scene) and _prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = _prev_scene


func _behavior(ups: Array, last: bool) -> Node:
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.global_position = ORIGIN
	p.max_health = 100000.0
	p.health = 100000.0
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	var entry: Dictionary = EnchantDefs.new_weapon_entry("crossbow", 1, 0)
	entry["enchant"] = {"id": "ucan_les", "ups": ups, "final": last}
	GameManager.owned_weapons = [entry]
	p.buy_weapon_copy("crossbow", 1)
	var beh: Node = p.owned_weapon_nodes[0].get("enchant_behavior")
	(p.owned_weapon_nodes[0].get_node("FireTimer") as Timer).stop()
	p.owned_weapon_nodes[0].set_process(false)
	p.owned_weapon_nodes[0].set_physics_process(false)
	return beh


func _enemy(at: Vector2, hp: float) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	_spawned.append(e)
	e.global_position = at
	e.set("speed", 0.0)
	e.max_health = hp
	e.health = hp
	return e


func _bolt() -> Node2D:
	var b: Node2D = (load("res://scenes/arrow_projectile.tscn") as PackedScene).instantiate()
	b.set("direction", Vector2.RIGHT)
	b.set_physics_process(false)
	add_child(b)
	b.global_position = ORIGIN + Vector2(0.0, -900.0)
	_spawned.append(b)
	return b


func _wait(sec: float) -> void:
	var t: float = 0.0
	while t < sec:
		await get_tree().process_frame
		get_tree().paused = false
		t += get_process_delta_time()


func test_killed_creature_flies_and_hits_the_line_once() -> void:
	_begin()
	var beh: Node = _behavior([], false)
	var victim: Node2D = _enemy(ORIGIN + Vector2(60.0, 0.0), 10.0)
	var on_way: Node2D = _enemy(ORIGIN + Vector2(110.0, 4.0), 90000.0)
	var weak: Node2D = _enemy(ORIGIN + Vector2(140.0, -4.0), 1.0)
	var aside: Node2D = _enemy(ORIGIN + Vector2(110.0, 70.0), 90000.0)
	var beyond: Node2D = _enemy(ORIGIN + Vector2(260.0, 0.0), 90000.0)
	await get_tree().physics_frame
	victim.take_damage(5000.0)
	beh.call("on_hit", victim, 5000.0, true, _bolt())
	var launched: int = int(beh.get("launches"))
	var bodies: Array = get_tree().get_nodes_in_group(LesFx.GROUP)
	var hidden: bool = not (victim.get("frame_sprite") as Sprite2D).visible
	await _wait(0.8)
	var ap: float = float(beh.call("ap"))
	var got: float = 90000.0 - float(on_way.health)
	var res: Array = [launched, bodies.size(), hidden, got, ap, weak.get("is_dead"), int(beh.get("launches")), float(aside.health), float(beyond.health), int(beh.get("body_hits")), (beh.get("_bodies") as Array).size()]
	print("LES ", res)
	_finish()
	assert(res[0] == 1 and res[1] == 1 and res[2], "ölen yaratık fırlamalı, kendi görüntüsü gizlenmeli: %s" % str(res))
	assert(got > ap * 0.5 and got < ap * 0.75, "yoldaki yaratık bir kez %%60 yemeli: %s" % str(res))
	assert(res[5] == true and res[6] == 1, "leş öldürür ama öldürdüğü FIRLAMAZ (Domino yok): %s" % str(res))
	assert(res[7] == 90000.0 and res[8] == 90000.0, "yandaki ve menzil dışındaki etkilenmez: %s" % str(res))
	assert(res[9] == 2 and res[10] == 0, "iki isabet, uçuş biter: %s" % str(res))


func test_living_creature_and_boss_do_not_fly() -> void:
	_begin()
	var beh: Node = _behavior([], false)
	var alive: Node2D = _enemy(ORIGIN + Vector2(60.0, 0.0), 90000.0)
	var boss: Node2D = _enemy(ORIGIN + Vector2(60.0, 40.0), 10.0)
	await get_tree().physics_frame
	alive.take_damage(50.0)
	beh.call("on_hit", alive, 50.0, true, _bolt())
	boss.take_damage(500.0)
	boss.set("is_boss", true)
	beh.call("on_hit", boss, 500.0, true, _bolt())
	var n: int = int(beh.get("launches"))
	_finish()
	assert(n == 0, "ölmeyen ve boss fırlamaz: %d" % n)


func test_final_bounces_toward_the_crowd() -> void:
	_begin()
	var beh: Node = _behavior([0, 1, 2, 3], true)
	var victim: Node2D = _enemy(ORIGIN + Vector2(60.0, 0.0), 10.0)
	var crowd: Array = []
	for i in 4:
		crowd.append(_enemy(ORIGIN + Vector2(230.0, 60.0 + 16.0 * float(i)), 90000.0))
	await get_tree().physics_frame
	victim.take_damage(5000.0)
	beh.call("on_hit", victim, 5000.0, true, _bolt())
	var way: Vector2 = Vector2.ZERO
	var stunned: bool = false
	var t: float = 0.0
	while t < 2.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		for b in beh.get("_bodies"):
			if int(b["left"]) == 0:
				way = b["dir"]
		for e in crowd:
			stunned = stunned or bool(e.get("is_stunned"))
	var hurt: int = 0
	for e in crowd:
		hurt += int(float(e.health) < 90000.0)
	var left: int = (beh.get("_bodies") as Array).size()
	_finish()
	assert(way.y > 0.7, "ikinci uçuş kalabalığa (aşağı) dönmeli: %s" % str(way))
	assert(hurt >= 3 and stunned and left == 0, "sekince kalabalığa vurur + sersemletir: %d %s %d" % [hurt, stunned, left])


func test_flight_curve_reaches_distance_in_time() -> void:
	for d: float in [40.0, 120.0, 170.0]:
		assert(is_equal_approx(LesFx.travelled(LesFx.duration(d), d), d) and is_zero_approx(LesFx.travelled(0.0, d)), "uçuş eğrisi %d" % int(d))
	assert(LesFx.duration(120.0) < 0.6, "uçuş yarım saniye kadar")
