extends Node

## 2026-12-24 kullanıcı: "her harita için başlangıç hikaye animasyonu yapmamız gerekiyor. 1. den başlayalım."
## Hikaye harita profilindeki "hikaye" anahtarından açılır, haritada bir kez kendiliğinden oynar, bitince her şeyi geri koyar.

const Profiles := preload("res://scripts/map_profiles.gd")
const Meta := preload("res://scripts/meta_progress.gd")
const DortKose := preload("res://scripts/story/story_dort_kose.gd")
const META_TMP := "user://test_hikaye_meta.cfg"


func _main_scene() -> Node:
	NetworkManager.disconnect_from_room()
	GameManager.reset()
	GameManager.selected_map = "dort_kose"
	GameManager.selected_char_id = 1
	GameManager.run_record_suppressed = true
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	return main


func _close(main: Node) -> void:
	get_tree().paused = false
	get_tree().current_scene = self
	main.free()
	HouseIntro.story_override = -1
	DortKose.only = PackedStringArray()
	GameManager.reset()
	Meta.set_path_override("")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_TMP))


func _until(cond: Callable, seconds: float) -> bool:
	var t0: int = Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > int(seconds * 1000.0):
			return false
		get_tree().paused = false
		await get_tree().process_frame
	return true


func test_first_map_has_a_story_with_every_scene() -> void:
	GameManager.selected_map = "dort_kose"
	assert(StoryDirector.has_story(), "1. haritanın hikayesi var")
	assert(load(StoryDirector.script_path()) == DortKose)
	var s: Node = DortKose.new()
	for scene: StringName in DortKose.SCENES:
		assert(s.has_method(scene), "sahne işlevi yok: %s" % scene)
	for spots: Variant in [DortKose.SHORE_SPOTS, DortKose.ROOM_SPOTS, DortKose.TABLE_SEATS, DortKose.RUG_SEATS]:
		assert(spots.size() >= 8, "8 oyuncuya yer olmalı")
	s.free()
	for id: String in Profiles.PROFILES:
		var p: String = str((Profiles.PROFILES[id] as Dictionary).get("hikaye", ""))
		assert(p == "" or ResourceLoader.exists(p), "hikaye dosyası yok: %s" % id)
	GameManager.reset()


func test_story_is_remembered_per_map() -> void:
	Meta.set_path_override(META_TMP)
	assert(not Meta.story_seen("dort_kose"))
	Meta.mark_story_seen("dort_kose")
	Meta.mark_story_seen("dort_kose")
	assert(Meta.story_seen("dort_kose") and not Meta.story_seen("col_ada"), "her haritanın kendi kaydı")
	assert((Meta.load_all()["story_seen"] as Array).size() == 1, "iki kez yazılmaz")
	Meta.set_path_override("")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_TMP))


func test_captain_is_flint_unless_a_player_is_flint() -> void:
	for ids: Array in [[1], [1, 4, 2], [9], [4, 9]]:
		var s: Node = DortKose.new()
		var d := StoryDirector.new()
		for i in ids.size():
			d.cast.append({"id": ids[i], "peer": i + 1})
		s.d = d
		s._cast()
		assert(s.kids.size() == ids.size() and s.captain.char_id == DortKose.CAPTAIN_ID)
		assert(s.captain_is_player == ids.has(DortKose.CAPTAIN_ID), "Flint seçildiyse kaptan odur: %s" % str(ids))
		assert(s.passengers().size() == ids.size() - (1 if s.captain_is_player else 0))
		assert(s.line("a", "b") == ("a" if ids.size() == 1 else "b"))
		s.free()
		d.free()


