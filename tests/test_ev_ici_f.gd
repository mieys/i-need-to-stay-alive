extends Node

## F EVİ (2026-12-06): Ayaz Zirvesi'nin avcı kulübesi (craftpix avcı paketinin kütük duvarları + arnavut taşı zemini; tools/avci_ev/
## gen_avci_ev.py). Harita profili "ev_ici": "f" -> house_interior.gd scenes/ev_ici_baked_f.tscn'i yükler. ÜÇ ODA: üstte yan yana yatak
## odası + av odası (aralarında kütük direk, x 10), altta boydan boya salon; odalar salona yatay kütük bölmedeki (satır 10..12) iki kapı
## boşluğundan (x 5-6, 19-20; kapı karosu yok) açılır. Koltuk yok: babaanne yuvarlak masanın iki taburesinde oturur (babaanne_npc.gd STOOLS).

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


func test_kis_ada_uses_f() -> void:
	var old: String = GameManager.selected_map
	GameManager.selected_map = "kis_ada"
	assert(HouseInteriorScript.layout_for_current_map() == "f", "Ayaz Zirvesi -> F")
	GameManager.selected_map = old


func test_f_interior_loads_with_grandma_spots() -> void:
	var house: Node2D = _make_house("kis_ada")
	assert(house.layout_id == "f", "Ayaz Zirvesi'nde F yerleşimi")
	assert(house._interior_instance.scene_file_path.ends_with("ev_ici_baked_f.tscn"), "F sahnesi yüklendi")
	var walk: Dictionary = house.walkable_cells()
	assert(walk.size() > 200, "yürünebilir zemin: %d" % walk.size())
	var sp: Vector2 = house.interior_spawn_pos()
	assert(walk.has(_cell(sp)), "doğma noktası açık zeminde")
	assert(house._room_doors.is_empty(), "oda geçitleri kapısız boşluk: %d" % house._room_doors.size())
	assert(house._windows.size() == 3, "yatak odasında bir, av odasında iki pencere: %d" % house._windows.size())
	for x: int in [16, 17]:
		assert(not walk.has(Vector2i(x, 19)), "giriş karoları yürünebilir sayılmaz")
	## giriş (salon) -> bölmedeki iki kapı boşluğu -> yatak odası + av odası; salonun iki ucu, kazanın önü, masanın önü ulaşılır
	var reach: Dictionary = _reach(walk, _cell(sp))
	for c: Vector2i in [Vector2i(3, 9), Vector2i(9, 6), Vector2i(12, 9), Vector2i(17, 9), Vector2i(22, 7), Vector2i(2, 14),
			Vector2i(23, 15), Vector2i(10, 15), Vector2i(14, 14), Vector2i(5, 6), Vector2i(19, 11), Vector2i(20, 12)]:
		assert(reach.has(c), "girişten ulaşılır: %s" % str(c))
	## yatay bölmenin alt satırı kapı boşlukları dışında kapalı; dikey direk (x 10) kapalı
	for x: int in [2, 3, 4, 7, 8, 12, 13, 16, 17, 18, 21, 22, 23]:
		assert(not walk.has(Vector2i(x, 12)), "bölme hücresi kapalı: x %d" % x)
	for y: int in [6, 7, 8, 9, 10]:
		assert(not walk.has(Vector2i(10, y)), "dikey direk hücresi kapalı: y %d" % y)
	## üst iki oda birbirine yalnız salon üzerinden açılır (bölmenin arkasındaki üst satırdan geçit yok)
	var upper: Dictionary = {}
	for c: Vector2i in walk:
		if c.y <= 11:
			upper[c] = true
	var from_bed: Dictionary = _reach(upper, Vector2i(3, 9))
	assert(from_bed.has(Vector2i(5, 11)) and not from_bed.has(Vector2i(17, 9)), "yatak odasından av odasına salona inmeden geçilmez")
	var b: Node = house._babaanne
	assert(is_instance_valid(b), "babaanne var")
	assert(b.bed_origin.is_finite(), "çift yatak bulundu")
	assert(not b.stir_spot.is_empty(), "kazan bulundu")
	assert(not b.chop_spot.is_empty(), "tezgah (doğrama yeri) bulundu")
	## ayak noktası eşyanın alt bandında olabilir (babaanne en yakın açık hücreye yürür, son adımı oraya): kendisi ya da altı ulaşılır
	for spot: Dictionary in [b.stir_spot, b.chop_spot]:
		var fc: Vector2i = _cell(spot["feet"])
		assert(reach.has(fc) or reach.has(fc + Vector2i.DOWN), "kazanın / tezgahın önü ulaşılır: %s" % str(spot["feet"]))
	assert(b.seats.size() == 2, "masanın iki taburesi (kanepe yok): %d" % b.seats.size())
	var faces: Array = [b.seats[0]["face"], b.seats[1]["face"]]
	faces.sort()
	assert(faces == ["left", "right"], "tabureler masaya bakar: %s" % str(faces))
	for s: Dictionary in b.seats:
		assert(reach.has(_cell(s["approach"])), "taburenin yaklaşma noktası ulaşılır: %s" % str(s["approach"]))
		assert(absf((s["feet"] as Vector2).x - 72.0) < 40.0, "tabure masanın yanında: %s" % str(s["feet"]))
	assert(b.wipe_spots.size() >= 1, "silme yeri (tabak rafı): %d" % b.wipe_spots.size())
	for i in 8:
		var s: Dictionary = house.intro_spot(i)
		var f: Vector2 = s["feet"]
		assert(s.get("seat", false) or walk.has(_cell(f)), "açılış yeri %d açık zeminde: %s" % [i, str(f)])
	var light: Node = house.get_light()
	var keys: Array = []
	for src: Dictionary in light._sources:
		keys.append(src["key"])
	assert(keys.has("somine"), "şömine ışığı: %s" % str(keys))
	assert(keys.has("kazan_ocak"), "ocak ışığı: %s" % str(keys))
	assert(keys.count("fener") >= 2, "av odası + erzak köşesi fenerleri: %s" % str(keys))
	assert(keys.count("mum") >= 2, "yatak başı + masa mumları: %s" % str(keys))
	assert(light._day.size() >= 3, "alt pencere ışıkları")
	_cleanup()
