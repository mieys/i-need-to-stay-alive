extends Node

## Cila planı 2026-12-22 madde 5: ANA MENÜ ve tek oyunculu YENİDEN BAŞLA ilk basışta yalnız onay ister, ikinci basışta çıkar.

const PauseMenuScene := preload("res://scenes/pause_menu.tscn")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const FireKit := preload("res://scripts/fire_menu_kit.gd")


class Dummy extends Node:
	var on_leave: Callable

	func mark_leaving_to_menu() -> void:
		on_leave.call()


var _left: int = 0


func _cleanup() -> void:
	NetworkManager.lobby_players = {}
	NetworkManager.is_multiplayer_active = false
	NetworkManager.is_host = false
	NetworkManager.restart_vote_pending = false
	GameManager.is_game_over = false
	get_tree().paused = false
	_left = 0


func _room(host: bool, count: int) -> void:
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = host
	var lp: Dictionary = {}
	for i in count:
		lp[i + 1] = {"name": "O%d" % i, "char_id": 1, "is_ready": true, "is_host": i == 0}
	NetworkManager.lobby_players = lp


func _swap_in_dummy() -> Node:
	var d := Dummy.new()
	d.on_leave = func() -> void: _left += 1
	get_tree().root.add_child(d)
	get_tree().current_scene = d
	return d


func _restore_scene() -> void:
	for i in 4:
		await get_tree().process_frame
	var s: Node = get_tree().current_scene
	get_tree().current_scene = self
	if s != null and s != self:
		s.queue_free()
	await get_tree().process_frame


func _menu() -> CanvasLayer:
	var m: CanvasLayer = PauseMenuScene.instantiate()
	add_child(m)
	return m


func _btn(m: Node, n: String) -> Button:
	return m.find_child(n, true, false) as Button


func _title(b: Button) -> String:
	if b.has_meta("ph_item"):
		return (b.get_meta("ph_item")["label"] as Label).text
	return (b.get_meta("fm_item")["title"] as Label).text


func _sub(b: Button) -> String:
	if b.has_meta("ph_item"):
		var s: Label = b.get_meta("ph_item").get("sub") as Label
		return s.text if s != null and s.visible else ""
	return (b.get_meta("fm_item")["sub"] as Label).text


func test_solo_menu_needs_two_presses() -> void:
	_cleanup()
	_swap_in_dummy()
	var m := _menu()
	await get_tree().process_frame
	var b := _btn(m, "MenuButton")
	b.grab_focus()
	b.pressed.emit()
	assert(_left == 0, "ilk basış çıkmaz")
	assert(_title(b) == "EMİN MİSİN?" and _sub(b) == "Tekrar bas: koşu kaybolur", "onay yazısı: %s / %s" % [_title(b), _sub(b)])
	b.pressed.emit()
	assert(_left == 1, "ikinci basış çıkar")
	await _restore_scene()
	m.queue_free()
	_cleanup()


func test_focus_change_resets_both_confirms() -> void:
	_cleanup()
	_swap_in_dummy()
	var m := _menu()
	await get_tree().process_frame
	var menu := _btn(m, "MenuButton")
	var restart := _btn(m, "RestartButton")
	var resume := _btn(m, "ResumeButton")
	menu.grab_focus()
	menu.pressed.emit()
	resume.grab_focus()
	assert(_title(menu) == "ANA MENÜ" and _sub(menu) == "Koşu burada biter", "ana menü eski haline: %s / %s" % [_title(menu), _sub(menu)])
	menu.grab_focus()
	menu.pressed.emit()
	assert(_left == 0, "sıfırlanınca yine onay ister")
	restart.grab_focus()
	restart.pressed.emit()
	assert(_title(restart) == "EMİN MİSİN?" and _sub(restart) == "Tekrar bas: koşu baştan başlar", "yeniden başlat onayı: %s" % _sub(restart))
	assert(_title(menu) == "ANA MENÜ", "aynı anda tek onay")
	resume.grab_focus()
	assert(_title(restart) == "YENİDEN BAŞLA" and _sub(restart) == "Aynı karakterle baştan", "yeniden başlat eski haline")
	assert(get_tree().current_scene.name != name, "sahne hâlâ yerinde")
	await _restore_scene()
	m.queue_free()
	_cleanup()


func test_solo_restart_second_press_leaves() -> void:
	_cleanup()
	var dummy := _swap_in_dummy()
	var m := _menu()
	await get_tree().process_frame
	var b := _btn(m, "RestartButton")
	b.grab_focus()
	b.pressed.emit()
	await get_tree().process_frame
	assert(get_tree().current_scene == dummy, "ilk basış sahne değiştirmez")
	b.pressed.emit()
	for i in 4:
		await get_tree().process_frame
	var s: Node = get_tree().current_scene
	assert(s != null and s.scene_file_path == "res://scenes/character_select.tscn", "ikinci basış karakter seçimine döner")
	await _restore_scene()
	m.queue_free()
	_cleanup()


