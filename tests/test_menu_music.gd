extends Node

## Menü müziği (scripts/menu_music.gd): akış yüklenir, döngülü, Müzik bus'ında; ana menü / oda sahnelerinde çalar (kısık), karakter seçimi dahil diğer sahnelerde söner.


func _make() -> AudioStreamPlayer:
	var m: AudioStreamPlayer = preload("res://scripts/menu_music.gd").new()
	add_child(m)
	return m


func test_stream_loops_on_music_bus() -> void:
	var m := _make()
	assert(m.stream is AudioStreamMP3, "mp3 akışı yüklenmeli")
	assert((m.stream as AudioStreamMP3).loop, "döngülü olmalı")
	assert(m.bus == &"Music", "Müzik bus'ında olmalı: %s" % m.bus)
	m.queue_free()


func test_select_screens_silent_and_main_menu_plays() -> void:
	var m := _make()
	var scene: Node = get_tree().current_scene
	assert(scene != null, "current_scene yok")
	var old_path: String = scene.scene_file_path
	scene.scene_file_path = "res://scenes/main_menu.tscn"
	for i in 40:
		m._process(0.1)
	assert(m.playing, "ana menüde çalmalı")
	assert(m.volume_db <= -9.0 and m.volume_db > -30.0, "kısık ama duyulur olmalı: %s" % m.volume_db)
	assert(m.stream.resource_path.ends_with("menu_music_for_originz.mp3"), "ana menüde For Originz: %s" % str(m.stream))
	## 2026-11-21: karakter seçimi müziği (telifli Home Stretch) kaldırıldı -> seçim, yükleme ve oyun sahneleri sessiz
	for path in ["res://scenes/character_select.tscn", "res://scenes/lobby_menu.tscn", "res://scenes/loading_screen.tscn", "res://scenes/main.tscn"]:
		scene.scene_file_path = "res://scenes/main_menu.tscn"
		for i in 40:
			m._process(0.1)
		assert(m.playing, "ana menüde çalmalı")
		scene.scene_file_path = path
		for i in 40:
			m._process(0.1)
		assert(not m.playing, "%s sahnesinde susmalı" % path)
	scene.scene_file_path = old_path
	m.queue_free()


func test_map_select_track_plays_through_loading_and_fades_before_start() -> void:
	var m := _make()
	var scene: Node = get_tree().current_scene
	var old_path: String = scene.scene_file_path
	var map_screen := Node.new()
	map_screen.add_to_group("world_map_screen")
	add_child(map_screen)
	scene.scene_file_path = "res://scenes/character_select.tscn"
	for i in 40:
		m._process(0.1)
	assert(m.playing and m.stream.resource_path.ends_with("map_select_music_a_mission.mp3"), "harita ekranında A Mission: %s" % str(m.stream))
	assert((m.stream as AudioStreamMP3).loop, "döngülü olmalı")
	map_screen.free()
	scene.scene_file_path = "res://scenes/loading_screen.tscn"
	for i in 40:
		m._process(0.1)
	assert(m.playing and is_equal_approx(m.volume_db, m.SELECT_DB), "yüklemede çalmaya devam etmeli: %s" % m.volume_db)
	m.release_map_music()
	m._process(0.1)
	assert(m.playing and m.volume_db < m.SELECT_DB, "oyun başlarken yumuşak sönmeli")
	for i in 40:
		m._process(0.1)
	assert(not m.playing, "sönünce durmalı")
	scene.scene_file_path = old_path
	m.queue_free()
