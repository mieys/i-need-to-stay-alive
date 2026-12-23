extends Node

## 2026-12-13 kullanıcı: "tüm karakterler öldüğünde yaratıklar kapıyı kırarak içeri girip ardından kamera içeri gelip büyükanneyi
## öldürdükleri ve bebeği alıp götürdükleri sahne olsun. oyun böyle bitsin."
## HouseRaidCinematic: kapı (kubbe kırılır, kuklalar kapıyı döver, kapı kırılır) -> ev içi (babaanne bebekle son direniş, kuklalar
## öldürür, biri bebeği kapar ve kapıdan çıkar) -> finished. Babaanne dışarıdaysa (ev yıkık) sahne dışarıda geçer.

const HouseInteriorScript: GDScript = preload("res://scripts/house_interior.gd")
const FakePlayerScript = preload("res://tests/test_babaanne.gd").FakePlayer
const SCENE_TIMEOUT := 20.0

var _spawned: Array = []


func _track(n: Node) -> Node:
	_spawned.append(n)
	return n


func _cleanup() -> void:
	for c: Node in get_children():
		if c is HouseRaidCinematic or c is HouseRaidCinematic.Puppet:
			c.free()
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	GameManager.invasion_pending = false
	GameManager.babaanne_target = null
	GameManager.babaanne_dead = false
	GameManager.bebek_kacirildi = false
	GameManager.is_game_over = false


func _house() -> Node2D:
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	p.is_dead = true
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	return house


func _wait_finished(cin: HouseRaidCinematic) -> float:
	var t0: int = Time.get_ticks_msec()
	while not cin.is_done() and Time.get_ticks_msec() - t0 < int(SCENE_TIMEOUT * 1000.0):
		await get_tree().process_frame
	return (Time.get_ticks_msec() - t0) / 1000.0


func test_scene_needs_a_living_granny() -> void:
	var house: Node2D = _house()
	assert(HouseRaidCinematic.can_play(house), "babaanne yaşıyorsa sahne oynar")
	house.get_babaanne().die()
	assert(not HouseRaidCinematic.can_play(house), "babaanne öldüyse sahne yok (oyun zaten onunla bitti)")
	assert(HouseRaidCinematic.play(self, house) == null)
	assert(not HouseRaidCinematic.can_play(null))
	_cleanup()


func test_door_break_then_inside_kill_and_kidnap() -> void:
	var house: Node2D = _house()
	var granny: BabaanneNpc = house.get_babaanne()
	var baby: BebekNpc = house.get_bebek()
	var siege: HouseSiege = house.get_siege()
	assert(granny != null and baby != null and siege != null, "ev kuruldu")
	assert(siege.ward_up(), "kubbe başta ayakta")
	var ended: Array = [0]
	var cin: HouseRaidCinematic = house.start_raid_cinematic() as HouseRaidCinematic
	assert(cin != null and cin.get_parent() == self, "sahne evin ebeveynine eklenir")
	cin.finished.connect(func() -> void: ended[0] += 1)
	assert(cin.camera != null and cin.camera.is_current(), "sahnenin kendi kamerası")
	assert(siege.ending and not siege.raided, "kuşatma donar")
	assert(cin.puppets.size() == HouseRaidCinematic.PUPPETS, "kapıya gelen yaratıklar: %d" % cin.puppets.size())
	for p: HouseRaidCinematic.Puppet in cin.puppets:
		assert(p.get_parent() == self and p.body != null and p.is_walking(), "kukla yedek yaratık görünüşüyle kapıya yürür")
	assert(not granny.last_stand, "kapı evresinde babaanne henüz içeride işinde")
	await get_tree().create_timer(HouseRaidCinematic.WARD_BREAK_AT + 0.15).timeout
	assert(siege.ward_down, "kahramanlar ölünce kubbe kırılır")
	var took: float = await _wait_finished(cin)
	assert(cin.is_done() and ended[0] == 1, "sahne biter (%.1f sn)" % took)
	assert(took < 14.0, "sahne kısa kalmalı: %.1f sn" % took)
	assert(granny.is_dead and granny.last_stand, "babaanne son direnişte öldürüldü")
	assert(baby.fallen and GameManager.bebek_kacirildi and GameManager.babaanne_dead, "bebek düştü, oyun sonu yazısı: kaçırıldı")
	assert(baby.kidnapper is HouseRaidCinematic.Puppet, "bebeği bir yaratık kaptı")
	assert(baby.kidnapper.get_parent() == granny.get_parent(), "kaçıran ev içinde (babaannenin yanında) yürüdü")
	assert(house.interior_node().visible, "kamera içeri girince ev içi görünür")
	assert(HouseInteriorScript.in_interior(cin.camera.global_position), "kamera ev içinde kalır: %s" % cin.camera.global_position)
	_cleanup()


