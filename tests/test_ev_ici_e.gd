extends Node

## E EVİ (2026-12-05): Çöl Yarımadasının çöl evi (cam ustası paketinin duvarları; tools/col_ev/gen_col_ev.py). Harita profili "ev_ici": "e"
## -> house_interior.gd scenes/ev_ici_baked_e.tscn'i yükler. ÜÇ ODA (kullanıcı: "çok simetrik ve sıkıcı ... 3 oda"): sol üstte yatak
## odası, sol altta taş döşemeli kiler, sağda giriş + mutfak + sofralı ana oda; aralarında dikey duvar (iki kapı boşluğu, kapı karosu yok)
## ve yatay bölme. Kullanıcı kanepe / kitaplık istemedi: babaanne sofranın iki taburesinde oturur (babaanne_npc.gd STOOL_*).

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


static func _cell(v: Vector2) -> Vector2i:
	return Vector2i(floori(v.x / 16.0), floori(v.y / 16.0))


## yürünebilir hücrelerde (4 komşu) from'dan ulaşılanlar
static func _reach(walk: Dictionary, from: Vector2i) -> Dictionary:
	var seen: Dictionary = {from: true}
	var q: Array[Vector2i] = [from]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if walk.has(n) and not seen.has(n):
				seen[n] = true
				q.append(n)
	return seen


func test_col_ada_uses_e() -> void:
	var old: String = GameManager.selected_map
	GameManager.selected_map = "col_ada"
	assert(HouseInteriorScript.layout_for_current_map() == "e", "Çöl Yarımadası -> E")
	GameManager.selected_map = old


func test_e_interior_loads_with_grandma_spots() -> void:
	var house: Node2D = _make_house("col_ada")
	assert(house.layout_id == "e", "çöl yarımadasında E yerleşimi")
	assert(house._interior_instance.scene_file_path.ends_with("ev_ici_baked_e.tscn"), "E sahnesi yüklendi")
	var walk: Dictionary = house.walkable_cells()
	assert(walk.size() > 150, "yürünebilir zemin: %d" % walk.size())
	var sp: Vector2 = house.interior_spawn_pos()
	assert(walk.has(_cell(sp)), "doğma noktası açık zeminde")
	assert(house._room_doors.is_empty(), "oda geçitleri kapısız boşluk: %d" % house._room_doors.size())
	assert(house._windows.size() == 3, "ana odada üçlü pencere: %d" % house._windows.size())
	for x: int in [13, 14]:
		assert(not walk.has(Vector2i(x, 18)), "giriş karoları yürünebilir sayılmaz")
	## giriş (ana oda) -> kapı boşlukları -> yatak odası + kiler: mutfağın önü, sofranın önü, yatak odası, kiler ulaşılır
	var reach: Dictionary = _reach(walk, _cell(sp))
	for c: Vector2i in [Vector2i(15, 7), Vector2i(15, 12), Vector2i(9, 8), Vector2i(2, 9), Vector2i(9, 14), Vector2i(5, 15)]:
		assert(reach.has(c), "girişten ulaşılır: %s" % str(c))
	## dikey duvar (x 9) kapı boşlukları dışında geçit vermez: sütun, bölmenin ucu, alt parça
	for y: int in [3, 5, 7, 10, 11, 13, 16, 17]:
		assert(not walk.has(Vector2i(9, y)), "dikey duvar hücresi kapalı: y %d" % y)
	var b: Node = house._babaanne
	assert(is_instance_valid(b), "babaanne var")
	assert(b.bed_origin.is_finite(), "çift yatak bulundu")
	assert(not b.stir_spot.is_empty(), "kazan bulundu")
	assert(not b.chop_spot.is_empty(), "tezgah (doğrama yeri) bulundu")
	assert(b.seats.size() == 2, "sofranın iki taburesi (kanepe yok): %d" % b.seats.size())
	var faces: Array = [b.seats[0]["face"], b.seats[1]["face"]]
	faces.sort()
	assert(faces == ["left", "right"], "tabureler sofraya bakar: %s" % str(faces))
	for s: Dictionary in b.seats:
		assert(reach.has(_cell(s["approach"])), "taburenin yaklaşma noktası ulaşılır: %s" % str(s["approach"]))
		assert(absf((s["feet"] as Vector2).x - 240.0) < 40.0, "tabure sofranın yanında: %s" % str(s["feet"]))
	assert(b.wipe_spots.size() >= 1, "silme yeri (tabak rafı): %d" % b.wipe_spots.size())
	for i in 8:
		var s: Dictionary = house.intro_spot(i)
		var f: Vector2 = s["feet"]
		assert(s.get("seat", false) or walk.has(_cell(f)), "açılış yeri %d açık zeminde: %s" % [i, str(f)])
	var light: Node = house.get_light()
	var keys: Array = []
	for src: Dictionary in light._sources:
		keys.append(src["key"])
	assert(keys.has("kazan_ocak"), "ocak ışığı: %s" % str(keys))
	assert(keys.count("fener") >= 3, "yatak köşesi + kiler + su deposu fenerleri: %s" % str(keys))
	assert(keys.has("mum"), "mum")
	assert(light._day.size() >= 3, "alt pencere ışıkları")
	_cleanup()
