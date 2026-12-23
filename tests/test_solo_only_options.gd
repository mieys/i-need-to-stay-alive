extends Node

## Cila planı 2026-12-22 madde 6: tek oyunculuda işe yaramayan seçenekler (Kalkan Bağı, Oakley "Kadim Diriliş").

const SS := preload("res://scripts/spiritual_skills.gd")
const MP := preload("res://scripts/meta_progress.gd")
const LastLoadout := preload("res://scripts/last_loadout.gd")
const Desk := preload("res://scripts/lobby_select_desktop.gd")
const Picker := preload("res://scripts/spiritual_picker.gd")
const SkillEvolutions := preload("res://scripts/skill_evolutions.gd")
const PlayerScene := preload("res://scenes/player.tscn")
const LevelUpScene := preload("res://scenes/level_up_screen.tscn")
const OAKLEY := 2
const REASON := "Yalnız çok oyunculuda çalışır."


func _cleanup() -> void:
	MP.set_unlock_all(false)
	SS.parked_id = ""
	GameManager.selected_spiritual = ""
	NetworkManager.is_multiplayer_active = false
	NetworkManager.is_host = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LastLoadout.PATH))


func _saved_spirit() -> String:
	var c := ConfigFile.new()
	c.load(LastLoadout.PATH)
	return str(c.get_value("last", "spirit", ""))


func _write_saved(spirit: String) -> void:
	var c := ConfigFile.new()
	c.set_value("last", "spirit", spirit)
	c.save(LastLoadout.PATH)


func _desk(solo: bool) -> Control:
	var d: Control = Desk.new()
	d.set("solo", solo)
	add_child(d)
	d.call("build")
	d.call("_set_tab", "spirit")
	return d


func _kalkan_button(d: Control) -> Button:
	var i: int = SS.ORDER.find(SS.KALKAN_BAGI)
	return (d.get("_tab_grid") as Control).get_child(i) as Button


func test_solo_tile_is_dim_and_cannot_be_picked() -> void:
	_cleanup()
	MP.set_unlock_all(true)
	GameManager.selected_spiritual = SS.TANK
	var d := _desk(true)
	await get_tree().process_frame
	var b := _kalkan_button(d)
	assert(b.tooltip_text.contains(REASON), "ipucu nedeni yazar: %s" % b.tooltip_text)
	b.pressed.emit()
	assert(GameManager.selected_spiritual == SS.TANK, "seçilemez: %s" % GameManager.selected_spiritual)
	assert((d.get("_detail_desc") as Label).text.begins_with(REASON), "açıklamada neden yazar")
	d.queue_free()
	_cleanup()


func test_online_tile_is_pickable() -> void:
	_cleanup()
	MP.set_unlock_all(true)
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = true
	GameManager.selected_spiritual = SS.TANK
	var d := _desk(false)
	await get_tree().process_frame
	var b := _kalkan_button(d)
	assert(not b.tooltip_text.contains(REASON), "çok oyunculuda neden yazmaz")
	b.pressed.emit()
	assert(GameManager.selected_spiritual == SS.KALKAN_BAGI, "çok oyunculuda seçilir")
	d.queue_free()
	_cleanup()


func test_quick_start_falls_back_but_keeps_the_saved_choice() -> void:
	_cleanup()
	MP.set_unlock_all(true)
	_write_saved(SS.KALKAN_BAGI)
	LastLoadout.apply(LastLoadout.load_valid())
	assert(GameManager.selected_spiritual == SS.DEFAULT_ID, "tek oyunculu koşu varsayılana düşer: %s" % GameManager.selected_spiritual)
	LastLoadout.save()
	assert(_saved_spirit() == SS.KALKAN_BAGI, "kayıtlı tercih ezilmez: %s" % _saved_spirit())
	_cleanup()


func test_solo_select_screen_keeps_the_choice_and_online_brings_it_back() -> void:
	_cleanup()
	MP.set_unlock_all(true)
	GameManager.selected_spiritual = SS.KALKAN_BAGI
	var solo := _desk(true)
	await get_tree().process_frame
	assert(GameManager.selected_spiritual == SS.DEFAULT_ID, "tek oyunculuda varsayılan")
	LastLoadout.save()
	assert(_saved_spirit() == SS.KALKAN_BAGI, "kayda varsayılan yazılmaz: %s" % _saved_spirit())
	solo.queue_free()
	await get_tree().process_frame
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = true
	var online := _desk(false)
	await get_tree().process_frame
	assert(GameManager.selected_spiritual == SS.KALKAN_BAGI, "çok oyunculuda geri gelir: %s" % GameManager.selected_spiritual)
	online.queue_free()
	_cleanup()


func test_fresh_session_keeps_the_saved_choice() -> void:
	_cleanup()
	MP.set_unlock_all(true)
	_write_saved(SS.KALKAN_BAGI)
	var solo := _desk(true)
	await get_tree().process_frame
	assert(GameManager.selected_spiritual == SS.DEFAULT_ID, "tek oyunculuda varsayılan")
	LastLoadout.save()
	assert(_saved_spirit() == SS.KALKAN_BAGI, "yeni oturumda da kayıt korunur: %s" % _saved_spirit())
	solo.queue_free()
	_cleanup()


func test_picking_another_spirit_in_solo_replaces_the_saved_choice() -> void:
	_cleanup()
	MP.set_unlock_all(true)
	GameManager.selected_spiritual = SS.KALKAN_BAGI
	var d := _desk(true)
	await get_tree().process_frame
	((d.get("_tab_grid") as Control).get_child(SS.ORDER.find(SS.PARA)) as Button).pressed.emit()
	LastLoadout.save()
	assert(_saved_spirit() == SS.PARA, "bilerek seçilen kaydedilir: %s" % _saved_spirit())
	d.queue_free()
	_cleanup()


