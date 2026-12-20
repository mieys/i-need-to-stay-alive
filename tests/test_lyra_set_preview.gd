extends Node

## Karakter seçiminde Lyra'nın (Büyücü Kız) Q satırına tıklayınca E / R satırları öbür seti gösterir (Set 1/2 <-> Set 2/2):
## o setin adı + ikonu + kısa açıklaması + bekleme süresi. Metinler mevcut "BAŞLIK:\n1) ...\n2) ..." çevirilerinden bölünür -> her dilde çalışmalı.

const L := preload("res://scripts/localization.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const MID := Rect2(488, 24, 760, 1024)
const LYRA := 4
const TEXT_W := 760.0 - 32.0 - 72.0 - 8.0 ## orta panel - dolgu - ikon kutusu - ikon aralığı (lobby_select_desktop.gd _skill_row açıklama genişliği)


## Satırın başlık etiketi: v -> (başlık | başlık satırının ilk çocuğu).
static func _title(row: Node) -> String:
	var t: Node = row.get_child(1).get_child(0)
	return (t.get_child(0) as Label).text if t is HBoxContainer else (t as Label).text


static func _labels(row: Node) -> Array:
	return row.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)


static func _click(row: Control) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	row.gui_input.emit(ev)


func test_set_parts_exist_in_every_language() -> void:
	var prev: String = L.current()
	var bad: Array = []
	var desk_script: GDScript = load("res://scripts/lobby_select_desktop.gd")
	for code in L.codes():
		L.apply(str(code))
		var d: Dictionary = Characters.get_def(LYRA)
		assert(Characters.set_count(d) == 2)
		for key: String in ["skill2", "skill3"]:
			if Characters.set_slot_name(d, key, 1) == Characters.set_slot_name(d, key, 0):
				bad.append("%s %s: Set 2 adı Set 1 ile aynı" % [code, key])
			for kind: String in ["desc", "short_desc"]:
				var text: String = str(d.get(key + "_" + kind, ""))
				for i in 2:
					var part: String = Characters.set_part(text, i)
					if part == "":
						bad.append("%s %s_%s: %d. satır bölünemedi" % [code, key, kind, i + 1])
					elif kind == "desc" and str(desk_script.call("cooldown_note", part)) == "":
						bad.append("%s %s_desc %d. satır: bekleme notu yok (%s)" % [code, key, i + 1, part.right(30)])
		## Q de bekleme süresini taşır (başlık satırında gösterilir).
		if str(desk_script.call("cooldown_note", Characters.long_desc(d, "skill"))) == "":
			bad.append("%s skill: bekleme notu yok" % code)
	L.apply(prev)
	assert(bad.is_empty(), "set metni: %s" % ", ".join(bad))


func test_set_part_and_cooldown_note_basics() -> void:
	var desk_script: GDScript = load("res://scripts/lobby_select_desktop.gd")
	var t := "TEMEL (2 setli):\n1) A: bir. (4sn bekleme)\n2) B: iki. (30sn bekleme)"
	assert(Characters.set_part(t, 0) == "A: bir. (4sn bekleme)")
	assert(Characters.set_part(t, 1) == "B: iki. (30sn bekleme)")
	assert(Characters.set_part(t, 2) == "", "olmayan satır boş")
	assert(Characters.set_part("tek satır", 0) == "", "setsiz metin boş")
	assert(desk_script.call("cooldown_note", "x (35sn bekleme)") == "35sn bekleme")
	assert(desk_script.call("cooldown_note", "x (4.5s cooldown) y") == "4.5s cooldown")
	assert(desk_script.call("cooldown_note", "x (E) y") == "", "tuş parantezi bekleme sayılmaz")
	assert(Characters.set_count(Characters.get_def(1)) == 0, "setsiz karakter")