func test_real_mouse_click_keeps_the_confirm() -> void:
	_cleanup()
	_swap_in_dummy()
	var m := _menu()
	await get_tree().create_timer(0.7).timeout
	var b := _btn(m, "MenuButton")
	var at: Vector2 = b.get_global_rect().get_center()
	_click(at)
	for i in 3:
		await get_tree().process_frame
	assert(_left == 0, "ilk tık çıkmaz")
	assert(b.has_focus(), "tıklanan düğme odakta kalır")
	assert(m.get("_menu_confirm") == true and _title(b) == "EMİN MİSİN?", "onay kendiliğinden sıfırlanmaz: %s" % _title(b))
	_click(at)
	assert(_left == 1, "ikinci tık çıkar")
	await _restore_scene()
	m.queue_free()
	_cleanup()


func _click(at: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv, true)
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		get_viewport().push_input(ev, true)


func test_online_subtitles_follow_role_and_room() -> void:
	for c: Array in [[true, 2, "Tekrar bas: oda herkes için kapanır"], [true, 1, "Tekrar bas: koşu kaybolur"],
			[false, 2, "Tekrar bas: odadan ayrılırsın"]]:
		_cleanup()
		_swap_in_dummy()
		_room(bool(c[0]), int(c[1]))
		var m := _menu()
		await get_tree().process_frame
		var b := _btn(m, "MenuButton")
		b.grab_focus()
		b.pressed.emit()
		assert(_left == 0 and _sub(b) == str(c[2]), "host=%s kişi=%d: %s" % [c[0], c[1], _sub(b)])
		var row: Control = b.get_meta("fm_item")["row"]
		assert(row.get_combined_minimum_size().x <= b.size.x, "alt yazı sütuna sığar: %s > %s" % [row.get_combined_minimum_size().x, b.size.x])
		_cleanup()
		await _restore_scene()
		m.queue_free()


func test_online_restart_vote_text_is_not_overwritten() -> void:
	_cleanup()
	_room(true, 2)
	var m := _menu()
	await get_tree().process_frame
	var b := _btn(m, "RestartButton")
	b.grab_focus()
	b.pressed.emit()
	assert(_title(b) == "ONAY BEKLENİYOR", "çok oyunculuda ilk basış oylama açar: %s" % _title(b))
	_btn(m, "MenuButton").grab_focus()
	_btn(m, "ResumeButton").grab_focus()
	assert(_title(b) == "ONAY BEKLENİYOR", "odak değişince oylama yazısı ezilmez: %s" % _title(b))
	m.queue_free()
	_cleanup()


func test_game_over_needs_no_confirm() -> void:
	_cleanup()
	_swap_in_dummy()
	GameManager.is_game_over = true
	var m := _menu()
	await get_tree().process_frame
	_btn(m, "MenuButton").pressed.emit()
	assert(_left == 1, "koşu bittiyse tek basış yeter")
	await _restore_scene()
	m.queue_free()
	_cleanup()


func test_phone_shows_and_hides_the_sub_line() -> void:
	_cleanup()
	var was: bool = MobileUIScript.enabled
	MobileUIScript.enabled = true
	_swap_in_dummy()
	var m := _menu()
	await get_tree().create_timer(0.7).timeout
	var b := _btn(m, "MenuButton")
	b.grab_focus()
	b.pressed.emit()
	await get_tree().process_frame
	assert(_left == 0 and _title(b) == "EMİN MİSİN?" and _sub(b) == "Tekrar bas: koşu kaybolur", "telefonda alt yazı: %s" % _sub(b))
	var sl: Label = b.get_meta("ph_item")["sub"]
	var tl: Label = b.get_meta("ph_item")["label"]
	assert(sl.get_minimum_size().x <= sl.size.x, "alt yazı satıra sığar: %s > %s" % [sl.get_minimum_size().x, sl.size.x])
	assert(sl.position.y >= tl.position.y + tl.size.y - 1.0 and sl.position.y + sl.size.y <= b.size.y + 1.0, "başlık ve alt yazı üst üste binmez: %s %s %s %s %s" % [tl.position, tl.size, sl.position, sl.size, b.size])
	_btn(m, "ResumeButton").grab_focus()
	assert(_sub(b) == "" and _title(b) == "ANA MENÜ" and is_equal_approx(tl.size.y, b.size.y), "onay sıfırlanınca eski görünüm")
	await _restore_scene()
	m.queue_free()
	MobileUIScript.enabled = was
	FireKit.use_phone_palette(was)
	_cleanup()


class OwnerDummy extends Dummy:
	var leaves: int = 0

	func _on_death_overlay_menu_pressed() -> void:
		leaves += 1


func test_leaving_is_run_by_the_scene_so_closing_the_menu_cannot_lose_it() -> void:
	_cleanup()
	var d := OwnerDummy.new()
	d.on_leave = func() -> void: _left += 1
	get_tree().root.add_child(d)
	get_tree().current_scene = d
	GameManager.is_game_over = true
	var m := _menu()
	await get_tree().process_frame
	_btn(m, "MenuButton").pressed.emit()
	m.queue_free()
	for i in 4:
		await get_tree().process_frame
	assert(d.leaves == 1, "ayrılmayı menü değil sahne yürütür: %d" % d.leaves)
	await _restore_scene()
	_cleanup()