func test_picker_blocks_kalkan_bagi_in_solo() -> void:
	_cleanup()
	MP.set_unlock_all(true)
	GameManager.selected_spiritual = SS.KALKAN_BAGI
	var p: PanelContainer = Picker.new()
	add_child(p)
	p.setup(3)
	assert(GameManager.selected_spiritual == SS.DEFAULT_ID, "picker varsayılana düşer")
	var b: TextureButton = (p.get("_buttons") as Dictionary)[SS.KALKAN_BAGI]
	assert(b.tooltip_text.contains(REASON), "picker ipucu: %s" % b.tooltip_text)
	b.pressed.emit()
	assert(GameManager.selected_spiritual == SS.DEFAULT_ID, "picker seçtirmez")
	p.queue_free()
	_cleanup()


func _ids(list: Array) -> Array:
	return list.map(func(e: Dictionary) -> String: return str(e["id"]))


func test_solo_pool_drops_the_ally_only_evolution() -> void:
	var owned := {"oakley_r1": true, "oakley_r2": true}
	assert(_ids(SkillEvolutions.available(OAKLEY, owned, 30)).has("oakley_rf"), "çok oyunculuda havuzda")
	assert(not _ids(SkillEvolutions.available(OAKLEY, owned, 30, true)).has("oakley_rf"), "tek oyunculuda havuzda yok")
	assert(str(SkillEvolutions.next_in_slot(OAKLEY, "skill3", owned, 30).get("id", "")) == "oakley_rf", "puanla yükseltme (MP)")
	assert(SkillEvolutions.next_in_slot(OAKLEY, "skill3", owned, 30, true).is_empty(), "puanla yükseltme (solo) boş")
	assert(int(SkillEvolutions.next_in_slot(OAKLEY, "skill3", {}, 30, true)["count"]) == 2, "solo'da R 2 evrimlik")
	for i in 40:
		assert(not _ids(SkillEvolutions.roll_offer(OAKLEY, owned, 30, 3, true)).has("oakley_rf"), "kart teklifi solo")


func test_solo_player_and_cards_never_offer_it() -> void:
	_cleanup()
	var was_char: int = GameManager.selected_char_id
	var was_level: int = GameManager.team_level
	GameManager.selected_char_id = OAKLEY
	GameManager.team_level = 30
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	await get_tree().process_frame
	p.skill_evolutions = {"oakley_r1": true, "oakley_r2": true}
	assert(p.next_evolution("skill3").is_empty(), "oyuncu puanla alamaz")
	assert(p.get_evolution_progress("skill3") == Vector2i(2, 2), "R ilerlemesi 2/2: %s" % str(p.get_evolution_progress("skill3")))
	NetworkManager.is_multiplayer_active = true
	assert(str(p.next_evolution("skill3").get("id", "")) == "oakley_rf", "çok oyunculuda alır")
	assert(p.get_evolution_progress("skill3") == Vector2i(2, 3), "çok oyunculuda 2/3")
	NetworkManager.is_multiplayer_active = false
	var s: CanvasLayer = LevelUpScene.instantiate()
	s.set("screen_level", 30)
	s.set("force_evolution", true)
	add_child(s)
	await get_tree().process_frame
	for i in 30:
		assert(not _ids(s.get("_evo_offers")).has("oakley_rf"), "ilk kartlar")
		s.call("_reroll_evolution_offers")
		assert(not _ids(s.get("_evo_offers")).has("oakley_rf"), "yenilenen kartlar")
	for id: String in _ids(SkillEvolutions.available(OAKLEY, p.skill_evolutions, 30, true)):
		p.skill_evolutions[id] = true
	p.skill_evolutions["oakley_qf"] = true
	p.skill_evolutions["oakley_ef"] = true
	assert(not s.call("_evo_reroll_possible"), "kalan tek şey Kadim Diriliş ise yenilenecek kart yok")
	assert((s.call("_roll_evolution_offers") as Array).is_empty(), "boş teklif: kart ekranı normal kartlara döner")
	s.queue_free()
	p.queue_free()
	get_tree().paused = false
	GameManager.selected_char_id = was_char
	GameManager.team_level = was_level
	_cleanup()


func test_phone_tile_uses_the_locked_look_in_solo() -> void:
	_cleanup()
	MP.set_unlock_all(true)
	var mobile: GDScript = load("res://scripts/mobile_ui.gd")
	var was: bool = mobile.get("enabled")
	mobile.set("enabled", true)
	GameManager.selected_spiritual = SS.TANK
	var d := _desk(true)
	await get_tree().process_frame
	var b := _kalkan_button(d)
	var other := (d.get("_tab_grid") as Control).get_child(SS.ORDER.find(SS.CAN)) as Button
	assert(b.tooltip_text.contains(REASON), "telefonda ipucu: %s" % b.tooltip_text)
	assert(b.get_child_count() == other.get_child_count() + 1, "kilit işareti eklenir")
	b.pressed.emit()
	assert(GameManager.selected_spiritual == SS.TANK, "telefonda seçilemez")
	assert((d.get("_detail_desc") as Label).text.begins_with(REASON), "telefonda neden yazar")
	d.queue_free()
	mobile.set("enabled", was)
	load("res://scripts/fire_menu_kit.gd").use_phone_palette(was)
	_cleanup()
