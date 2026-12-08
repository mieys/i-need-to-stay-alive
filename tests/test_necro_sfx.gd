extends Node


const NecroSfx := preload("res://scripts/necro_sfx.gd")
const NecroFx := preload("res://scripts/necro_fx.gd")


func _ear() -> Vector2:
	var vp: Viewport = get_viewport()
	return vp.get_canvas_transform().affine_inverse() * (vp.get_visible_rect().size * 0.5)


func _scene() -> void:
	NecroSfx.reset()
	if get_tree().current_scene == null:
		var s := Node2D.new()
		get_tree().root.add_child(s)
		get_tree().current_scene = s


func _unit(path: String, key: String, remote: bool) -> Node2D:
	var u: Node2D = (load(path) as PackedScene).instantiate()
	add_child(u)
	u.global_position = _ear()
	u.set_unit(key)
	if remote:
		u.mark_as_network_visual()
	return u


func _row(u: Node2D, anim: String) -> int:
	return 10 * u.NET_ANIMS.find(anim) + 100 * u.NET_UNITS.find(u.unit_key)


func _n(key: StringName) -> int:
	return NecroSfx.active_voices(key).size()


func test_streams_do_not_loop_and_are_trimmed() -> void:
	for key in NecroSfx.SOUNDS:
		for s: AudioStream in NecroSfx.SOUNDS[key]["streams"]:
			assert(s != null and s.get_length() > 0.3 and s.get_length() < 1.8, "%s uzunluk %.2f" % [key, s.get_length() if s else -1.0])
			if s is AudioStreamWAV:
				assert(s.loop_mode == AudioStreamWAV.LOOP_DISABLED and not s.stereo and s.mix_rate == 44100, "wav ayari")
			else:
				assert(not s.loop, "%s dongude" % key)


func test_voice_limits_and_hearing_range() -> void:
	_scene()
	for i in 12:
		for key in NecroSfx.SOUNDS:
			NecroSfx.play(get_tree(), key, _ear() + Vector2(5000.0, 0.0))
	for key in NecroSfx.SOUNDS:
		assert(_n(key) == 0, "duyulmayan ses yer kaplamamali: %s" % key)
	for i in 12:
		for key in NecroSfx.SOUNDS:
			NecroSfx.play(get_tree(), key, _ear())
	for key in NecroSfx.SOUNDS:
		assert(_n(key) == int(NecroSfx.SOUNDS[key]["voices"]), "%s: %d ses" % [key, _n(key)])
	NecroSfx.reset()


func test_owner_unit_sounds() -> void:
	_scene()
	var w: Node2D = _unit("res://scenes/necro_warrior.tscn", "common", false)
	var foe := Node2D.new()
	add_child(foe)
	foe.global_position = w.global_position + Vector2(20.0, 0.0)
	w.play_rise()
	assert(_n(&"rise") == 1, "dogma")
	w._focus_target = foe
	w._start_attack()
	assert(_n(&"sword") == 1, "kilic")
	w.set_unit("armored")
	assert(_n(&"sword") == 1 and _n(&"rise") == 1, "rutbe degisimi sesi tekrarlamamali")
	w._die()
	assert(_n(&"death") == 1, "olum")
	NecroSfx.reset()
	var k: Node2D = _unit("res://scenes/necro_warrior.tscn", "knight", false)
	k._focus_target = foe
	k._start_attack()
	k._start_attack()
	assert(_n(&"sword") == 2 and _n(&"slam") == 0, "dev 1-2")
	assert(NecroSfx.active_voices(&"sword")[0].pitch_scale < 0.95, "dev kilici kalin")
	k._start_attack()
	assert(_n(&"sword") == 2 and _n(&"slam") == 0, "dev 3 darbeden once sessiz")
	k.owner_ap = 0.0
	k._do_strike()
	assert(_n(&"slam") == 1, "dev 3 darbe")
	NecroSfx.reset()
	var a: Node2D = _unit("res://scenes/necro_archer.tscn", "archer", false)
	a._focus_target = foe
	a._start_attack()
	assert(_n(&"sword") == 0 and _n(&"arrow") == 0, "okcu animi sessiz")
	a._do_strike()
	assert(_n(&"arrow") == 1, "ok")
	NecroFx.spawn_fire(get_tree(), _ear())
	assert(_n(&"fire") == 1, "ates")
	NecroSfx.reset()
	for n in [w, k, a, foe]:
		n.queue_free()


func test_network_copy_sounds() -> void:
	_scene()
	var w: Node2D = _unit("res://scenes/necro_warrior.tscn", "common", true)
	w.begin_out()
	assert(_n(&"death") == 0, "hic gorunmeyen kopya olum sesi calmamali")
	w.queue_free()
	w = _unit("res://scenes/necro_warrior.tscn", "ghost_common", true)
	var p: Vector2 = _ear()
	w.update_network_pet_state(p, false, _row(w, "rise"))
	w.update_network_pet_state(p, false, _row(w, "rise"))
	assert(_n(&"rise") == 1, "kopya dogma")
	w.update_network_pet_state(p, true, _row(w, "attack"))
	w.update_network_pet_state(p, true, _row(w, "attack"))
	assert(_n(&"sword") == 1, "kopya kilic bir kez")
	w.update_network_pet_state(p, false, _row(w, "death"))
	w.begin_out()
	assert(_n(&"death") == 1, "kopya olum bir kez")
	NecroSfx.reset()
	var k: Node2D = _unit("res://scenes/necro_warrior.tscn", "ghost_knight", true)
	k.update_network_pet_state(p, true, _row(k, "attack3"))
	assert(_n(&"slam") == 0 and _n(&"sword") == 0 and k._net_slam_left > 0.05, "kopya darbe gecikmeli")
	for i in 120:
		k._process_network_visual(1.0 / 60.0)
	assert(_n(&"slam") == 1, "kopya darbe bir kez")
	NecroSfx.reset()
	w.queue_free()
	k.queue_free()
