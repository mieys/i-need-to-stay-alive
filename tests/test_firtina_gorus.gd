extends Node

const Sand := preload("res://scripts/kum_firtinasi.gd")
const Snow := preload("res://scripts/kar_firtinasi.gd")
const Cold := preload("res://scripts/kis_soguk.gd")
const AtmosphereMath := preload("res://scripts/atmosphere_math.gd")
const AtmosphereScript := preload("res://scripts/atmosphere.gd")
const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const VisionFogScript := preload("res://scripts/vision_fog.gd")
const Badge := preload("res://scripts/status_effect_badge.gd")


class FakeAtmosphere extends Node:
	var k: float = 0.0
	var dark: float = 0.0

	func get_sandstorm() -> float:
		return k

	func get_darkness() -> float:
		return dark

	func get_vision_multiplier() -> float:
		return 1.0


class FakeBody extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var is_indoors: bool = false


class FakeSnowPlayer extends Node:
	var kar: float = -1.0

	func set_kar_firtinasi(v: float) -> void:
		kar = v


func test_blizzard_math_and_profile() -> void:
	var storm3: Vector3 = AtmosphereMath.weather_targets(AtmosphereMath.Weather.STORM)
	assert(Snow.targets(storm3, true, true) == Vector4(1.0, 1.0, 0.0, 1.0), "kar fırtınası: yoğun kar + rüzgâr, yıldırım yok")
	assert(Snow.targets(storm3, true, false).w == 0.0)
	assert(Snow.cold_loss_mult(0.0) == 1.0 and is_equal_approx(Snow.cold_loss_mult(1.0), Snow.COLD_LOSS_MULT))
	assert(is_equal_approx(Cold.step(10.0, 1.0, false, 2.5), 12.5), "fırtınada ısı kaybı hızlanır")
	assert(is_equal_approx(Cold.step(10.0, 1.0, true, 2.5), maxf(0.0, 10.0 - Cold.WARM_RATE)), "ateş başında ısınma aynı")
	assert(Snow.roll_gap(0.0) == Snow.GAP_MIN and Snow.roll_gap(1.0) == Snow.GAP_MAX)
	assert(Snow.status_entry(0.0).is_empty() and str(Snow.status_entry(1.0).get("kind")) == "blizzard")
	assert(Badge.INFO.has("blizzard") and ResourceLoader.exists(Snow.ICON_PATH))
	assert(str(Badge.INFO["blizzard"][1]).contains("2,5"), "açıklama COLD_LOSS_MULT ile aynı")
	if OS.get_environment("HARITA") != "":
		return
	var prev: String = str(GameManager.selected_map)
	for id: String in MapProfiles.ids():
		GameManager.selected_map = id
		assert(MapProfiles.blizzard() == (id == "kis_ada"), "kar fırtınası yalnız Ayaz Zirvesi'nde: %s" % id)
	GameManager.selected_map = prev


func test_blizzard_schedule_and_local_player() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var prev: String = str(GameManager.selected_map)
	GameManager.selected_map = "kis_ada"
	var fake := FakeSnowPlayer.new()
	fake.add_to_group("player")
	add_child(fake)
	var atm: Node2D = AtmosphereScript.new()
	add_child(atm)
	atm.set_process(false)
	atm.weather = AtmosphereMath.Weather.CLEAR
	atm._weather_remaining = 1000.0
	atm._storm_wait = 0.4
	atm._process(0.5)
	assert(atm.weather == AtmosphereMath.Weather.STORM, "bekleme bitince kar fırtınası başlar")
	assert(atm._weather_remaining >= Snow.DUR_MIN - 0.6 and atm._weather_remaining <= Snow.DUR_MAX)
	for i in 30:
		atm._process(0.5)
	assert(is_equal_approx(float(atm.get_blizzard()), 1.0) and float(atm.storm_intensity) == 0.0, "tam şiddet, yıldırım yok")
	assert(is_equal_approx(fake.kar, 1.0), "yerel oyuncuya şiddet yazılır")
	assert(float(atm.get_sandstorm()) == 0.0)
	assert(str(atm.debug_describe()).contains("Kar Fırtınası"))
	assert(atm._state().has("bw"))
	atm._weather_remaining = 0.1
	atm._process(0.5)
	assert(atm.weather != AtmosphereMath.Weather.STORM, "fırtına biter")
	assert(atm._storm_wait >= Snow.GAP_MIN - 0.6 and atm._storm_wait <= Snow.GAP_MAX, "sonraki fırtınaya kadar ara")
	for i in 30:
		atm._process(0.5)
	assert(fake.kar == 0.0)
	atm.free()
	fake.free()
	GameManager.selected_map = prev


func test_sand_vision_math() -> void:
	assert(is_equal_approx(Sand.vision_radius_mult(1.0), Sand.VISION_MULT), "tam fırtınada görüş eski menzilin %75'i")
	assert(Sand.VISION_MULT < 1.0)
	assert(is_equal_approx(Sand.vision_radius_mult(0.0), Sand.VISION_FAR_MULT))
	assert(not Sand.fog_on(0.0) and Sand.fog_on(1.0))


