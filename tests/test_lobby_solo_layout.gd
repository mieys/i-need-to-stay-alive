extends Node

## 2026-11-10 oyuncu bildirimi (ekran görüntülü): tek oyunculu lobide sol sütun kutuları üst üste biniyordu -> tek VBox ("SoloStack").
## Madde 606: HARİTA kutusu kalktı (harita OYUNU BAŞLAT'tan sonra dünya haritasında seçilir): SoloStack = oyuncu kartı + kayıt kutusu,
## OYUNU BAŞLAT dünya haritasını açar, GERİ kapatır.

const LobbyDesktopScript := preload("res://scripts/lobby_select_desktop.gd")
const MetaProgressScript := preload("res://scripts/meta_progress.gd")


## Ekran açılırken karakter önizleme iş parçacığı tüm karakter kareleri dosyalarını yüklüyor (`_warm_previews`); test bitmeden süreç
## kapanırsa yarım yükleme "Parse Error" gürültüsü basıp testi sahte başarısız gösteriyordu -> yükleme bitene kadar beklenir.
func _wait_previews_warm() -> void:
	for i in 900:
		var all_cached := true
		for id in Characters.DEFS.keys():
			var p: String = str(Characters.get_def(int(id)).get("frames", ""))
			if p != "" and not ResourceLoader.has_cached(p):
				all_cached = false
		if all_cached:
			break
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame


func test_solo_stack_and_world_map_on_start() -> void:
	var old_map: String = GameManager.selected_map
	GameManager.selected_map = "col_ada" ## madde 937: seçilebilir yalnız ada + çöl yarımadası
	MetaProgressScript.set_unlock_all(true) ## madde 1068: haritalar sırayla açılır; çöl kilitliyken harita ekranı onu seçemez
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	await _wait_previews_warm()
	var desk: Control = scene.get("_desk")
	var stack: Control = desk.find_child("SoloStack", true, false)
	assert(stack != null and stack.get_child_count() == 2, "sol sütun SoloStack: oyuncu kartı + kayıt kutusu (HARİTA kutusu yok)")
	var players: Control = stack.get_child(0)
	var records: Control = stack.get_child(1)
	assert(players.get_global_rect().end.y <= records.get_global_rect().position.y + 0.5, "oyuncu kartı kayıt kutusuna binmiyor")
	assert(records.get_global_rect().end.y <= LobbyDesktopScript.LEFT.end.y + 0.5, "kayıt kutusu ekranın altını geçmiyor")
	var cs: ScrollContainer = desk.get("_char_scroll")
	var grid: GridContainer = cs.get_child(0).get_child(0)
	var row_h: float = (grid.get_child(0) as Control).size.y
	assert(cs.size.y >= 3.0 * row_h + 2.0 * LobbyDesktopScript.CARD_GAP.y, "karakter ızgarası 3 satır gösteriyor")
	var mid_box: Control = cs
	while mid_box.get_parent() != desk and mid_box.get_parent() != null:
		mid_box = mid_box.get_parent()
	assert(mid_box.get_global_rect().end.y <= LobbyDesktopScript.MID.end.y + 0.5, "orta panel ekranın altını geçmiyor")
	## OYUNU BAŞLAT -> dünya haritası (son seçilen haritada açılır), GERİ kapatır, harita değişmez
	scene.call("_on_start_pressed")
	await get_tree().process_frame
	var wm: Control = scene.get("_world_map")
	assert(wm != null and wm.is_inside_tree(), "OYUNU BAŞLAT dünya haritasını açar")
	assert(wm.call("get_pick") == "col_ada")
	wm.emit_signal("cancelled")
	await get_tree().process_frame
	assert(scene.get("_world_map") == null, "GERİ dünya haritasını kapatır")
	assert(GameManager.selected_map == "col_ada")
	GameManager.selected_map = old_map
	MetaProgressScript.set_unlock_all(false)
	scene.queue_free()
	await get_tree().process_frame


func test_room_status_never_hidden_under_player_list() -> void:
	var loc: GDScript = load("res://scripts/localization.gd")
	var old_lang: String = loc.call("current")
	var old_players: Dictionary = NetworkManager.lobby_players
	var old_code: String = NetworkManager.room_code
	var mode: GDScript = load("res://scripts/pvp/game_mode.gd")
	var old_mode: String = mode.get("room_mode")
	var old_active: bool = NetworkManager.is_multiplayer_active
	NetworkManager.lobby_players = {
		1: {"name": "Host", "char_id": 1, "weapon": "dagger", "spirit": "", "is_host": true, "is_ready": true},
		7: {"name": "Ali", "char_id": 4, "weapon": "dagger", "spirit": "", "is_host": false, "is_ready": false},
	}
	NetworkManager.room_code = "192.168.100.105:7791"
	NetworkManager.is_multiplayer_active = true
	mode.call("set_room_mode", "pvp")
	for code: String in loc.call("codes"):
		loc.call("apply", code)
		var desk: Control = LobbyDesktopScript.new()
		add_child(desk)
		desk.call("build")
		desk.call("refresh")
		desk.call("set_status", "Yeniden başlatma onaylandı: karakterini yeniden seç ve hazır ol, host oyunu başlatsın.")
		for i in 4:
			await get_tree().process_frame
		var column: Control = desk.find_child("LeftColumn", true, false)
		var room: Control = column.get_child(0)
		var list: Control = column.get_child(1)
		var chat: Control = column.get_child(2)
		var status: Label = desk.get("_status")
		assert((desk.get("_chips") as Control).get_child_count() == 4, "%s: şifre + ağ + oyuncu + mod çipleri" % code)
		assert(status.get_visible_line_count() == status.get_line_count(), "%s: durum yazısının tüm satırları görünür" % code)
		assert(status.get_global_rect().end.y <= room.get_global_rect().end.y, "%s: durum yazısı oda kutusunun içinde" % code)
		assert(room.get_global_rect().end.y <= list.get_global_rect().position.y, "%s: oyuncu listesi oda kutusuna binmiyor" % code)
		assert(list.get_global_rect().end.y <= chat.get_global_rect().position.y, "%s: sohbet listeye binmiyor" % code)
		assert(chat.get_global_rect().end.y <= LobbyDesktopScript.LEFT.end.y + 0.5, "%s: sohbet ekranın altını geçmiyor" % code)
		assert(column.size.x <= LobbyDesktopScript.LEFT.size.x + 0.5, "%s: sol sütun orta panele taşmıyor (%.0f)" % [code, column.size.x])
		await _wait_previews_warm()
		desk.queue_free()
		await get_tree().process_frame
	loc.call("apply", old_lang)
	NetworkManager.lobby_players = old_players
	NetworkManager.room_code = old_code
	NetworkManager.is_multiplayer_active = old_active
	mode.call("set_room_mode", old_mode)
