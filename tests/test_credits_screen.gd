extends Node


const Data := preload("res://scripts/credits_data.gd")
const Screen: GDScript = preload("res://scripts/credits_screen.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const L := preload("res://scripts/localization.gd")


func _names() -> String:
	var out: String = ""
	for sec: Dictionary in Data.SECTIONS:
		for row: Dictionary in sec["rows"]:
			out += str(row) + "\n"
	return out


func _labels(n: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for l: Node in n.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out


func test_every_key_has_a_text() -> void:
	for sec: Dictionary in Data.SECTIONS:
		assert(Screen.SECTION_TITLES.has(sec["id"]), "bölüm başlığı yok: %s" % sec["id"])
		for row: Dictionary in sec["rows"]:
			assert(str(row["who"]) != "")
			assert(not row.has("what") or Screen.WHAT.has(row["what"]), "açıklama yok: %s" % row["who"])


func test_music_tracks_in_the_game_are_credited() -> void:
	var tracks := {"map_select_music_a_mission.mp3": "A Mission", "menu_music_for_originz.mp3": "For Originz", "map_music_ibn_al_noor.mp3": "Ibn Al-Noor",
		"boss_music_in_a_heartbeat.mp3": "In a Heartbeat", "low_hp_music_mechanolith.ogg": "Mechanolith", "boss_music_tikopia.mp3": "Tikopia",
		"boss_music_haunted_woods.wav": "Haunted Woods"}
	var names: String = _names()
	for f: String in ResourceLoader.list_directory("res://assets/audio"):
		if f.contains("music"):
			assert(tracks.has(f), "yeni müzik: credits_data.gd'ye sahibini ekle: %s" % f)
			assert(names.contains(tracks[f]), "müzik listede yok: %s" % f)


func test_desktop_and_phone_show_all_names_and_the_mail() -> void:
	for phone: bool in [false, true]:
		MobileUIScript.enabled = phone
		var s: Control = Screen.new()
		add_child(s)
		await get_tree().process_frame
		await get_tree().process_frame
		var all: String = "\n".join(_labels(s))
		var bar: VScrollBar = (s.get("_scroll") as ScrollContainer).get_v_scroll_bar()
		var scrolls: bool = bar.max_value > bar.page
		s.queue_free()
		MobileUIScript.enabled = false
		await get_tree().process_frame
		assert(all.contains("potpourri.support@gmail.com"), "iletişim adresi görünmeli")
		assert(scrolls, "liste kaydırılmalı")
		for sec: Dictionary in Data.SECTIONS:
			for row: Dictionary in sec["rows"]:
				var who: String = str(row["who"])
				assert(all.contains(tr(str(Screen.WHO.get(who, who)))), "ad ekranda yok: %s" % who)


func test_main_menu_opens_and_closes_credits() -> void:
	var mm: Control = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	add_child(mm)
	await get_tree().process_frame
	(mm.get("_credits_btn") as Button).pressed.emit()
	await get_tree().process_frame
	var scr: Control = mm.get("_credits_screen")
	var opened: bool = is_instance_valid(scr)
	var hidden: bool = not (mm.get_node("MenuPanel") as Control).visible
	mm.call("_on_settings_pressed")
	var single: bool = mm.get("_settings_screen") == null
	scr.call("close")
	await get_tree().process_frame
	var back: bool = (mm.get_node("MenuPanel") as Control).visible and mm.get("_credits_screen") == null
	mm.queue_free()
	await get_tree().process_frame
	assert(opened and hidden, "ekran açılmalı, menü gizlenmeli")
	assert(single, "üst üste iki ekran açılmamalı")
	assert(back, "kapanınca menü geri gelmeli")


func test_all_texts_are_translated() -> void:
	var keep: String = L.current()
	var texts: Array = [Screen.TITLE, Screen.THANKS, Screen.EDITED, Screen.ASK_TITLE, Screen.ASK, Screen.COPY, Screen.COPIED]
	texts.append_array(Screen.SECTION_TITLES.values())
	texts.append_array(Screen.WHO.values())
	texts.append_array(Screen.WHAT.values())
	var missing: Array[String] = []
	for code: String in L.codes():
		if code == L.SOURCE:
			continue
		var po: Translation = load(L.PO_DIR + code + ".po")
		for t: String in texts:
			if str(po.get_message(t)) == "":
				missing.append(code + ": " + t)
	L.apply(keep)
	assert(missing.is_empty(), "çeviri eksik: %s" % ", ".join(missing))