func test_sandstorm_fog_hides_far_ally_and_restores() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var prev: String = str(GameManager.selected_map)
	GameManager.selected_map = "dort_kose"
	var any_map: CanvasLayer = VisionFogScript.new()
	any_map.set("in_game", true)
	add_child(any_map)
	assert(any_map.is_processing() and any_map.is_storm_mode(), "gece her haritada görüşü daraltır -> sis her haritada hazır")
	any_map.free()

	GameManager.selected_map = "col_ada"
	var atm := FakeAtmosphere.new()
	atm.add_to_group("atmosphere")
	add_child(atm)
	var fog: CanvasLayer = VisionFogScript.new()
	fog.set("in_game", true)
	add_child(fog)
	fog.set_process(false)
	assert(fog.is_storm_mode())
	var center: Vector2 = get_viewport().get_visible_rect().size * 0.5
	var me := FakeBody.new()
	me.add_to_group("player")
	add_child(me)
	me.global_position = center
	var near := FakeBody.new()
	near.add_to_group("remote_players")
	add_child(near)
	near.global_position = center + Vector2(40.0, 0.0)
	var far := FakeBody.new()
	far.add_to_group("remote_players")
	add_child(far)
	far.global_position = center + Vector2(VisionFogScript.VISION_RADIUS * VisionFogScript.VISION_WIDTH_SCALE * 1.1, 0.0)
	var enemy := Node2D.new()
	enemy.add_to_group("enemies")
	add_child(enemy)
	enemy.global_position = far.global_position + Vector2(0.0, 5.0)

	fog.update_fog(0.05)
	assert(not fog.is_active() and far.visible and enemy.visible, "fırtına yokken sis yok")
	assert(VisionFogScript.current_radius(get_tree()) == VisionFogScript.VISION_RADIUS)

	atm.k = 1.0
	for i in 4:
		fog.update_fog(0.05)
	assert(fog.is_active(), "fırtınada sis açık")
	assert(fog.get_source_count() == 1, "arkadaşlar görüş paylaşmaz")
	assert(is_equal_approx(VisionFogScript.current_radius(get_tree()), VisionFogScript.VISION_RADIUS * Sand.VISION_MULT), "menzil düşer")
	assert(near.visible and not near.has_meta(VisionFogScript.PLAYER_HIDDEN_META), "yakındaki arkadaş görünür")
	assert(not far.visible and far.has_meta(VisionFogScript.PLAYER_HIDDEN_META), "uzaktaki arkadaş gizli (minimap bu meta'ya bakar)")
	assert(not enemy.visible, "görüş dışındaki yaratık gizli")

	atm.k = 0.0
	for i in 4:
		fog.update_fog(0.05)
	assert(not fog.is_active() and far.visible and not far.has_meta(VisionFogScript.PLAYER_HIDDEN_META), "fırtına dinince arkadaş geri gelir")
	assert(enemy.visible)
	for n: Node in [fog, atm, me, near, far, enemy]:
		n.free()
	GameManager.selected_map = prev


func test_night_vision_math() -> void:
	assert(VisionFogScript.night_k(0.0) == 0.0, "gündüz kısıtlama yok")
	assert(VisionFogScript.night_k(AtmosphereMath.AFTERNOON_DARKNESS) == 0.0, "öğleden sonra kararması görüşü kısmaz")
	assert(is_equal_approx(VisionFogScript.night_k(1.0), 1.0), "gece = tam kum fırtınası")
	assert(VisionFogScript.fog_tint_for(0.0, 1.0) == VisionFogScript.FOG_TINT, "gece sisi gece renginde")
	assert(VisionFogScript.fog_tint_for(1.0, 0.0) == Sand.FOG_TINT, "kum fırtınası kum renginde")


func test_night_fog_narrows_vision_on_any_map() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var prev: String = str(GameManager.selected_map)
	GameManager.selected_map = "dort_kose"
	var atm := FakeAtmosphere.new()
	atm.add_to_group("atmosphere")
	add_child(atm)
	var fog: CanvasLayer = VisionFogScript.new()
	fog.set("in_game", true)
	add_child(fog)
	fog.set_process(false)
	var center: Vector2 = get_viewport().get_visible_rect().size * 0.5
	var me := FakeBody.new()
	me.add_to_group("player")
	add_child(me)
	me.global_position = center
	var far := FakeBody.new()
	far.add_to_group("remote_players")
	add_child(far)
	far.global_position = center + Vector2(VisionFogScript.VISION_RADIUS * VisionFogScript.VISION_WIDTH_SCALE * 1.1, 0.0)

	fog.update_fog(0.05)
	assert(not fog.is_active() and far.visible, "gündüz sis yok")
	atm.dark = 1.0
	for i in 4:
		fog.update_fog(0.05)
	assert(fog.is_active(), "gece sis açık")
	assert(fog.get_source_count() == 1, "gece arkadaşlar görüş paylaşmaz")
	assert(is_equal_approx(VisionFogScript.current_radius(get_tree()), VisionFogScript.VISION_RADIUS * Sand.VISION_MULT), "gece menzil fırtınadaki kadar düşer")
	assert(not far.visible and far.has_meta(VisionFogScript.PLAYER_HIDDEN_META), "gece uzaktaki arkadaş gizli")
	atm.dark = 0.0
	for i in 4:
		fog.update_fog(0.05)
	assert(not fog.is_active() and far.visible, "sabah olunca her şey geri gelir")
	for n: Node in [fog, atm, me, far]:
		n.free()
	GameManager.selected_map = prev


