extends Node

const HouseInteriorScript: GDScript = preload("res://scripts/house_interior.gd")
const MapProfiles := preload("res://scripts/map_profiles.gd")


class FakePlayer extends CharacterBody2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var is_indoors: bool = false
	var is_chat_typing: bool = false
	var health: float = 100.0
	var max_health: float = 100.0

	func heal(amount: float, _boost: bool = true, _src: StringName = &"") -> void:
		health = minf(max_health, health + amount)

	func is_indoors_now() -> bool:
		return is_indoors


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))


func test_castle_house_has_command_counter() -> void:
	var old: String = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = HouseInteriorScript.new()
	add_child(house)

	assert(house.layout_id == "g", "kale evi G yerleşimi: %s" % house.layout_id)
	assert(house._interior_instance.scene_file_path.ends_with("ev_ici_baked_g.tscn"), "G sahnesi")
	var rects: Array[Rect2] = house.collision_rects()
	for point: Vector2 in [Vector2(481.0, 140.0), Vector2(443.0, 118.0), Vector2(519.0, 110.0)]:
		assert(rects.any(func(r: Rect2) -> bool: return r.has_point(point)), "tezgah çarpışması: %s" % str(point))
	for point: Vector2 in [Vector2(481.0, 116.0), Vector2(443.0, 102.0), Vector2(428.0, 150.0)]:
		assert(not rects.any(func(r: Rect2) -> bool: return r.grow(3.9).has_point(point)), "tezgah arkasına geçiş açık: %s" % str(point))
	var walk: Dictionary = house.walkable_cells()
	assert(walk.has(_cell(Vector2(472.0, 120.0))), "tezgahın arkası yürünebilir")
	assert(walk.has(_cell(Vector2(481.0, 180.0))), "tezgahın önü yürünebilir")
	var b: Node = house._babaanne
	assert(b.seats.size() == 2, "soldaki koltuk kalktı: %d" % b.seats.size())
	assert(not b.stir_spot.is_empty() and not b.chop_spot.is_empty() and b.bed_origin.is_finite(), "babaanne eşyaları")
	assert(b.wipe_spots.size() >= 2, "silme yerleri: %d" % b.wipe_spots.size())
	for i in 8:
		var s: Dictionary = house.intro_spot(i)
		assert(s.get("seat", false) or walk.has(_cell(s["feet"])), "açılış yeri %d açık zeminde: %s" % [i, str(s["feet"])])
	var keys: Array = []
	for src: Dictionary in house.get_light()._sources:
		keys.append(src["key"])
	assert(keys.has("mum") and keys.has("soba"), "ışıklar: %s" % str(keys))

	house.free()
	p.free()
	GameManager.selected_map = old
