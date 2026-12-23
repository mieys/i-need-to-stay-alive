extends Node

const LoadingScene: PackedScene = preload("res://scenes/loading_screen.tscn")


func _screen() -> Control:
	var s: Control = LoadingScene.instantiate()
	s.autostart_loader = false
	add_child(s)
	s.set_process(false)
	s.main_scene_path = "res://scenes/fx_shield_active.tscn"
	return s


func test_leaving_waits_for_the_loader_without_blocking_the_main_thread() -> void:
	var s: Control = _screen()
	var before: Node = get_tree().current_scene
	s._mutex.lock()
	s.start_loader()
	s.leave_to("res://scenes/main_menu.tscn")
	assert(s._abort and s._disconnected, "yükleyiciye dur denmeli, ekran artık Main'e geçmemeli")
	assert(s._thread != null and s._thread.is_alive(), "yükleyici bitmeden ana iş parçacığı beklemeye girmemeli")
	assert(get_tree().current_scene == before, "yeni sahne yükleyici bitmeden okunmamalı")
	s.queue_free()
	s._mutex.unlock()
	await get_tree().process_frame
	await get_tree().process_frame


func test_window_close_is_held_while_the_loading_screen_is_up() -> void:
	var s: Control = _screen()
	assert(not get_tree().auto_accept_quit, "yükleme sırasında kapatma isteği ekran tarafından karşılanmalı")
	s.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	assert(get_tree().auto_accept_quit, "ekran kapanınca eski davranış dönmeli")