func test_skip_ends_at_once_with_the_same_outcome() -> void:
	var house: Node2D = _house()
	var granny: BabaanneNpc = house.get_babaanne()
	var cin: HouseRaidCinematic = house.start_raid_cinematic() as HouseRaidCinematic
	var ended: Array = [0]
	cin.finished.connect(func() -> void: ended[0] += 1)
	await get_tree().create_timer(0.2).timeout
	cin.skip()
	assert(cin.is_done() and ended[0] == 1, "atlayınca hemen biter")
	assert(granny.is_dead and GameManager.babaanne_dead and GameManager.bebek_kacirildi, "atlansa da son aynı")
	cin.skip()
	assert(ended[0] == 1, "iki kez bitmez")
	await get_tree().create_timer(1.0).timeout
	assert(ended[0] == 1, "arka planda kalan bekleme yeniden bitirmez")
	_cleanup()


func test_outdoor_granny_is_killed_where_she_stands() -> void:
	var w: Node2D = _track(Node2D.new())
	add_child(w)
	var house: Node2D = _house()
	var granny: BabaanneNpc = house.get_babaanne()
	var baby: BebekNpc = house.get_bebek()
	granny.go_outside(w, Vector2(1000.0, 1000.0))
	assert(granny.outside and granny.is_holding_baby(), "dışarıda, bebek kucakta")
	var cin: HouseRaidCinematic = house.start_raid_cinematic() as HouseRaidCinematic
	assert(granny.last_stand, "dışarıda sahne hemen babaannede başlar")
	for p: HouseRaidCinematic.Puppet in cin.puppets:
		assert(p.get_parent() == w, "yaratıklar babaannenin olduğu yerde")
	await _wait_finished(cin)
	assert(cin.is_done() and granny.is_dead and baby.fallen and baby.kidnapper is HouseRaidCinematic.Puppet, "dışarıda da öldürülür, bebek kaçırılır")
	assert((granny.feet() - Vector2(1000.0, 1000.0)).length() < 1.0, "babaanne yerinden ışınlanmaz")
	_cleanup()


func test_last_stand_takes_baby_and_stops_routine() -> void:
	var house: Node2D = _house()
	var granny: BabaanneNpc = house.get_babaanne()
	var baby: BebekNpc = house.get_bebek()
	var spot: Vector2 = granny.last_stand_spot(HouseRaidCinematic.STAND_FROM_DOOR)
	assert(granny.is_open(spot), "son direniş yeri yürünebilir hücre")
	assert(spot.y < granny.door_local().y, "kapının içinde (üstünde)")
	granny.begin_last_stand(spot)
	assert(granny.last_stand and granny.is_holding_baby() and baby.held, "bebeği kucağına alır")
	assert((granny.feet() - spot).length() < 0.5)
	assert(granny.current_clip().begins_with("carry_cry"), "kucakta ağlar/korkar: %s" % granny.current_clip())
	var clip: String = granny.current_clip()
	var feet: Vector2 = granny.feet()
	granny._behave(5.0)
	assert(granny.current_clip() == clip and (granny.feet() - feet).length() < 0.5, "günlük işine dönmez")
	_cleanup()