func test_q_click_swaps_set_rows() -> void:
	MetaProgressScript.set_unlock_all(true)
	var prev: String = L.current()
	L.apply("tr")
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	add_child(scene)
	await get_tree().process_frame
	var desk: Node = scene.get("_desk")
	var skills: VBoxContainer = desk.get("_skills")
	desk.call("show_character", LYRA, false)
	await get_tree().process_frame
	await get_tree().process_frame
	var rows: Array = skills.get_children()
	assert(rows.size() == 4, "Lyra: Q E R P satırı (%d)" % rows.size())
	assert(_title(rows[1]) == "Arcane Lanet (Set 1/2)" and _title(rows[2]) == "Don Nova (Set 1/2)", "başlangıç Set 1: %s / %s" % [_title(rows[1]), _title(rows[2])])
	assert(_labels(rows[1]).has("4sn bekleme") and _labels(rows[2]).has("35sn bekleme"), "Set 1 bekleme süreleri: %s %s" % [_labels(rows[1]), _labels(rows[2])])
	assert(_labels(rows[0]).has("Set 1/2 - Tıkla"), "Q satırında set etiketi: %s" % [_labels(rows[0])])
	assert(rows[0].mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "Q satırı tıklanır görünmeli (el imleci)")
	assert(rows[1].mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "E satırı da tıklanır: önizlemede o yeteneği oynatır (madde 1305)")
	var ico1: Texture2D = _icon_tex(rows[1])
	## Q'ya tıkla -> Set 2
	_click(rows[0])
	await get_tree().process_frame
	await get_tree().process_frame
	rows = skills.get_children()
	assert(rows.size() == 4, "tıklayınca satır sayısı değişmemeli")
	assert(_title(rows[1]) == "Hortum (Set 2/2)" and _title(rows[2]) == "Meteor Patlaması (Set 2/2)", "Set 2: %s / %s" % [_title(rows[1]), _title(rows[2])])
	assert(_labels(rows[1]).has("30sn bekleme") and _labels(rows[2]).has("75sn bekleme"), "Set 2 bekleme süreleri: %s %s" % [_labels(rows[1]), _labels(rows[2])])
	assert(_labels(rows[0]).has("Set 2/2 - Tıkla"), "Q etiketi Set 2/2: %s" % [_labels(rows[0])])
	assert(_icon_tex(rows[1]) != ico1, "E ikonu Set 2'de değişmeli")
	assert(str(rows[1].tooltip_text).contains("Hortum") and not str(rows[1].tooltip_text).contains("Arcane"), "E ipucu yalnız Hortum: %s" % rows[1].tooltip_text)
	var r: Rect2 = skills.get_global_rect()
	assert(r.end.y <= MID.end.y - 16.0, "Set 2 listesi orta panele sığmıyor (alt %d, sınır %d)" % [r.end.y, MID.end.y - 16.0])
	## Tekrar tıkla -> Set 1
	_click(rows[0])
	await get_tree().process_frame
	await get_tree().process_frame
	rows = skills.get_children()
	assert(_title(rows[1]) == "Arcane Lanet (Set 1/2)", "ikinci tık Set 1'e döner: %s" % _title(rows[1]))
	## Set 2 açıkken karakter değişince / geri gelince Set 1
	_click(rows[0])
	await get_tree().process_frame
	desk.call("show_character", 1, false)
	await get_tree().process_frame
	var talon_rows: Array = skills.get_children()
	for i in range(talon_rows.size()):
		var clickable: bool = (talon_rows[i] as Control).mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND
		assert(clickable == (i < 3), "setsiz karakterde Q/E/R satırı önizleme için tıklanır, pasif tıklanmaz (satır %d)" % i)
		assert(not _labels(talon_rows[i]).has("Set 1/2 - Tıkla"), "setsiz karakterde set etiketi yok")
	desk.call("show_character", LYRA, false)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(_title(skills.get_child(1)) == "Arcane Lanet (Set 1/2)", "karakter değişince Set 1'e dönmeli")
	L.apply(prev)
	scene.queue_free()
	MetaProgressScript.set_unlock_all(false)
	await get_tree().process_frame


## Her dilde Set 2 de orta panele sığmalı (kısa metin en çok 2 satır, başlık satırı tek satır).
func test_set_rows_fit_in_every_language() -> void:
	MetaProgressScript.set_unlock_all(true)
	var prev: String = L.current()
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	add_child(scene)
	await get_tree().process_frame
	var desk: Node = scene.get("_desk")
	var skills: VBoxContainer = desk.get("_skills")
	var bad: Array = []
	for code in L.codes():
		L.apply(str(code))
		desk.call("show_character", 1, false)
		desk.call("show_character", LYRA, false)
		for pass_i in 2:
			await get_tree().process_frame
			await get_tree().process_frame
			if skills.get_global_rect().end.y > MID.end.y - 16.0:
				bad.append("%s set %d: liste taştı (%d)" % [code, pass_i + 1, skills.get_global_rect().end.y])
			for lb: Label in skills.find_children("*", "Label", true, false):
				if lb.max_lines_visible > 0 and lb.get_line_count() > lb.max_lines_visible:
					bad.append("%s set %d: '%s' kırpık" % [code, pass_i + 1, lb.text.left(24)])
			## Başlık satırı (ad + bekleme + etiket) açıklama sütunundan geniş olursa satır panelin dışına taşar.
			for row: Node in skills.get_children():
				var col: Control = row.get_child(1) as Control
				if col.size.x > TEXT_W + 0.5:
					bad.append("%s set %d: '%s' başlık satırı sütundan geniş (%d > %d)" % [code, pass_i + 1, _title(row), col.size.x, TEXT_W])
			_click(skills.get_child(0))
	L.apply(prev)
	scene.queue_free()
	MetaProgressScript.set_unlock_all(false)
	await get_tree().process_frame
	assert(bad.is_empty(), "set satırları: %s" % ", ".join(bad))


## Satırdaki ikon dokusu (holder -> çerçeve -> ... ilk TextureRect).
static func _icon_tex(row: Node) -> Texture2D:
	for n in row.get_child(0).find_children("*", "TextureRect", true, false):
		var t: Texture2D = (n as TextureRect).texture
		if t != null and t.get_width() >= 32:
			return t
	return null
