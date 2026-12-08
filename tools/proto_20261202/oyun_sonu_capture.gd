extends SceneTree

## Oyun sonu ekranı iki sayfa (madde 918) yakalaması: ÖZET sayım ortası (seviye atlama) + sonu, İSTATİSTİKLER. Geçici kayıt.
## main.gd _show_death_overlay penceresinin aynısı (satıcı kiti + madalyon + sekmeler + pano). Gizli masaüstünde:
##   powershell -ExecutionPolicy Bypass -File tools/proto_20261202/oyun_sonu_run.ps1   (çıktı tools/proto_20261202/oyun_sonu/)

var _dir: String = OS.get_environment("SHOP_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _run() -> void:
	await process_frame
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	var MU: GDScript = load("res://scripts/meta_upgrades.gd")
	var BL: GDScript = load("res://scripts/balance_log.gd")
	var Kit: GDScript = load("res://scripts/shop_dark_kit.gd")
	var Board: GDScript = load("res://scripts/game_over_board.gd")
	var tmp: String = _dir.path_join("_meta_go.cfg")
	var after: int = int(MU.xp_for_level(7)) + 180
	var gained: int = 760
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 340)
	cfg.set_value("meta", "total_earned", 9000)
	cfg.set_value("meta", "mastery_xp", after)
	cfg.save(tmp)
	MP.set_path_override(tmp)
	MU.buy("c1")
	BL.reset()
	var gm: Node = root.get_node("GameManager")
	gm.set("selected_pet", "kopek")
	var keys: Array = (load("res://scripts/items.gd") as GDScript).get("DEFS").keys()
	gm.set("owned_items", [{"key": keys[0]}, {"key": keys[0]}, {"key": keys[3]}, {"key": keys[7]}, {"key": keys[12]}, {"key": keys[15]}, {"key": keys[20]}])
	gm.set("owned_weapons", [{"key": "yay", "level": 1, "enchant": {"ups": [1, 2]}}, {"key": "tabanca", "level": 1}])
	gm.set("selected_char_id", 36)
	for i in 40:
		BL.on_hit("w:yay", 310.0, i % 5 == 0)
		BL.on_hit("w:tabanca", 140.0, false)
		BL.on_hit("s:talon_dash", 120.0, false)
		BL.on_hit("s:matthew_kopek", 45.0, false)

	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.13, 0.11)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var kit = Kit.new(Kit.PAL_SLATE)
	var window := PanelContainer.new()
	window.theme = kit.theme()
	var st = kit.sb(kit.c("panel"), kit.c("line_hi"), 3, 8)
	st.content_margin_left = 40
	st.content_margin_right = 40
	st.content_margin_top = 64
	st.content_margin_bottom = 28
	window.add_theme_stylebox_override("panel", st)
	window.position = Vector2(360, 70)
	layer.add_child(window)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	window.add_child(box)
	var med: Control = Board.Medallion.new()
	med.lift = 60.0
	box.add_child(med)
	var title := Label.new()
	title.text = "OYUN BİTTİ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", kit.c("bad"))
	box.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	box.add_child(tabs)
	var tab_btns: Array = []
	for t: String in ["Özet", "Skor Tablosu", "Hasar", "Donanım"]:
		var tb := Button.new()
		tb.text = t
		tb.custom_minimum_size = Vector2(300, 56)
		tb.add_theme_font_size_override("font_size", 32)
		tabs.add_child(tb)
		tab_btns.append(tb)
	var style_tabs := func(cur: int) -> void:
		for i in tab_btns.size():
			kit.btn_style(tab_btns[i], "primary" if i == cur else "ghost")
	style_tabs.call(0)
	var board: Control = Board.new()
	box.add_child(board)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for t: String in ["Yeniden Başla", "Ana Menüye Dön"]:
		var b := Button.new()
		b.text = t
		b.custom_minimum_size = Vector2(380, 64)
		row.add_child(b)
		kit.btn_style(b, "primary" if t == "Yeniden Başla" else "ghost")
	var rec_keys: Array = (load("res://scripts/run_records.gd") as GDScript).get("RECORD_LABELS").keys()
	var MR: GDScript = load("res://scripts/match_report.gd")
	BL._taken = {"goblin": 2100.0, "elit_ork": 1400.0, "iskelet:ok": 900.0, "slime": 400.0}
	BL._downs = [[300.0, 3]]
	BL._gold_kill = [800, 2400]
	BL.on_gain("s:talon_dash", 0.0, 900.0)
	BL.on_util("s:talon_spin", "stun", 85.0)
	var mira: Dictionary = MR.sanitize({"char": 10, "spirit": "", "pet": "kelebek", "dealt": 18800.0, "taken": 5200.0, "kills": 1341,
			"heal": 6400.0, "shield": 2300.0, "prevented": 800.0, "hits": 2900, "crits": 610, "downs": 2, "gold": 3100, "cc": 240,
			"weapons": [["tabanca", 9600.0, 1400, 300, 3], ["yay", 4200.0, 800, 120, 1]],
			"gear_w": [["tabanca", 3], ["yay", 1]],
			"skills": [["q", 3000.0, 6400.0, 0.0, 12.0, [["stun", 120.0]]], ["e", 1200.0, 0.0, 2300.0, 5.0, []], ["p", 800.0, 0.0, 0.0, 0.0, []]],
			"items": [[keys[1], 2], [keys[4], 1], [keys[9], 1]], "taken_by": [["ork", 2600.0], ["goblin", 1900.0]],
			"stats": [["ap", "58"], ["atk", "+%140"], ["hp", "620"]]})
	var team := {1: {"name": "Sen", "dealt": 21400.0, "taken": 3100.0, "kills": 1500},
			7: {"name": "Mira", "dealt": 18800.0, "taken": 5200.0, "kills": 1341}}
	board.set_summary({"time": 1384.0, "tier": 6, "kills": 2841, "layer": 0, "level": 31},
			{"shards": 86, "mastery": gained, "records": [rec_keys[0]], "achievements": []})
	board.set_team(team, {1: 36, 7: 10}, 1, {7: mira})
	await process_frame
	window.scale = Vector2.ONE * minf(1.0, 1040.0 / maxf(window.size.y, 1.0))
	window.position.x = roundf((1920.0 - window.size.x * window.scale.x) * 0.5)
	print("WINDOW ", window.size, " scale ", window.scale.x)
	await _wait(4.0)
	await _shot("1_ozet")
	var names := ["1_ozet", "2_skor", "3_hasar", "4_donanim"]
	for pg in [1, 2, 3]:
		board.call("set_page", pg)
		style_tabs.call(pg)
		await _wait(0.3)
		await _shot(names[pg])
	board.call("_on_chip", 7)
	await _wait(0.3)
	await _shot("4_donanim_mira")
	## Tek oyunculu: skor tablosu (ayrıntı kartları) + özet öne çıkanlar
	board.set_team({1: team[1]}, {1: 36}, 1, {})
	board.call("set_page", 1)
	style_tabs.call(1)
	await _wait(0.3)
	await _shot("5_tek_skor")
	board.call("set_page", 0)
	style_tabs.call(0)
	await _wait(0.3)
	await _shot("5_tek_ozet")
	MP.set_path_override("")
	quit()
