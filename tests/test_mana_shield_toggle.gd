extends Node

## MANA KALKANI AÇ/KAPA (madde 842): TAB ile açılır; kapalıyken hasar emmez, mermiyi durdurmaz, baloncuk görünmez. Yetenek bedeli aynı.
## Açılışta baloncuk kısa süre görünür, kapanışta aynı büyüme animasyonu tersten oynar. Uzak kukla da aynı geçişi gösterir.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemoteScene: PackedScene = preload("res://scenes/remote_player.tscn")
const ShieldBubbleHit := preload("res://scripts/shield_bubble_hit.gd")
const DT := 1.0 / 60.0

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = 1
	GameManager.selected_character = 1
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.set_physics_process(false)
	player.dodge_chance = 0.0
	player.item_shield_max = 500.0
	player.item_shield_hp = 500.0
	player.shield_protection = 0.9
	## Madde 852: yalnız ALINAN kalkan türü açılır (oyun başındaki "Mana" açılmaz) -> aç/kapa testleri alınmış türle koşar.
	_prev_enchant = GameManager.shield_enchant
	GameManager.shield_enchant = "shield_kale"
	return player


var _prev_enchant: String = ""


func _cleanup() -> void:
	GameManager.shield_enchant = _prev_enchant
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	Input.action_release("mana_shield")
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func test_binding_is_tab_and_rebindable() -> void:
	var tab := false
	for ev: InputEvent in InputMap.action_get_events("mana_shield"):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_TAB:
			tab = true
	assert(tab or GameManager.get_keybind_keycode("mana_shield") != KEY_TAB, "varsayılan tuş TAB olmalı")
	var listed := false
	for entry: Dictionary in GameManager.REBINDABLE_ACTIONS:
		if entry["action"] == "mana_shield":
			listed = true
	assert(listed, "Ayarlar > TUŞLAR'da olmalı")


func test_off_by_default_and_does_not_absorb() -> void:
	var p: Node = _make_player()
	assert(not p.mana_shield_on, "oyuna kapalı başlanır")
	var hp0: float = p.health
	p.take_damage(10.0, null)
	assert(is_equal_approx(p.item_shield_hp, 500.0), "kapalı kalkan harcanmaz: %s" % p.item_shield_hp)
	assert(p.health < hp0, "hasar cana gider")
	assert(ShieldBubbleHit.radius_of(p) == 0.0, "kapalıyken mermi baloncuğa çarpmaz")
	_cleanup()


func test_mana_cannot_open() -> void:
	## Madde 878: Standart "Mana" da açılır (başlangıçta koruma açık); HİÇ kalkan yoksa açılmaz, uyarı çıkar.
	var p: Node = _make_player()
	var prev_std: int = GameManager.shield_standart_level
	GameManager.shield_enchant = ""
	GameManager.shield_standart_level = 0
	assert(not ShieldEnchantDefs.can_toggle())
	p.toggle_mana_shield()
	assert(not p.mana_shield_on, "kalkan yokken açılmaz")
	p.set_mana_shield(true)
	assert(not p.mana_shield_on, "set_mana_shield da açmaz")
	assert(p._mana_none_msg_msec > 0, "basınca uyarı yazısı çıkar")
	assert(str(ShieldEnchantDefs.TYPES[ShieldEnchantDefs.STANDART]["name"]) == "Mana", "adı yalnız Mana")
	GameManager.shield_standart_level = 1
	assert(ShieldEnchantDefs.can_toggle(), "Standart Mana açılır")
	p.toggle_mana_shield()
	assert(p.mana_shield_on, "Standart açılır")
	p.set_mana_shield(false)
	GameManager.shield_standart_level = prev_std
	GameManager.shield_enchant = "shield_savas"
	p.toggle_mana_shield()
	assert(p.mana_shield_on, "alınan tür açılır")
	_cleanup()


func test_on_absorbs() -> void:
	var p: Node = _make_player()
	p.toggle_mana_shield()
	assert(p.mana_shield_on)
	assert(ShieldBubbleHit.radius_of(p) > 0.0, "açıkken mermi baloncukta söner")
	p.take_damage(10.0, null)
	assert(p.item_shield_hp < 500.0, "açık kalkan hasarı emer")
	_cleanup()


func test_ability_cost_is_paid_while_off() -> void:
	var p: Node = _make_player()
	assert(p._has_enough_ability_shield(50.0))
	p._spend_ability_shield_cost(50.0)
	assert(is_equal_approx(p.item_shield_hp, 450.0), "yetenek bedeli kapalıyken de ödenir: %s" % p.item_shield_hp)
	_cleanup()


