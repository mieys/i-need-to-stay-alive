extends Node

## Kullanıcı 2026-12-23: "yaratıklar alan hasarına karşı çok hassas" -> Kale Kuşatması'nda normal yaratık alan / delip geçen hasarı az alır.

const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Guard := preload("res://scripts/crowd_guard.gd")
const Waves := preload("res://scripts/castle_waves.gd")
const Spawner: GDScript = preload("res://scripts/enemy_spawner.gd")

var _before: String = ""


class Dummy extends CharacterBody2D:
	var amounts: Array[float] = []
	var is_dead: bool = false
	var is_boss: bool = false
	var is_elite: bool = false
	var _current_tier: int = 6

	func take_damage(amount: float, _c: bool = false, _p: float = 0.0, is_area: bool = false) -> void:
		var crowd: bool = is_area or Guard.next_hit
		Guard.next_hit = false
		amounts.append(amount * (Guard.taken(self) if crowd else 1.0))


func _enemy(tier: int, map_id: String, elite: bool = false) -> Node:
	GameManager.selected_map = map_id
	var e: Node = (load("res://scenes/creatures/enemy_iskelet1.tscn") as PackedScene).instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = Vector2(90000, 90000)
	e.set("max_health", 100000.0)
	e.set("health", 100000.0)
	e.set("_current_tier", tier)
	e.set("is_elite", elite)
	return e


func _loss(e: Node, amount: float, area: bool) -> float:
	var hp: float = e.health
	e.take_damage(amount, false, 1.0, area)
	return hp - float(e.health)


func test_area_damage_is_reduced_only_for_siege_regulars() -> void:
	_before = GameManager.selected_map
	for tier in [1, 2, 3, 4, 9]:
		var e: Node = _enemy(tier, MapProfiles.KALE_ID)
		var single: float = _loss(e, 1000.0, false)
		var area: float = _loss(e, 1000.0, true)
		assert(single > 0.0 and absf(area / single - Guard.taken_at(tier)) < 0.02, "kademe %d: tek %f alan %f" % [tier, single, area])
		e.free()
	var elite: Node = _enemy(6, MapProfiles.KALE_ID, true)
	assert(absf(_loss(elite, 1000.0, true) / _loss(elite, 1000.0, false) - 1.0) < 0.02, "sancaktar etkilenmez")
	elite.free()
	var other: Node = _enemy(6, "dort_kose")
	assert(absf(_loss(other, 1000.0, true) / _loss(other, 1000.0, false) - 1.0) < 0.02, "başka haritalar etkilenmez")
	other.free()
	GameManager.selected_map = _before


func test_flag_never_leaks_into_the_next_hit() -> void:
	_before = GameManager.selected_map
	var e: Node = _enemy(6, MapProfiles.KALE_ID)
	var single: float = _loss(e, 1000.0, false)
	var hp: float = e.health
	Guard.strike(e, true, 1000.0, false, 1.0)
	assert(absf((hp - float(e.health)) / single - Guard.taken_at(6)) < 0.02, "işaretli vuruş azalır")
	assert(not Guard.next_hit and absf(_loss(e, 1000.0, false) / single - 1.0) < 0.02, "sonraki vuruş tam")
	e.free()
	GameManager.selected_map = _before


func test_piercing_shot_hits_the_first_target_in_full() -> void:
	_before = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var shot: Node = (load("res://scenes/projectile.tscn") as PackedScene).instantiate()
	shot.set("damage", 100.0)
	shot.set("pierce_count", 3)
	shot.set("pierce_damage_percent", 1.0)
	get_tree().current_scene.add_child(shot)
	shot.global_position = Vector2(91000, 91000)
	var foes: Array = []
	for i in 2:
		var d := Dummy.new()
		d.add_to_group("enemies")
		get_tree().current_scene.add_child(d)
		d.global_position = Vector2(91000 + i * 20, 91000)
		foes.append(d)
		shot.call("_on_body_entered", d)
	assert(is_equal_approx(foes[0].amounts[0], 100.0), "ilk hedef tam: %f" % foes[0].amounts[0])
	assert(is_equal_approx(foes[1].amounts[0], 100.0 * Guard.taken_at(6)), "arkadaki az: %f" % foes[1].amounts[0])
	for d: Node in foes:
		d.free()
	if is_instance_valid(shot):
		shot.free()
	GameManager.selected_map = _before


func test_road_grows_harder_with_waves() -> void:
	assert(is_equal_approx(Waves.road_health_mult(1), Waves.ROAD_HEALTH_MULT), "ilk dalga aynı canla başlar")
	assert(Waves.road_health_mult(6) > Waves.road_health_mult(3) * 1.2, "ilerledikçe can artar")
	assert(is_equal_approx(Waves.road_health_mult(50), Waves.ROAD_HEALTH_MULT * Waves.ROAD_HEALTH_GROWTH_MAX), "tavan")
	for i in range(1, Guard.TAKEN.size()):
		assert(Guard.TAKEN[i] < Guard.TAKEN[i - 1], "direnç kademeyle artar")