class FakeSpectate extends Node:
	var target: Node2D = null

	func watched_target() -> Node2D:
		return target


func test_downed_spectator_sees_watched_ally_at_night() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var prev: String = str(GameManager.selected_map)
	GameManager.selected_map = "dort_kose"
	var atm := FakeAtmosphere.new()
	atm.dark = 1.0
	atm.add_to_group("atmosphere")
	add_child(atm)
	var fog: CanvasLayer = VisionFogScript.new()
	fog.set("in_game", true)
	add_child(fog)
	fog.set_process(false)
	var center: Vector2 = get_viewport().get_visible_rect().size * 0.5
	var me := FakeBody.new()
	me.is_dead = true
	me.is_downed = true
	me.add_to_group("player")
	add_child(me)
	me.global_position = center
	var far := FakeBody.new()
	far.add_to_group("remote_players")
	add_child(far)
	far.global_position = center + Vector2(VisionFogScript.VISION_RADIUS * VisionFogScript.VISION_WIDTH_SCALE * 1.5, 0.0)
	var spectate := FakeSpectate.new()
	spectate.add_to_group("downed_spectate")
	add_child(spectate)

	for i in 4:
		fog.update_fog(0.05)
	assert(not far.visible, "izlenmeyen uzak arkadaş gizli")
	spectate.target = far
	for i in 4:
		fog.update_fog(0.05)
	assert(far.visible and fog.get_source_count() == 2, "yerdeyken izlenen arkadaşın çevresi görünür")
	spectate.target = null
	for i in 4:
		fog.update_fog(0.05)
	assert(not far.visible and fog.get_source_count() == 1, "izleme bitince görüş bedene döner")
	for n: Node in [fog, atm, me, far, spectate]:
		n.free()
	GameManager.selected_map = prev


func test_night_fog_hides_far_fx_and_restores() -> void:
	if OS.get_environment("HARITA") != "":
		return
	var prev: String = str(GameManager.selected_map)
	GameManager.selected_map = "dort_kose"
	var atm := FakeAtmosphere.new()
	atm.add_to_group("atmosphere")
	add_child(atm)
	var fog: CanvasLayer = VisionFogScript.new()
	fog.set("in_game", true)
	add_child(fog)
	fog.set_process(false)
	var center: Vector2 = get_viewport().get_visible_rect().size * 0.5
	var me := FakeBody.new()
	me.add_to_group("player")
	add_child(me)
	me.global_position = center
	var near_fx := Node2D.new()
	near_fx.scene_file_path = "res://scenes/fx_fire_impact.tscn"
	add_child(near_fx)
	near_fx.global_position = center + Vector2(30.0, 0.0)
	var far_fx := Node2D.new()
	far_fx.scene_file_path = "res://scenes/fx_fire_impact.tscn"
	add_child(far_fx)
	far_fx.global_position = center + Vector2(VisionFogScript.VISION_RADIUS * VisionFogScript.VISION_WIDTH_SCALE * 1.1, 0.0)
	var other := Node2D.new()
	add_child(other)
	other.global_position = far_fx.global_position
	assert(near_fx.is_in_group(VisionFogScript.FX_GROUP) and far_fx.is_in_group(VisionFogScript.FX_GROUP), "fx_ sahneleri izlenir")
	assert(not other.is_in_group(VisionFogScript.FX_GROUP), "fx olmayan düğüm izlenmez")

	fog.update_fog(0.05)
	assert(far_fx.visible, "gündüz efekt görünür")
	atm.dark = 1.0
	for i in 4:
		fog.update_fog(0.05)
	assert(fog.is_active())
	assert(near_fx.visible, "menzildeki efekt görünür")
	assert(not far_fx.visible, "gece menzil dışı efekt gizli")
	assert(other.visible, "efekt olmayan düğüme dokunulmaz")
	atm.dark = 0.0
	for i in 4:
		fog.update_fog(0.05)
	assert(far_fx.visible and not far_fx.has_meta(VisionFogScript.FX_HIDDEN_META), "sabah efekt geri gelir")
	for n: Node in [fog, atm, me, near_fx, far_fx, other]:
		n.free()
	GameManager.selected_map = prev