func test_double_press_guard_then_close() -> void:
	var p: Node = _make_player()
	p.toggle_mana_shield()
	p.toggle_mana_shield()
	assert(p.mana_shield_on, "açar açmaz ikinci basış kapatmaz")
	p._toggle_opened_msec["mana"] = Time.get_ticks_msec() - 2000
	p.toggle_mana_shield()
	assert(not p.mana_shield_on)
	p.toggle_mana_shield()
	assert(p.mana_shield_on, "kapattıktan sonra hemen yeniden açılabilir")
	_cleanup()


func test_open_shows_briefly_close_plays_reversed() -> void:
	var p: Node = _make_player()
	var sv: Node = p.shield_visual
	var bubble: AnimatedSprite2D = sv.get_node("BubbleSprite")
	p.toggle_mana_shield()
	assert(sv.visible and bubble.animation == &"grow" and bubble.get_playing_speed() > 0.0, "açılış büyüyerek")
	p._shield_regenerating = false
	for i in 30:
		p._update_shield_bubble(DT)
	assert(sv.visible, "kısa süre görünür kalır")
	for i in 60:
		p._update_shield_bubble(DT)
	assert(not p._bubble_active, "sonra kaybolur")
	p._toggle_opened_msec["mana"] = Time.get_ticks_msec() - 2000
	p.toggle_mana_shield()
	assert(sv.visible and sv.is_closing(), "kapanış görünür")
	assert(bubble.animation == &"grow" and bubble.get_playing_speed() < 0.0, "büyüme tersten oynar")
	var last: int = bubble.sprite_frames.get_frame_count("grow") - 1
	assert(bubble.frame == last, "son kareden başlar: %d / %d" % [bubble.frame, last])
	p._update_shield_bubble(DT)
	assert(sv.visible and sv.is_closing(), "kare güncellemesi kapanışı kesmez")
	sv._on_bubble_animation_finished()
	assert(not sv.visible and not sv.is_closing(), "animasyon bitince gizlenir")
	_cleanup()


func test_off_hides_regen_bubble() -> void:
	var p: Node = _make_player()
	p.item_shield_hp = 100.0
	p._shield_regenerating = true
	p._update_shield_bubble(DT)
	assert(not p._bubble_active and not p.shield_visual.visible, "kapalıyken yenilenme baloncuğu yok")
	_cleanup()


func test_regen_bubble_only_after_low_shield_until_full() -> void:
	var p: Node = _make_player()
	p.mana_shield_on = true
	p.item_shield_max = 100.0
	p.item_shield_hp = 80.0
	p._mana_show_timer = 0.0
	p._shield_regenerating = true
	p._update_shield_bubble(DT)
	assert(not p._bubble_active, "%80 kalkanda küçük dolum baloncuk açmaz")
	p.item_shield_hp = 40.0
	p._update_shield_bubble(DT)
	assert(p._bubble_active, "%50 altına inince dolum baloncuğu açılır")
	p._shield_regenerating = false
	p._update_shield_bubble(DT)
	assert(not p._bubble_active, "hasarda dolum durunca baloncuk kapanır")
	p.item_shield_hp = 70.0
	p._shield_regenerating = true
	p._update_shield_bubble(DT)
	assert(p._bubble_active, "dolmadan devam eden dolumda (%70) yine açılır")
	p.item_shield_hp = 100.0
	p._shield_regenerating = false
	p._update_shield_bubble(DT)
	p.item_shield_hp = 90.0
	p._shield_regenerating = true
	p._update_shield_bubble(DT)
	assert(not p._bubble_active, "dolduktan sonra %90'dan dolum baloncuk açmaz")
	_cleanup()


func test_input_action_toggles() -> void:
	var p: Node = _make_player()
	Input.action_press("mana_shield")
	p._physics_process(DT)
	assert(p.mana_shield_on, "tuş kalkanı açmalı")
	_cleanup()


func test_remote_puppet_plays_same_transition() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var r: Node = RemoteScene.instantiate()
	add_child(r)
	_spawned.append(r)
	r.item_shield_max = 500.0
	r.item_shield_hp = 500.0
	assert(ShieldBubbleHit.radius_of(r) == 0.0, "kuklada varsayılan kapalı")
	var sv: Node = r.shield_visual
	var bubble: AnimatedSprite2D = sv.get_node("BubbleSprite")
	r._apply_mana_shield_state(true)
	assert(sv.visible and bubble.animation == &"grow" and ShieldBubbleHit.radius_of(r) > 0.0)
	r._apply_mana_shield_state(false)
	assert(sv.is_closing() and bubble.get_playing_speed() < 0.0)
	r._synced_bubble_visible = false
	r._apply_bubble_visibility()
	assert(sv.visible, "eşitlenen 'görünmüyor' kapanış animasyonunu kesmez")
	sv._on_bubble_animation_finished()
	assert(not sv.visible)
	_cleanup()
