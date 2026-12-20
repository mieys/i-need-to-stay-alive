extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const LowHpMusic := preload("res://scripts/low_hp_music.gd")

var _spawned: Array[Node] = []


func _cleanup() -> void:
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _make(hp: float) -> Array:
	NetworkManager.is_multiplayer_active = false
	GameManager.is_game_over = false
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	p.set_physics_process(false)
	p.max_health = 100.0
	p.health = hp
	var m: AudioStreamPlayer = LowHpMusic.new()
	m.set("player", p)
	add_child(m)
	m.set_process(false)
	_spawned.append(p)
	_spawned.append(m)
	return [p, m]


func _run(m: Node, sec: float) -> void:
	for i in int(sec * 60.0):
		m.tick(1.0 / 60.0)


func test_stream_loops_past_the_intro_on_music_bus() -> void:
	var m: AudioStreamPlayer = _make(100.0)[1]
	var s: AudioStreamOggVorbis = m.stream as AudioStreamOggVorbis
	assert(s != null and s.loop, "döngülü ogg")
	assert(is_equal_approx(s.loop_offset, LowHpMusic.LOOP_OFFSET) and s.get_length() > s.loop_offset + 20.0, "döngü noktası: %s / %s" % [s.loop_offset, s.get_length()])
	assert(s.get_length() < 40.0, "sessiz kuyruk kırpılmış: %s" % s.get_length())
	assert(m.bus == &"Music", "bus: %s" % m.bus)
	_cleanup()


func test_silent_above_the_threshold() -> void:
	var m: Node = _make(35.0)[1]
	_run(m, 3.0)
	assert(not m.playing and not m.active, "%35 canda müzik yok")
	_cleanup()


func test_volume_rises_as_health_drops_and_fades_on_heal() -> void:
	var a: Array = _make(29.9)
	var p: Node = a[0]
	var m: Node = a[1]
	_run(m, 3.0)
	assert(m.playing and m.active, "%30 altında çalar")
	assert(absf(m.volume_db - LowHpMusic.QUIET_DB) < 0.2, "eşikte kısık: %s" % m.volume_db)
	p.health = 17.5
	_run(m, 1.0)
	assert(absf(m.volume_db - lerpf(LowHpMusic.QUIET_DB, LowHpMusic.FULL_DB, 0.5)) < 0.1, "%%17,5'te ara ses: %s" % m.volume_db)
	p.health = 5.0
	_run(m, 1.0)
	assert(is_equal_approx(m.volume_db, LowHpMusic.FULL_DB), "%%5'te tam ses: %s" % m.volume_db)
	p.health = 80.0
	_run(m, 3.0)
	assert(not m.active and m.stream_paused, "iyileşince söner ve duraklar")
	p.health = 10.0
	_run(m, 1.0)
	assert(m.playing and not m.stream_paused, "yine düşünce kaldığı yerden sürer")
	_cleanup()


func test_stops_when_downed() -> void:
	var a: Array = _make(10.0)
	_run(a[1], 2.0)
	a[0].is_downed = true
	_run(a[1], 3.0)
	assert(not a[1].active and a[1].stream_paused, "yere düşünce söner")
	a[0].is_downed = false
	_cleanup()


func test_wired_in_main_and_ducks_other_music() -> void:
	assert(FileAccess.get_file_as_string("res://scripts/main.gd").contains("low_hp_music.gd"), "Main düğümü ekler")
	var m: Node = _make(10.0)[1]
	_run(m, 1.0)
	assert(LowHpMusic.is_active_in(get_tree()), "öbür müzikler kısılsın diye görünür")
	_cleanup()
	assert(not LowHpMusic.is_active_in(get_tree()), "düğüm yokken kısma yok")
