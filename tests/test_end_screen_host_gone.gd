extends Node

const VictoryOverlayScript: GDScript = preload("res://scripts/victory_overlay.gd")


class MainStub extends "res://scripts/main.gd":
	var notices: Array[String] = []
	var menu_returns: int = 0

	func _enter_tree() -> void:
		pass

	func _ready() -> void:
		pass

	func _process(_delta: float) -> void:
		pass

	func _exit_tree() -> void:
		pass

	func _show_notice(_kind: String, title: String, _body: String = "", _hold_seconds: float = 2.4, _countdown: float = -1.0,
			_portrait: Texture2D = null) -> Control:
		notices.append(title)
		var holder := CanvasLayer.new()
		var panel := Control.new()
		holder.add_child(panel)
		add_child(holder)
		return panel

	func _return_to_menu_after_disconnect() -> void:
		menu_returns += 1


func _main() -> MainStub:
	var main := MainStub.new()
	add_child(main)
	return main


func _done(main: Node) -> void:
	get_tree().paused = false
	GameManager.is_game_over = false
	main.queue_free()


func test_game_over_screen_stays_when_host_connection_drops() -> void:
	var main := _main()
	GameManager.is_game_over = true
	main._death_overlay_layer = CanvasLayer.new()
	main.add_child(main._death_overlay_layer)
	main._on_multiplayer_server_disconnected()
	var returns: int = main.menu_returns
	var frozen: bool = get_tree().paused
	var notices: int = main.notices.size()
	_done(main)
	assert(returns == 0, "oyun bitti ekranı açıkken ana menüye atılmamalı")
	assert(frozen, "ekranın arkasındaki dünya donmalı")
	assert(notices == 1)


func test_game_over_screen_stays_when_host_leaves_and_notice_shows_once() -> void:
	var main := _main()
	GameManager.is_game_over = true
	main._death_overlay_layer = CanvasLayer.new()
	main.add_child(main._death_overlay_layer)
	main._on_host_left_game()
	main._on_multiplayer_server_disconnected()
	var returns: int = main.menu_returns
	var notices: int = main.notices.size()
	_done(main)
	assert(returns == 0)
	assert(notices == 1, "iki kopma sinyali tek bildirim vermeli")


func test_mid_match_disconnect_still_returns_to_menu() -> void:
	var main := _main()
	GameManager.is_game_over = false
	main._death_overlay_layer = CanvasLayer.new()
	main.add_child(main._death_overlay_layer)
	main._on_multiplayer_server_disconnected()
	main._on_host_left_game()
	var returns: int = main.menu_returns
	var frozen: bool = get_tree().paused
	_done(main)
	assert(returns == 2, "oyun sürerken (izleyici ekranı dahil) eski akış kalmalı")
	assert(not frozen)


func test_victory_screen_stays_and_stops_waiting_for_host() -> void:
	var main := _main()
	var ov := CanvasLayer.new()
	ov.set_script(VictoryOverlayScript)
	ov.call("setup", {"time": 10.0, "tier": 1, "kills": 1, "layer": 0, "victory": true, "solo": false, "char_id": 3}, false, false)
	main.add_child(ov)
	main._victory_overlay = ov
	main._on_host_left_game()
	var returns: int = main.menu_returns
	var wait_text: String = (ov.get_node("Window/VBox/ButtonRow/WaitLabel") as Label).text
	var has_victory: bool = main.has_victory_screen()
	_done(main)
	assert(returns == 0)
	assert(has_victory, "devir bu ekran açıkken başlamamalı")
	assert(wait_text == "Host oyundan ayrıldı")
