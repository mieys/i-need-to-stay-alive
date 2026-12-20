extends Node

## Adanın gündüz kelebekleri (madde 1122): noktalar adanın oyun alanında, yalnız ada (+ test haritası), kelebek noktasının sınırında kalır,
## çiçekli noktada çiçeğe konar (konunca konma noktasında, kanat yavaş), çiçeksiz noktada hiç konmaz, minik (5x3), gece / yağmurda söner.

const FxScript := preload("res://scripts/kelebek_fx.gd")
const MetaIsland := preload("res://scripts/dort_kose_bocek_meta.gd")
const MapProfiles := preload("res://scripts/map_profiles.gd")


func test_feature_only_island() -> void:
	var on := ["dort_kose", "test", MapProfiles.KALE_ID]
	for id: String in MapProfiles.ids():
		assert(MapProfiles.profile_feature(id, "kelebekler") == on.has(id), "kelebek bayrağı yanlış: " + id)
	assert(MapProfiles.get_profile("test").get("kelebek_noktalari", []) == MetaIsland.BUTTERFLY_SPOTS)


func test_spots_inside_island_and_some_on_flowers() -> void:
	var cells: Rect2i = MapProfiles.get_profile("dort_kose")["oyun_alani"]
	var area := Rect2(Vector2(cells.position) * 16.0, Vector2(cells.size) * 16.0)
	var spots: Array = MetaIsland.BUTTERFLY_SPOTS
	assert(spots.size() >= 6 and spots.size() <= 40, "nokta sayısı %d" % spots.size())
	var flowered := 0
	var total := 0
	for s: Array in spots:
		assert(area.has_point(Vector2(s[0])))
		total += int(s[3])
		if not (s[2] as Array).is_empty():
			flowered += 1
		for l in s[2]:
			assert(area.has_point(Vector2(l)))
	assert(flowered >= spots.size() / 2, "çoğu çiçek yanında olmalı")
	## "zor görünen": az sayıda
	assert(total <= 30)


func test_frames_are_tiny() -> void:
	for f: Array in FxScript.FRAMES:
		assert(f.size() == 3)
		for row: String in f:
			assert(row.length() == 5)
	var px: Array = FxScript.build_pixels()
	assert(px.size() == 3)
	for frame: Array in px:
		assert(frame.size() >= 3 and frame.size() <= 12)


func test_butterflies_stay_in_bound_land_and_flap() -> void:
	var spots: Array = FxScript.build_spots(MetaIsland.BUTTERFLY_SPOTS)
	assert(spots.size() == MetaIsland.BUTTERFLY_SPOTS.size())
	var again: Array = FxScript.build_spots(MetaIsland.BUTTERFLY_SPOTS)
	assert(Vector2(spots[2][1][0]["home"]) == Vector2(again[2][1][0]["home"]))
	var any_landed := false
	for spot: Array in spots:
		var bound: Rect2 = spot[0]
		for b: Dictionary in spot[1]:
			var frames := {}
			var landed := false
			for i in range(400):
				var t: float = i * 0.113
				var st: Array = FxScript.butterfly_state(b, t)
				var p: Vector2 = st[0]
				assert(bound.has_point(p), "kelebek noktadan çıktı %s" % p)
				frames[int(st[1])] = true
				if FxScript.rest_weight(b, t) > 0.99:
					landed = true
					## konmuş: konma noktasındaki pikselde
					assert(p.distance_to(FxScript.land_point(b, t).floor()) < 1.5)
			if (b["lands"] as PackedVector2Array).is_empty():
				assert(not landed, "çiçeksiz noktada kondu")
			else:
				any_landed = any_landed or landed
			assert(frames.size() >= 2, "kanat çırpmıyor")
	assert(any_landed, "hiç çiçeğe konan yok")


func test_fades_out_at_night_and_rain() -> void:
	var fx: Node2D = FxScript.new()
	add_child(fx)
	var atm := _FakeAtmosphere.new()
	fx.set("_atmosphere", atm)
	atm.dark = 0.0
	assert(is_equal_approx(fx.call("_target_alpha"), 1.0))
	atm.dark = 0.8
	assert(is_equal_approx(fx.call("_target_alpha"), 0.0))
	atm.dark = 0.0
	atm.weather = preload("res://scripts/atmosphere_math.gd").Weather.RAINY
	assert(is_equal_approx(fx.call("_target_alpha"), 0.0))
	fx.queue_free()
	atm.free()


class _FakeAtmosphere:
	extends Node
	var dark: float = 0.0
	var weather: int = 0

	func get_darkness() -> float:
		return dark