func test_exterior_door_smash_leaves_a_dark_doorway() -> void:
	var siege: HouseSiege = _track(HouseSiege.new())
	add_child(siege)
	siege.set_process(false)
	var holder: Node2D = _track(Node2D.new())
	add_child(holder)
	var door := TileMapLayer.new()
	door.name = "ev kapı"
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://harita/Hamam ev/Exterrior_objects.png")
	src.texture_region_size = Vector2i(16, 16)
	for y in 3:
		for x in 2:
			src.create_tile(Vector2i(4 + x, 5 + y))
	ts.add_source(src, 16)
	door.tile_set = ts
	for y in 3:
		for x in 2:
			door.set_cell(Vector2i(x, y), 16, Vector2i(4 + x, 5 + y))
	holder.add_child(door)
	var wear := HouseExteriorWear.new()
	holder.add_child(wear)
	wear.setup(siege, Rect2(0.0, 0.0, 160.0, 112.0), Vector2(80.0, 104.0), door)
	wear.door_blow(0.5)
	assert(not wear.door_broken and wear.debris_count() > 0, "vuruş kıymık saçar, kapı durur")
	wear.smash_door()
	assert(wear.door_broken and wear.door_gap != null and wear.door_gap.get_parent() == door, "kapı kırıldı: kapı katmanında koyu boşluk")
	assert(wear.door_gap.z_index == HouseExteriorWear.DOOR_GAP_Z and not wear.door_gap.z_as_relative, "ön derinlik kopyasının üstünde")
	var leaf: Rect2 = wear.door_opening()
	assert(leaf.position.x >= -1.0 and leaf.position.x <= 2.0 and leaf.position.y >= 10.0 and leaf.position.y <= 15.0, "boşluk kapı kanadının sol üstünden başlar (duvar/çatı değil): %s" % leaf)
	assert(leaf.size.x >= 16.0 and leaf.size.x <= 21.0 and leaf.size.y >= 24.0 and leaf.size.y <= 30.0, "boşluk yalnız kapı kanadı kadar (32x48 karonun tamamı değil): %s" % leaf)
	assert(wear.door_gap.polygon.size() == 4 and wear.door_gap.polygon[0] == leaf.position and wear.door_gap.polygon[2] == leaf.end, "çokgen kanadın dikdörtgeni")
	var gap: Polygon2D = wear.door_gap
	wear.smash_door()
	assert(wear.door_gap == gap, "ikinci kırılma yeni kopya yapmaz")
	_cleanup()


func test_freeze_for_ending_ignores_late_host_state() -> void:
	var siege: HouseSiege = _track(HouseSiege.new())
	add_child(siege)
	var downs: Array = []
	siege.ward_changed.connect(func(up: bool) -> void: downs.append(up))
	siege.freeze_for_ending(false)
	assert(siege.ending and siege.ward_up() and downs.is_empty(), "dondurma tek başına kubbeyi kırmaz")
	siege.freeze_for_ending(true)
	assert(siege.ward_down and downs == [false], "kubbe kırılır")
	siege.apply_state(200.0, 0, 400.0)
	assert(siege.ward_down, "geç gelen host durumu kubbeyi geri getirmez")
	_cleanup()


func test_main_plays_scene_before_end_screen() -> void:
	var src: String = (load("res://scripts/main.gd") as GDScript).source_code
	for sig: String in ["func _on_player_died()", "func _on_game_over_synced()"]:
		var start: int = src.find(sig)
		assert(start != -1, sig)
		var end: int = src.find("\nfunc ", start + 1)
		var body: String = src.substr(start, end - start)
		var scene_at: int = body.find("_start_final_scene()")
		var final_at: int = body.rfind("_show_death_overlay(true)")
		assert(scene_at != -1 and final_at != -1 and scene_at < final_at, "%s: önce son sahne, sonra OYUN BİTTİ" % sig)
	var start_fn: int = src.find("func _start_final_scene()")
	var body2: String = src.substr(start_fn, src.find("\nfunc ", start_fn + 1) - start_fn)
	for guard: String in ["is_pvp_for(self)", "run_surrendered", "babaanne_dead"]: ## madde 1332: PvP kapısı is_pvp_for
		assert(body2.contains(guard), "son sahne %s durumunda oynamaz" % guard)
	_cleanup()