func test_story_plays_then_returns_the_game() -> void:
	Meta.set_path_override(META_TMP)
	HouseIntro.story_override = 1
	DortKose.only = PackedStringArray(["spring"])
	var main: Node = _main_scene()
	var intro: HouseIntro = main.get_node("HouseInterior/HouseIntro")
	var player: Node2D = main.get_node("Player")
	var opened: bool = await _until(func() -> bool: return GameManager.story_active, 30.0)
	assert(opened, "hikaye açılmalı, evre %d" % intro.phase)
	var layer: TileMapLayer = main.get_node("Harita").get_node(DortKose.TREE_LAYER)
	var cells: int = layer.get_used_cells().size()
	await _until(func() -> bool: return layer.get_used_cells().size() < cells, 6.0)
	assert(intro.phase == HouseIntro.Phase.STORY and intro.is_active() and GameManager.invasion_pending, "hikaye boyunca yaratık yok")
	assert(not player.visible and get_viewport().get_camera_2d().name == "StoryCamera")
	assert(layer.get_used_cells().size() < cells, "fidan sahnesinde büyük ağaç yok")
	var shop: float = main.shop_charge_t if "shop_charge_t" in main else 0.0
	var ended: bool = await _until(func() -> bool: return intro.phase != HouseIntro.Phase.STORY, 25.0)
	assert(ended and intro.phase == HouseIntro.Phase.PEACE, "hikaye bitince huzur evresi")
	assert(Meta.story_seen("dort_kose"), "izlendi kaydı")
	assert(not GameManager.story_active and not GameManager.story_outdoors)
	assert(player.visible and layer.get_used_cells().size() == cells, "oyuncu ve ağaç geri geldi")
	var atmo: Node = main.get_node("Atmosphere")
	assert(atmo.weather == 3 and atmo.rain_intensity > 0.9 and atmo.storm_intensity > 0.8, "hikayedeki fırtına oyunda sürer: %s" % str([atmo.weather, atmo.rain_intensity, atmo.storm_intensity]))
	for n: Node in [main.get_node("HouseInterior").get_babaanne(), main.get_node("HouseInterior").get_bebek()]:
		assert(n.visible and n.process_mode != Node.PROCESS_MODE_DISABLED, "babaanne ve bebek geri geldi")
	assert(shop == (main.shop_charge_t if "shop_charge_t" in main else 0.0), "dükkan sayacı hikayede durur")
	await _until(func() -> bool: return intro.get_story() == null and get_viewport().get_camera_2d() != null and get_viewport().get_camera_2d().name != "StoryCamera", 3.0)
	assert(get_viewport().get_camera_2d().name != "StoryCamera", "oyun kamerası geri geldi")
	assert(main.get_node_or_null("StoryStage") == null or main.get_node("StoryStage").is_queued_for_deletion())
	var quake: bool = await _until(func() -> bool: return intro.phase == HouseIntro.Phase.COUNTDOWN, 6.0)
	assert(quake, "ardından yer sallanır, saldırı sayacı başlar")
	_close(main)


func test_skip_ends_the_story_early() -> void:
	Meta.set_path_override(META_TMP)
	HouseIntro.story_override = 1
	var main: Node = _main_scene()
	var intro: HouseIntro = main.get_node("HouseInterior/HouseIntro")
	await _until(func() -> bool: return GameManager.story_active, 30.0)
	var t0: int = Time.get_ticks_msec()
	intro.get_story().skip_requested.emit()
	var ended: bool = await _until(func() -> bool: return intro.phase == HouseIntro.Phase.PEACE, 4.0)
	assert(ended and Time.get_ticks_msec() - t0 < 4000, "atlayınca hemen biter")
	assert(Meta.story_seen("dort_kose") and not GameManager.story_active)
	_close(main)


func _actor(char_id: int) -> StoryActor:
	var a: StoryActor = StoryActor.from_character(char_id)
	add_child(a)
	return a


## 2026-12-24 kullanıcı: "eve girince kapı buga giriyor" - kapıdaki kişi "npc_actors" grubunda kalırsa depth_occluders.gd kapalı kapıyı üstüne çizer.
func test_actor_in_a_doorway_is_not_covered_by_the_house() -> void:
	var a: StoryActor = _actor(1)
	a.set_feet(Vector2(100.0, 100.0))
	assert(a.is_in_group(NpcActor.GROUP))
	a.use_doorway(Rect2(90.0, 72.0, 20.0, 28.0))
	assert(not a.is_in_group(NpcActor.GROUP), "eşiğe varmadan çıkar: yoksa kapalı kapı bir kare üstüne çizilir")
	a.set_feet(Vector2(100.0, 88.0))
	a._behave(0.016)
	assert(not a.is_in_group(NpcActor.GROUP) and a.sprite.material != null, "eşikte ev çizimi üstüne binmez, kapıya kırpılır")
	a.set_feet(Vector2(100.0, 130.0))
	a._behave(0.016)
	assert(a.sprite.material == null and a.shadow.visible, "dışarıda kırpma yok")
	a.untuck()
	assert(a.is_in_group(NpcActor.GROUP) and a.z_index == StoryActor.BASE_Z, "kapı işi bitince yine normal")
	a.free()


