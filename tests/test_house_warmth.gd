extends Node

const HouseWarmth: GDScript = preload("res://scripts/house_warmth.gd")
const HouseInteriorScript: GDScript = preload("res://scripts/house_interior.gd")
const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Feet := preload("res://scripts/depth_occluders.gd")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const FakePlayer = preload("res://tests/test_babaanne.gd").FakePlayer
const FIRE := Vector2(3000.0, 3000.0)

var _spawned: Array = []
var _old_map: String = ""
var _old_char_id: int = 1
var _old_character: int = 1


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _add(n: Node) -> Node:
	add_child(n)
	_spawned.append(n)
	return n


func _fire(kind: String) -> void:
	var src: Node2D = _add(Node2D.new())
	src.global_position = FIRE
	HouseWarmth.mark(src, kind)


func _player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_old_char_id = GameManager.selected_char_id
	_old_character = GameManager.selected_character
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	NetworkManager.is_multiplayer_active = false
	var p: Node = _add(PlayerScene.instantiate())
	p.global_position = FIRE + Vector2(0.0, 30.0 - Feet.FEET_OFFSET)
	p.is_indoors = true
	p.max_health = 200.0
	p.health = 100.0
	p.item_shield_max = 100.0
	p.item_shield_hp = 50.0
	return p


func _restore_char() -> void:
	GameManager.selected_char_id = _old_char_id
	GameManager.selected_character = _old_character


func test_every_interior_has_reachable_fire_away_from_spawn() -> void:
	_old_map = GameManager.selected_map
	var seen: Dictionary = {}
	for id: String in MapProfiles.ids():
		GameManager.selected_map = id
		var lay: String = HouseInteriorScript.layout_for_current_map()
		if seen.has(lay):
			continue
		seen[lay] = true
		var p: Node2D = FakePlayer.new()
		p.add_to_group("player")
		_add(p)
		var house: Node2D = _add(HouseInteriorScript.new())
		house.set_process(false)
		var origin: Vector2 = house.interior_node().global_position
		var walk: Dictionary = house.walkable_cells()
		var fires: Array = get_tree().get_nodes_in_group(HouseWarmth.GROUP)
		assert(not fires.is_empty(), "%s: ev içinde ısı kaynağı yok" % lay)
		for f: Node2D in fires:
			var reachable: bool = false
			for c: Vector2i in walk:
				if (origin + Vector2(c) * 16.0 + Vector2(8.0, 8.0)).distance_to(f.global_position) <= HouseWarmth.RADIUS:
					reachable = true
					break
			assert(reachable, "%s: %s yanına yürünemiyor" % [lay, f.name])
		assert(not HouseWarmth.near_fire(get_tree(), origin + house.interior_spawn_pos() + Vector2(0.0, Feet.FEET_OFFSET)), "%s: doğma noktası ateşin dibinde" % lay)
		for s: Dictionary in house.get_light().source_lights():
			var is_fire: bool = HouseWarmth.KINDS.has(str(s["key"]))
			assert((s["light"] as Node).is_in_group(HouseWarmth.GROUP) == is_fire, "%s: %s" % [lay, s["key"]])
		_cleanup()
	GameManager.selected_map = _old_map
	assert(seen.size() >= 4, "yerleşimler gezilmedi: %s" % str(seen.keys()))


func test_fire_slowly_restores_health_and_shield() -> void:
	_fire("soba")
	var p: Node = _player()
	p._process_house_warmth(0.5)
	assert(is_equal_approx(p.health, 100.0) and is_equal_approx(p.item_shield_hp, 50.0), "bir saniye dolmadan vermez")
	p._process_house_warmth(0.5)
	assert(is_equal_approx(p.health, 104.0), "can %%2: %f" % p.health)
	assert(is_equal_approx(p.item_shield_hp, 52.0), "kalkan %%2: %f" % p.item_shield_hp)
	p.health = 199.0
	p.item_shield_hp = 100.0
	p._process_house_warmth(1.0)
	assert(is_equal_approx(p.health, 200.0) and is_equal_approx(p.item_shield_hp, 100.0), "tavanı aşmaz")
	_cleanup()
	_restore_char()


func test_no_regen_away_from_fire_or_outdoors_or_from_lamps() -> void:
	_fire("lamba")
	var p: Node = _player()
	p._process_house_warmth(1.0)
	assert(is_equal_approx(p.health, 100.0), "lamba ısıtmaz")
	_fire("somine")
	p.is_indoors = false
	p._process_house_warmth(1.0)
	assert(is_equal_approx(p.health, 100.0), "dışarıda ev ateşi işlemez")
	p.is_indoors = true
	p.global_position = FIRE + Vector2(HouseWarmth.RADIUS + 20.0, -Feet.FEET_OFFSET)
	p._process_house_warmth(1.0)
	assert(is_equal_approx(p.health, 100.0) and is_equal_approx(p.item_shield_hp, 50.0), "uzakta vermez")
	_cleanup()
	_restore_char()


func test_physics_step_runs_the_fire_check() -> void:
	_fire("kazan_ocak")
	var p: Node = _player()
	for _i in range(5):
		await get_tree().physics_frame
	assert(p._house_warmth_t > 0.0, "oyuncu karesi ateşi yoklamıyor")
	_cleanup()
	_restore_char()
