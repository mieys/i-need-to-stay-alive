extends Node

const MapProfiles := preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Camp: GDScript = preload("res://scripts/kale_kampi.gd")
const Army: GDScript = preload("res://scripts/kale_ordu.gd")
const Soldier: GDScript = preload("res://scripts/kale_asker.gd")


class FakeFoe extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var is_elite: bool = false
	var max_health: float = 1000.0
	var contact_damage: float = 20.0
	var taken: float = 0.0

	func take_damage_host(amount: float, _c: bool, _p: float, _a: int = 0) -> void:
		taken += amount


func _army() -> Node:
	var old: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var m: Node = Army.spawn(get_tree(), Meta.KAMP["uretici"])
	GameManager.selected_map = old
	m.set_physics_process(false)
	return m


func test_squads_alternate_lanes_and_cap_at_twelve() -> void:
	var m: Node = _army()
	assert(m.lanes.size() == 2, "iki yol: %d" % m.lanes.size())
	for path: PackedVector2Array in m.lanes:
		assert(path[0].x < 1100.0 and path[path.size() - 1].x > 3000.0, "yol evden düşman üssüne gider: %s -> %s" % [path[0], path[path.size() - 1]])
	m.hire_squad()
	assert(m.alive_count() == 4 and m.next_lane == 1)
	m.hire_squad()
	m.hire_squad()
	assert(m.alive_count() == 12 and not m.can_hire() and m.next_lane == 1)
	m.hire_squad()
	assert(m.alive_count() == 12, "tavan 12")
	var lanes: Array = m.units.values().map(func(u: Node) -> int: return u.lane)
	assert(lanes.count(0) == 8 and lanes.count(1) == 4, str(lanes))
	var first: Node = m.units[1]
	assert(first.is_in_group("player_allies") and first.is_in_group("ally_soldiers"))
	m.free()
	await get_tree().process_frame


func test_soldier_marches_fights_and_dies() -> void:
	var m: Node = _army()
	m.hire_squad()
	var u: Node2D = m.units[1]
	var start: Vector2 = u.global_position
	for i in 60:
		u.call("tick", 0.1)
	assert(u.global_position.distance_to(start) > 100.0, "yola yürür: %s -> %s" % [start, u.global_position])

	var foe := FakeFoe.new()
	foe.add_to_group("enemies")
	add_child(foe)
	u.global_position = Vector2(1400.0, 610.0)
	foe.global_position = u.global_position + Vector2(20.0, 0.0)
	var hp: float = u.health
	for i in 25:
		u.call("tick", 0.1)
	assert(foe.taken >= 80.0, "vurur: %s" % foe.taken)
	assert(u.health < hp, "temas hasarı alır")
	foe.is_boss = true
	assert(is_equal_approx(u.call("damage_to", foe), 4.0), "boss'a zayıf")
	foe.is_boss = false
	u.health = u.max_health
	u.call("take_damage", 100000.0)
	assert(is_equal_approx(u.health, u.max_health * 0.75), "tek vuruş tavanlı")
	for i in 8:
		u.call("take_damage", 100000.0)
	assert(u.is_dead and not u.is_in_group("player_allies"), "ölür")
	m.call("_drop_fallen")
	assert(m.units.has(1), "ölüm animasyonu bitmeden kalkmaz")
	u.gone = 2.0
	m.call("_drop_fallen")
	assert(not m.units.has(1) and m.alive_count() == 3)
	foe.free()
	m.free()
	await get_tree().process_frame


func test_state_rebuilds_the_army() -> void:
	var m: Node = _army()
	m.hire_squad()
	m.units[2].health = m.units[2].max_health * 0.5
	m.units[3].global_position = Vector2(1500, 600)
	var data: PackedFloat32Array = m.state()
	assert(data.size() == 1 + 4 * 8)
	m.free()
	await get_tree().process_frame
	var other: Node = _army()
	other.apply_state(data)
	assert(other.alive_count() == 4 and other.next_lane == 1)
	assert(other.units[3].global_position.is_equal_approx(Vector2(1500, 600)))
	assert(is_equal_approx(other.units[2].health, other.units[2].max_health * 0.5))
	other.apply_state(PackedFloat32Array([0.0]))
	assert(other.units.is_empty(), "pakette olmayan kalkar")
	other.free()
	await get_tree().process_frame


func test_camp_sells_squads_for_kaynak() -> void:
	var camp: Node = Camp.new()
	camp.set("info", Meta.KAMP)
	get_tree().current_scene.add_child(camp)
	camp.set_process(false)
	var m: Node = _army()
	camp.set("kaynak", Army.SQUAD_COST - 1)
	assert(not camp.host_request(Camp.ACT_SQUAD), "yetmeyen Kaynak")
	camp.set("kaynak", Army.SQUAD_COST * 4)
	for i in 3:
		assert(camp.host_request(Camp.ACT_SQUAD))
	assert(not camp.host_request(Camp.ACT_SQUAD), "ordu dolu")
	assert(int(camp.get("kaynak")) == Army.SQUAD_COST and m.alive_count() == 12)
	m.free()
	camp.free()
	await get_tree().process_frame