## 2026-12-24 kullanıcı: "Konuşma baloncuklarının uçları doğru karakterlerden çıkmıyor"
func test_bubble_tail_points_at_the_speaker_even_at_the_screen_edge() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for at: float in [320.0, 20.0, 620.0]:
		var a: StoryActor = _actor(4)
		a.set_feet(Vector2(at, 200.0))
		a.speak("Burası yeni bir başlangıç için güzel olacak.", 2.0, 2.0, func() -> Rect2: return Rect2(0.0, 0.0, 640.0, 360.0), layer)
		var b: Node2D = a._bubble
		var box: Rect2 = b.get("_box")
		var unit: float = b.scale.x
		assert(b.visible and b.get_parent() == layer, "baloncuk hava karanlığının üstündeki katmanda")
		assert(absf(b.position.x - at) < 8.0, "uç konuşanın başında: %s / %s" % [b.position.x, at])
		assert(box.position.x < 0.0 and box.end.x > 0.0, "kutu ucun üstünde kalır")
		if at == 320.0:
			assert(absf(box.get_center().x) <= 2.0)
		else:
			assert(b.position.x + box.position.x * unit > -30.0 and b.position.x + box.end.x * unit < 670.0, "kutu ekrana kayar")
		a.free()
	layer.free()


## 2026-12-24 kullanıcı: "bazen karakterler oturma animasyonunu spamlıyor veya boşluğa oturuyor"
func test_sitting_holds_one_frame() -> void:
	for id: int in [0, 1, 2, 4, 5, 8, 9, 11, 17, 18, 19]:
		var a: StoryActor = _actor(id)
		for dir: String in ["down", "left", "right", "up"]:
			a.sit_on(Vector2(50.0, 50.0), dir)
			var still: bool = not a.sprite.is_playing() or a.sprite.sprite_frames.get_frame_count(a.sprite.animation) == 1
			assert(still and not a.shadow.visible, "oturan karakter %d %s sabit" % [id, dir])
		a.free()


## 2026-12-24: hikaye sürerken arka planda "kristal topla" görevi başlıyor, kristaller sahnelere saçılıyor, süre oyuncu görmeden akıyordu.
func test_missions_and_merchant_wait_for_the_story() -> void:
	var missions: Node = load("res://scripts/world_event_manager.gd").new()
	var merchant: Node = load("res://scripts/traveling_merchant.gd").new()
	add_child(missions)
	add_child(merchant)
	missions.set_process(false)
	merchant.set_process(false)
	(missions._slots[0] as Dictionary)["timer"] = 50.0
	merchant._cooldown_timer = 50.0
	GameManager.story_active = true
	missions._process(10.0)
	merchant._process(10.0)
	assert(float(missions._slots[0]["timer"]) == 50.0 and merchant._cooldown_timer == 50.0, "hikayede sayaçlar durur")
	GameManager.story_active = false
	missions._process(10.0)
	merchant._process(10.0)
	assert(float(missions._slots[0]["timer"]) == 40.0 and merchant._cooldown_timer == 40.0, "hikaye bitince akar")
	missions.free()
	merchant.free()


## 2026-12-24 kullanıcı: "yaratıklar fırtınada saldırıyor ama oyun başlayınca hava bir anda normale dönüyor".
func test_story_storm_fades_out_slowly_in_the_game() -> void:
	NetworkManager.disconnect_from_room()
	GameManager.selected_map = "dort_kose"
	var atmo: Node2D = load("res://scripts/atmosphere.gd").new()
	add_child(atmo)
	atmo.set_process(false)
	atmo.cycle_time = 16.0
	var e: Dictionary = DortKose.ENDING
	atmo.open_in_storm(e["clock"], e["sky"], e["wind"])
	var last := Vector3(atmo.rain_intensity, atmo.wind_intensity, atmo.storm_intensity)
	assert(last == e["sky"] and atmo.cycle_time == e["clock"], "oyun hikayenin bittiği havada açılır")
	var seen: Array[int] = [atmo.weather]
	var light_at: float = -1.0
	for i in 1000:
		atmo._process(0.1)
		var now := Vector3(atmo.rain_intensity, atmo.wind_intensity, atmo.storm_intensity)
		assert((now - last).abs()[(now - last).abs().max_axis_index()] < 0.02, "hava hiçbir karede sıçramaz, t=%.1f" % (i * 0.1))
		last = now
		if seen[-1] != atmo.weather:
			seen.append(atmo.weather)
		if light_at < 0.0 and atmo.get_darkness() == 0.0:
			light_at = i * 0.1
		if i == 300:
			assert(atmo.storm_intensity > 0.95, "saldırı başladığında fırtına sürüyor")
		if i < 800:
			assert(atmo._storm._strike_hold > 0.0, "açılış fırtınası oyuncuya yıldırım düşürmez")
	assert(seen == [3, 2, 0] and last == Vector3.ZERO, "fırtına -> yağmur -> açık: %s" % str(seen))
	assert(light_at > 5.0 and light_at < HouseIntro.COUNTDOWN_SECONDS, "geri sayım bitmeden gün ağarır: %.1f" % light_at)
	atmo.free()
	GameManager.reset()


