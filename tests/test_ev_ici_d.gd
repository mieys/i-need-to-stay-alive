extends Node

## D EVİ (madde 971, 2026-12-05): Dört Köşe adasının hamam-paketi evi. Harita profili "ev_ici": "d" -> house_interior.gd
## scenes/ev_ici_baked_d.tscn'i yükler (1+1: 4 yataklı yatak odası + mutfak, salon). Diğer haritalar C'de kalır.
## Babaannenin işlevsel eşyaları (çift yatak, 3 mavi koltuk, kazan, tezgah, kitaplık) bulunmalı; soba ışığı + 3 alt pencere ışığı.

const HouseInteriorScript: GDScript = preload("res://scripts/house_interior.gd")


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


var _spawned: Array = []
var _old_map: String = ""


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	GameManager.selected_map = _old_map


func _make_house(map_id: String) -> Node2D:
	_old_map = GameManager.selected_map
	GameManager.selected_map = map_id
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	_spawned.append(p)
	var house: Node2D = HouseInteriorScript.new()
	add_child(house)
	_spawned.append(house)
	return house


func test_layout_follows_map_profile() -> void:
	var old: String = GameManager.selected_map
	for id: String in ["dort_kose", "bataklik_ada", "col_ada", "ana"]:
		GameManager.selected_map = id
		var want: String = "d" if id == "dort_kose" else "e" if id == "col_ada" else HouseInteriorScript.EV_YERLESIMI
		assert(HouseInteriorScript.layout_for_current_map() == want, "%s -> %s" % [id, want])
	GameManager.selected_map = old


func test_d_interior_loads_with_grandma_furniture() -> void:
	var house: Node2D = _make_house("dort_kose")
	assert(house.layout_id == "d", "adada D yerleşimi")
	assert(house._interior_instance.scene_file_path.ends_with("ev_ici_baked_d.tscn"), "D sahnesi yüklendi")
	var walk: Dictionary = house.walkable_cells()
	assert(walk.size() > 200, "geniş yürünebilir zemin: %d" % walk.size())
	var sp: Vector2 = house.interior_spawn_pos()
	assert(walk.has(Vector2i(floori(sp.x / 16.0), floori(sp.y / 16.0))), "doğma noktası açık zeminde")
	assert(house._room_doors.size() == 1, "1+1: tek yatak odası kapısı: %d" % house._room_doors.size())
	assert(house._windows.size() == 4, "4 kuzey penceresi: %d" % house._windows.size())
	for x: int in [23, 24, 25]:
		assert(not walk.has(Vector2i(x, 17)), "giriş karoları yürünebilir sayılmaz")
	var b: Node = house._babaanne
	assert(is_instance_valid(b), "babaanne var")
	assert(b.bed_origin.is_finite(), "çift yatak bulundu")
	assert(not b.stir_spot.is_empty(), "kazan bulundu")
	assert(b.seats.size() == 3, "3 mavi koltuk: %d" % b.seats.size())
	assert(b.seats[2]["kind"] == "read", "en alttaki koltuk okuma köşesi")
	assert(b.wipe_spots.size() >= 2, "silme yerleri (kitaplık + tabak rafı): %d" % b.wipe_spots.size())
	assert(not b.chop_spot.is_empty(), "tezgah (doğrama yeri) bulundu")
	for i in 8:
		var s: Dictionary = house.intro_spot(i)
		var f: Vector2 = s["feet"]
		assert(s.get("seat", false) or walk.has(Vector2i(floori(f.x / 16.0), floori(f.y / 16.0))), "açılış yeri %d açık zeminde: %s" % [i, str(f)])
	var light: Node = house.get_light()
	var keys: Array = []
	for src: Dictionary in light._sources:
		keys.append(src["key"])
	assert(keys.has("soba"), "demir soba ışığı: %s" % str(keys))
	assert(keys.has("kazan_ocak"), "ocak ışığı")
	assert(light._day.size() >= 3, "alt pencere ışıkları")
	_cleanup()


func test_d_kitchen_is_bigger_than_bedroom_floor() -> void:
	var house: Node2D = _make_house("dort_kose")
	var walk: Dictionary = house.walkable_cells()
	var sp: Vector2 = house.interior_spawn_pos()
	var start := Vector2i(floori(sp.x / 16.0), floori(sp.y / 16.0))
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if walk.has(c + step) and not seen.has(c + step):
				seen[c + step] = true
				queue.append(c + step)
	for x in range(2, 16):
		assert(seen.has(Vector2i(x, 8)), "yatak odasında yatakların önü yürünür: %d" % x)
		if x != 12 and x != 13:
			assert(not walk.has(Vector2i(x, 10)), "ara duvar 9-11. satırda: %d" % x)
	for y in [13, 14, 15, 16]:
		assert(seen.has(Vector2i(6, y)), "mutfak zemini yukarı doğru büyüdü: %d" % y)
	for i in 8:
		var s: Dictionary = house.intro_spot(i)
		if not s.get("seat", false):
			var f: Vector2 = s["feet"]
			assert(seen.has(Vector2i(floori(f.x / 16.0), floori(f.y / 16.0))), "açılış yerinden kapıya yol var: %d" % i)
	assert(house.intro_spot(5)["feet"] == Vector2(140.0, 120.0) and house.intro_spot(6)["feet"] == Vector2(200.0, 120.0), "yatak odası açılış yerleri kaymadan kullanılır")
	var b: Node = house._babaanne
	for spot: Dictionary in [b.stir_spot, b.chop_spot]:
		assert(seen.has(b.cell_of((spot["feet"] as Vector2) + Vector2(0.0, 12.0))), "babaanne ocağa ve tezgaha ulaşır")
	_cleanup()


func test_other_maps_keep_c_interior() -> void:
	var house: Node2D = _make_house("bataklik_ada")
	assert(house.layout_id == HouseInteriorScript.EV_YERLESIMI, "bataklıkta eski ev içi")
	assert(not house._interior_instance.scene_file_path.ends_with("_d.tscn"), "bataklık D yüklemez")
	_cleanup()
