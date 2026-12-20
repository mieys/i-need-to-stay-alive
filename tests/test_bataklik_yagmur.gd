extends Node

const T := preload("res://scripts/bataklik_tehlike.gd")
const Snow := preload("res://scripts/kar_firtinasi.gd")
const AtmosphereMath := preload("res://scripts/atmosphere_math.gd")
const AtmosphereScript := preload("res://scripts/atmosphere.gd")
const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const WadeScript: GDScript = preload("res://scripts/wade_fx.gd")


class FakeCreature extends Node2D:
	var is_dead: bool = false
	var family: String = "kertenkele"
	var slow: bool = false

	func creature_family() -> String:
		return family

	func set_wade_slow(on: bool) -> void:
		slow = on


func test_wet_math() -> void:
	assert(T.wet_step(0.0, 0.0, 1.0) == 0.0 and T.wet_step(1.0, 1.0, 1.0) == 1.0)
	assert(is_equal_approx(T.wet_step(0.0, 1.0, T.WET_TIME), 1.0), "yağmurda WET_TIME'da tam ıslanır")
	assert(is_equal_approx(T.wet_step(1.0, 0.0, T.DRY_TIME), 0.0), "DRY_TIME'da kurur")
	assert(T.wet_edge(0.0) > 1.0, "kuruyken hiçbir yer su değil")
	assert(T.wet_edge(1.0) < 51.0 / 255.0, "tam ıslakken maskenin en küçük değeri de su")


func test_rain_schedule_only_swamp() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var prev: String = str(GameManager.selected_map)
	GameManager.selected_map = "bataklik_ada"
	var rainy: Array = [AtmosphereMath.Weather.RAINY, AtmosphereMath.Weather.STORM]
	for w: int in rainy:
		assert(not MapProfiles.map_weather(w) in rainy, "rastgele hava yağmur vermez, yalnız takvim")
	var atm: Node2D = AtmosphereScript.new()
	add_child(atm)
	atm.set_process(false)
	atm.weather = AtmosphereMath.Weather.CLEAR
	atm._weather_remaining = 1000.0
	atm._storm_wait = 0.4
	atm._process(0.5)
	assert(atm.weather in rainy, "bekleme bitince yağmur başlar")
	assert(atm._weather_remaining >= Snow.DUR_MIN - 0.6 and atm._weather_remaining <= Snow.DUR_MAX)
	for i in 50:
		atm._process(0.5)
	assert(is_equal_approx(float(atm.mud_wet), 1.0), "yağmurda çamur ıslanır: %.2f" % float(atm.mud_wet))
	assert(atm._state().has("mw"))
	atm._weather_remaining = 0.1
	atm._process(0.5)
	assert(not atm.weather in rainy, "yağmur biter")
	for i in 80:
		atm._process(0.5)
	assert(float(atm.mud_wet) == 0.0, "yağmur dinince kurur")
	atm.free()
	GameManager.selected_map = "dort_kose"
	var ada: Node2D = AtmosphereScript.new()
	add_child(ada)
	ada.set_process(false)
	assert(ada._scheduled_weathers.is_empty(), "ada sade kalır")
	ada.weather = AtmosphereMath.Weather.RAINY
	ada._weather_remaining = 1000.0
	for i in 60:
		ada._process(0.5)
	assert(float(ada.mud_wet) == 0.0)
	ada.free()
	GameManager.selected_map = prev


func test_wet_mud_is_water_and_slows_creatures() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var prev: String = str(GameManager.selected_map)
	GameManager.selected_map = "bataklik_ada"
	var path: String = str(MapProfiles.current().get("camur_islanma", ""))
	assert(ResourceLoader.exists(path), "ıslanma maskesi içe aktarılmış")
	var img: Image = (load(path) as Texture2D).get_image()
	var river: Image = (load(str(MapProfiles.current()["su_maskesi"])) as Texture2D).get_image()
	assert(img.get_size() == river.get_size(), "iki maske aynı boyda")
	var spot := Vector2.INF
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			if img.get_pixel(x, y).r > 0.0:
				assert(river.get_pixel(x, y).r == 0.0, "çamur maskesi dereye taşmaz")
				if spot == Vector2.INF and img.get_pixel(x, y).r > 0.8:
					spot = Vector2(x * 2 + 1, y * 2 + 1)
	assert(spot != Vector2.INF)
	var w: Node = WadeScript.new()
	add_child(w)
	w.set_process(false)
	assert(float(w.water_at(spot)) == 0.0, "kuru çamur su değil")
	w.set_mud_wet(1.0, 1.0)
	assert(float(w.water_at(spot)) > 0.0, "ıslak çamur su sayılır")
	assert(float(w.water_at(MapProfiles.spawn_position())) == 0.0, "doğuş noktası kuru kalır")
	var lizard := FakeCreature.new()
	var ghost := FakeCreature.new()
	ghost.family = "hayalet"
	for c: FakeCreature in [lizard, ghost]:
		add_child(c)
		c.global_position = spot
		c.add_to_group("enemies")
	w._process_creature_slow(1.0)
	assert(lizard.slow and not ghost.slow, "yürüyen yaratık yavaşlar, uçan yavaşlamaz")
	w.set_mud_wet(0.0, 0.0)
	w._sweep_i = w._sweep.size()
	w._process_creature_slow(1.0)
	assert(not lizard.slow, "kuruyunca hızı geri gelir")
	lizard.free()
	ghost.free()
	w.free()
	GameManager.selected_map = prev