## 2026-12-24 kullanıcı: "koltukta oturduklarında koltuğun layerı üstlerinde duruyor"
func test_sofa_is_never_painted_over_the_sitter() -> void:
	for id: int in [1, 4, 17, 18, 19]:
		var a: StoryActor = _actor(id)
		a.sink_into(DortKose.SOFA_LEFT, "right")
		assert(not a.is_in_group(NpcActor.GROUP), "ön parça çizimi onu saymaz")
		assert(a.z_index > int(load("res://scripts/depth_occluders.gd").get_script_constant_map()["FRONT_Z"]), "başkası için çizilen koltuk da altında kalır")
		a.untuck()
		assert(a.is_in_group(NpcActor.GROUP) and a.z_index == StoryActor.BASE_Z, "kalkınca normale döner")
		a.free()


## 2026-12-24 kullanıcı: kuşlar kendi kuş paketinden; yerde durur, ürkünce hepsi havalanır, uçuşta kanat çırpar
func test_story_birds_sit_then_all_fly_off() -> void:
	var b := StoryBirds.new()
	add_child(b)
	b.settle([StoryBirds.SPARROW, StoryBirds.ROBIN], DortKose.SHORE_BIRDS)
	for i in 60:
		b._process(0.05)
	assert(b.count_sitting() == DortKose.SHORE_BIRDS.size(), "ürkmeden kimse uçmaz")
	b.startle(Vector2(50.0, -34.0))
	var cols: Dictionary = {}
	for i in 40:
		b._process(0.05)
		cols[int(b._birds[0]["beat"]) % StoryBirds.FLAP.size()] = true
	assert(b.count_sitting() == 0 and cols.size() == StoryBirds.FLAP.size(), "hepsi havada, kanat dört adımda çırpar")
	for bird: Dictionary in b._birds:
		assert((bird["p"] as Vector2).y < 490.0 and b._row(bird["v"]) == StoryBirds.ROW_RIGHT, "gittiği yöne bakarak yükselir")
	for i in 700:
		b._process(0.05)
	assert(b._birds.is_empty(), "uçup giden kuş birikmez")
	b.flock(StoryBirds.GULL, Vector2.ZERO, 5, Vector2(-45.0, 0.0), Vector2(27.0, 11.0))
	for bird: Dictionary in b._birds:
		assert(b._row(bird["v"]) == StoryBirds.ROW_LEFT, "sola uçan sola bakar")
	b.free()


## 2026-12-24 kullanıcı: "evden çıkınca ufak bir glitch oluyor" - kafa lentonun üstünde düz kesiliyordu
func test_doorway_overflow_fades_instead_of_being_cut() -> void:
	var a: StoryActor = _actor(1)
	var hole := Rect2(90.0, 72.0, 20.0, 28.0)
	var last: float = -1.0
	for step in 40:
		a.global_position += Vector2(100.0, hole.end.y - 29.0 + step) - a.feet()
		if step == 0:
			a.use_doorway(hole)
			assert(a.sprite.material != null, "ilk kareden itibaren kapı boşluğuna kırpılır")
		else:
			a._tick_doorway()
		if a.sprite.material == null:
			break
		var m: ShaderMaterial = a.sprite.material
		var h: Vector4 = m.get_shader_parameter("hole")
		assert(is_equal_approx(h.y, hole.position.y), "üst kenar hep lento, duvara kaymaz")
		var spill: float = m.get_shader_parameter("spill")
		assert(spill >= last and spill - maxf(last, 0.0) < 0.2, "taşan kısım sıçramadan belirir: %.2f -> %.2f" % [last, spill])
		last = spill
	assert(a.sprite.material == null and last > 0.8, "eşikte kırpma biter")
	a.free()
