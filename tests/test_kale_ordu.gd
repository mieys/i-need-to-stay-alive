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
	var m: Node = Army.spawn(get_tree())
	GameManager.selected_map = old
	m.set_physics_process(false)
	return m


func test_squads_alternate_lanes_and_stop_at_the_cap() -> void:
	var m: Node = _army()
	assert(m.lanes.size() == 2, "iki yol: %d" % m.lanes.size())
	for path: PackedVector2Array in m.lanes:
		assert(path[0].x < 1300.0 and path[path.size() - 1].x > 2900.0, "yol evden düşman üssüne gider: %s -> %s" % [path[0], path[path.size() - 1]])
	m.hire_squad()
	assert(m.alive_count() == 3 and m.next_lane == 1)
	m.hire_squad()
	m.hire_squad()
	assert(m.alive_count() == 9 and m.next_lane == 1)
	var lanes: Array = m.units.values().map(func(u: Node) -> int: return u.lane)
	assert(lanes.count(0) == 6 and lanes.count(1) == 3, str(lanes))
	for i in 6:
		m.hire_squad()
	assert(m.alive_count() == Army.MAX_SOLDIERS, "tavanı aşmaz: %d" % m.alive_count())
	var first: Node = m.units[1]
	assert(first.is_in_group("player_allies") and first.is_in_group("ally_soldiers"))
	m.free()
	await get_tree().process_frame


func test_soldier_marches_fights_and_dies() -> void:
	MapProfiles.legacy_siege = true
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
	u.global_position = Vector2(1500.0, 1104.0)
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
	assert(not m.units.has(1) and m.alive_count() == 2)
	foe.free()
	m.free()
	MapProfiles.legacy_siege = false
	await get_tree().process_frame


func test_state_rebuilds_the_army() -> void:
	var m: Node = _army()
	m.hire_squad()
	m.units[2].health = m.units[2].max_health * 0.5
	m.units[3].global_position = Vector2(1500, 600)
	var data: PackedFloat32Array = m.state()
	assert(data.size() == 1 + 3 * 8)
	m.free()
	await get_tree().process_frame
	var other: Node = _army()
	other.apply_state(data)
	assert(other.alive_count() == 3 and other.next_lane == 1)
	assert(other.units[3].global_position.is_equal_approx(Vector2(1500, 600)))
	assert(is_equal_approx(other.units[2].health, other.units[2].max_health * 0.5))
	other.apply_state(PackedFloat32Array([0.0]))
	assert(other.units.is_empty(), "pakette olmayan kalkar")
	other.free()
	await get_tree().process_frame


func test_camp_upgrades_soldiers_for_kaynak() -> void:
	var camp: Node = Camp.new()
	camp.set("info", Meta.KAMP)
	get_tree().current_scene.add_child(camp)
	camp.set_process(false)
	var m: Node = _army()
	assert(m.level() == 0 and Army.squad_size(0) == 3)
	camp.set("kaynak", Army.UPGRADE_COSTS[0] - 1)
	assert(not camp.host_request(Camp.ACT_SOLDIER), "yetmeyen Kaynak")
	camp.set("kaynak", 1000)
	for i in Army.MAX_LEVEL:
		assert(camp.host_request(Camp.ACT_SOLDIER))
	assert(not camp.host_request(Camp.ACT_SOLDIER), "son seviye")
	assert(int(camp.get("kaynak")) == 1000 - 270 and m.level() == 3 and m.alive_count() == 0, "satın alma asker çağırmaz")
	var row: Dictionary = camp.options()[1]
	assert(not row["ok"] and row.has("note"))
	m.hire_squad()
	assert(m.alive_count() == 6, "seviye 3 dalgası 6 asker")
	var u: Node2D = m.units[1]
	assert(is_equal_approx(u.max_health, Soldier.max_health_for(u.tier) * 1.75), "can +%75")
	var foe := FakeFoe.new()
	add_child(foe)
	assert(is_equal_approx(u.call("damage_to", foe), foe.max_health * Soldier.SHARE * 1.75), "hasar +%75")
	var copy: Node = Camp.new()
	copy.set("info", Meta.KAMP)
	get_tree().current_scene.add_child(copy)
	copy.set_process(false)
	copy.call("apply_state", camp.call("state"))
	assert(int(copy.get("asker_seviye")) == 3, "seviye durumla taşınır")
	foe.free()
	copy.free()
	m.free()
	camp.free()
	await get_tree().process_frame
