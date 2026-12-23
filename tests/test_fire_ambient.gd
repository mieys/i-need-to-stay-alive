extends Node

const FireAmbient: GDScript = preload("res://scripts/fire_ambient.gd")
const HouseInteriorScript: GDScript = preload("res://scripts/house_interior.gd")
const FakePlayer = preload("res://tests/test_babaanne.gd").FakePlayer

var _spawned: Array = []


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _add(n: Node) -> Node:
	add_child(n)
	_spawned.append(n)
	return n


func test_stream_is_looping_ogg() -> void:
	var a: AudioStreamPlayer = _add(FireAmbient.new())
	assert(a.stream is AudioStreamOggVorbis, "ates sesi ice aktarilmamis")
	assert((a.stream as AudioStreamOggVorbis).loop)
	assert(a.stream.get_length() > 40.0)
	_cleanup()


func test_volume_follows_distance_and_visibility() -> void:
	var p: Node2D = FakePlayer.new()
	p.add_to_group("player")
	_add(p)
	var room: Node2D = _add(Node2D.new())
	var src := Node2D.new()
	room.add_child(src)
	FireAmbient.mark(src, "somine")
	var a: AudioStreamPlayer = _add(FireAmbient.new())
	p.global_position = Vector2(10.0, 0.0)
	assert(is_equal_approx(a._target_amount(), 1.0))
	p.global_position = Vector2(200.0, 0.0)
	var mid: float = a._target_amount()
	assert(mid > 0.0 and mid < 1.0)
	p.global_position = Vector2(400.0, 0.0)
	assert(a._target_amount() == 0.0)
	p.global_position = Vector2.ZERO
	room.visible = false
	assert(a._target_amount() == 0.0)
	_cleanup()


func test_torch_and_campfire_use_camp_loop_one_at_a_time() -> void:
	var p: Node2D = FakePlayer.new()
	p.add_to_group("player")
	_add(p)
	var hearth: Node2D = _add(Node2D.new())
	var torch: Node2D = _add(Node2D.new())
	torch.position = Vector2(2000.0, 0.0)
	FireAmbient.mark(hearth, "somine")
	FireAmbient.mark(torch, "mesale")
	var a: AudioStreamPlayer = _add(FireAmbient.new())
	a.set_process(false)
	assert(a.stream.resource_path == FireAmbient.STREAM_PATH)
	p.global_position = Vector2(2000.0, 0.0)
	for i in 120:
		a._process(0.05)
	assert(a.stream.resource_path == FireAmbient.CAMP_STREAM_PATH)
	assert((a.stream as AudioStreamOggVorbis).loop)
	assert(is_equal_approx(a._target_amount(), FireAmbient.GAIN["mesale"]))
	p.global_position = Vector2.ZERO
	for i in 120:
		a._process(0.05)
	assert(a.stream.resource_path == FireAmbient.STREAM_PATH)
	_cleanup()


func test_camp_fire_fades_muffles_and_pans_with_distance() -> void:
	var near: float = FireAmbient.camp_falloff(0.0, 300.0)
	var mid: float = FireAmbient.camp_falloff(130.0, 300.0)
	assert(is_equal_approx(near, 1.0))
	assert(mid < 0.4 and mid > 0.2)
	assert(FireAmbient.camp_falloff(200.0, 300.0) < 0.1)
	assert(FireAmbient.camp_falloff(300.0, 300.0) == 0.0)
	assert(FireAmbient.camp_cutoff(200.0, 300.0) < FireAmbient.camp_cutoff(100.0, 300.0))
	var p: Node2D = FakePlayer.new()
	p.add_to_group("player")
	_add(p)
	var fire: Node2D = _add(Node2D.new())
	fire.position = Vector2(150.0, 0.0)
	FireAmbient.mark(fire, "kamp_atesi")
	var a: AudioStreamPlayer = _add(FireAmbient.new())
	a.set_process(false)
	for i in 120:
		a._process(0.05)
	assert(a.bus == &"Fire")
	var idx: int = AudioServer.get_bus_index(&"Fire")
	assert(AudioServer.get_bus_send(idx) == &"Ambient")
	assert((AudioServer.get_bus_effect(idx, 0) as AudioEffectLowPassFilter).cutoff_hz < 6000.0)
	assert((AudioServer.get_bus_effect(idx, 1) as AudioEffectPanner).pan > 0.0)
	_cleanup()


