extends Node

## Cila planı 2026-12-22 madde 8: ipuçlarındaki ve duraklatma alt satırındaki tuş adları ayarlardaki tuşu izler.

const LoadingScript: GDScript = preload("res://scripts/loading_screen.gd")
const PauseMenuScene := preload("res://scenes/pause_menu.tscn")


func _tip_for(action: String) -> String:
	for p: String in LoadingScript.TIPS:
		if (LoadingScript.TIP_ACTIONS.get(p, []) as Array).has(action):
			return p
	return ""


func test_tips_follow_rebound_keys() -> void:
	for c: Array in [["skill4", KEY_F, KEY_G], ["interact", KEY_SPACE, KEY_V], ["skill", KEY_Q, KEY_Z],
			["skill2", KEY_E, KEY_X], ["skill3", KEY_R, KEY_C]]:
		var action: String = c[0]
		var pattern: String = _tip_for(action)
		assert(pattern != "", "ipucu var: %s" % action)
		var was: int = GameManager.get_keybind_keycode(action)
		var before: String = LoadingScript.tip_text(pattern)
		assert(not before.contains("%s"), "tuş adı dolmuş: %s" % before)
		assert(before.contains(GameManager.get_action_hint_label(action)), "eski tuş adı: %s" % before)
		GameManager.set_keybind_override(action, c[2])
		var after: String = LoadingScript.tip_text(pattern)
		GameManager.set_keybind_override(action, was)
		assert(after != before and after.contains(OS.get_keycode_string(c[2]).to_upper()), "yeni tuş: %s" % after)


func test_no_tip_hard_codes_a_key() -> void:
	for p: String in LoadingScript.TIPS:
		for bad: String in ["F tuşu", "Space", "Q, E ve R"]:
			assert(not p.contains(bad), "sabit tuş adı kaldı: %s" % p)


func test_tips_show_gamepad_buttons() -> void:
	var gp: Node = GameManager.get_node("GamepadUi")
	var saved: Dictionary = {}
	var defaults: Dictionary = {"skill": JOY_BUTTON_Y, "skill2": JOY_BUTTON_X, "skill3": JOY_BUTTON_RIGHT_SHOULDER}
	for action: String in defaults:
		saved[action] = InputMap.action_get_events(action)
		InputMap.action_erase_events(action)
		var ev := InputEventJoypadButton.new()
		ev.button_index = defaults[action]
		InputMap.action_add_event(action, ev)
	gp.set("joypad_active", true)
	var text: String = LoadingScript.tip_text(_tip_for("skill"))
	gp.set("joypad_active", false)
	for action: String in saved:
		InputMap.action_erase_events(action)
		for old: InputEvent in saved[action]:
			InputMap.action_add_event(action, old)
	assert(text.begins_with("Y, X ve RB"), "kumanda tuşları: %s" % text)


func test_loading_label_shows_a_filled_tip() -> void:
	var s: Control = (load("res://scenes/loading_screen.tscn") as PackedScene).instantiate()
	s.autostart_loader = false
	add_child(s)
	s.set_process(false)
	var tip: Label = s.find_child("TipLabel", true, false)
	assert(not tip.text.contains("%s"), "kalıp ekrana çıkmaz: %s" % tip.text)
	assert(tip.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED, "dolu metin yeniden çevrilmez")
	s.free()


func _hint_texts(m: Node) -> Array:
	var out: Array = []
	for l: Node in m.find_child("KeyHint", true, false).find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out


func _pause_hint() -> Array:
	var m: CanvasLayer = PauseMenuScene.instantiate()
	add_child(m)
	var t: Array = _hint_texts(m)
	m.free()
	return t


func test_pause_hint_follows_move_keys_and_gamepad() -> void:
	var up: int = GameManager.get_keybind_keycode("move_up")
	var down: int = GameManager.get_keybind_keycode("move_down")
	assert(_pause_hint().has("W/S"), "varsayılan: %s" % str(_pause_hint()))
	GameManager.set_keybind_override("move_up", KEY_I)
	GameManager.set_keybind_override("move_down", KEY_K)
	var t: Array = _pause_hint()
	GameManager.set_keybind_override("move_up", up)
	GameManager.set_keybind_override("move_down", down)
	assert(t.has("I/K") and t.has("ESC") and t.has("Enter"), "yeni tuşlar: %s" % str(t))
	var gp: Node = GameManager.get_node("GamepadUi")
	gp.set("joypad_active", true)
	var pad: Array = _pause_hint()
	gp.set("joypad_active", false)
	assert(pad.has("START") and pad.has("A") and pad.has("L-YUK/L-AŞA"), "kumanda: %s" % str(pad))