func test_hearth_sounds_distant_indoors() -> void:
	assert(is_equal_approx(FireAmbient.hearth_falloff(0.0, 340.0), 1.0))
	assert(FireAmbient.hearth_falloff(200.0, 340.0) < 0.35)
	assert(FireAmbient.hearth_falloff(340.0, 340.0) == 0.0)
	var p: Node2D = FakePlayer.new()
	p.add_to_group("player")
	_add(p)
	var src: Node2D = _add(Node2D.new())
	src.position = Vector2(180.0, 0.0)
	FireAmbient.mark(src, "somine")
	var a: AudioStreamPlayer = _add(FireAmbient.new())
	a.set_process(false)
	for i in 120:
		a._process(0.05)
	assert(a.bus == &"Hearth")
	var idx: int = AudioServer.get_bus_index(&"Hearth")
	assert(AudioServer.get_bus_send(idx) == &"Ambient")
	assert((AudioServer.get_bus_effect(idx, 0) as AudioEffectLowPassFilter).cutoff_hz < 3000.0)
	assert((AudioServer.get_bus_effect(idx, 1) as AudioEffectPanner).pan > 0.0)
	assert((AudioServer.get_bus_effect(idx, 2) as AudioEffectReverb).wet > 0.2)
	_cleanup()


func test_menu_uses_camp_loop() -> void:
	var host: Control = _add(Control.new())
	var a: AudioStreamPlayer = FireAmbient.new()
	a.set("menu", true)
	host.add_child(a)
	assert(a.stream.resource_path == FireAmbient.CAMP_STREAM_PATH)
	_cleanup()


func test_house_hearths_are_marked() -> void:
	var p: Node2D = FakePlayer.new()
	p.add_to_group("player")
	_add(p)
	var house: Node2D = _add(HouseInteriorScript.new())
	house.set_process(false)
	var light: Node = house.get_light()
	var expected: int = 0
	for s: Dictionary in light.source_lights():
		var is_fire: bool = ["somine", "soba", "kazan_ocak"].has(str(s["key"]))
		assert((s["light"] as Node).is_in_group(FireAmbient.GROUP) == is_fire)
		if is_fire:
			expected += 1
	assert(expected >= 2)
	_cleanup()


func test_only_one_menu_player_sounds() -> void:
	var first_host: Control = _add(Control.new())
	var second_host: Control = _add(Control.new())
	var first: AudioStreamPlayer = FireAmbient.new()
	first.set("menu", true)
	first_host.add_child(first)
	var second: AudioStreamPlayer = FireAmbient.new()
	second.set("menu", true)
	second_host.add_child(second)
	assert(first._target_amount() == 0.0)
	assert(second._target_amount() == 1.0)
	second_host.visible = false
	assert(first._target_amount() == 1.0)
	_cleanup()


func test_smithy_forge_and_menu_camp_have_fire_sound() -> void:
	var shop: Node2D = _add(load("res://scripts/weapon_shop.gd").new())
	shop.set_process(false)
	var forge: Node = shop.find_child("OcakSesi", true, false)
	assert(forge != null and forge.is_in_group(FireAmbient.GROUP))
	var stage: Control = _add(Control.new())
	load("res://scripts/menu_camp_scene.gd").build(stage)
	assert(stage.get_node_or_null("CampFireSound") != null)
	var arka: Control = _add(Control.new())
	load("res://scripts/menu_hearth_bg.gd").add_to(arka)
	assert(arka.find_child("CampFireSound", true, false) == null, "kamp ateşi sesi yalnız ana menüde")
	load("res://scripts/main.gd")
	_cleanup()
