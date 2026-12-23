extends Node

## Kullanıcı isteği (2026-10-05): zafer penceresi + koşu özeti + rekor/başarım ekranı arayüzü (başsız: düğüm ağacı, metinler, düğmeler).
## Görsel yerleşim ayrıca pencereli bir çalıştırmayla bakılır; burada yapı ve davranış doğrulanır.

const VictoryOverlayScript: GDScript = preload("res://scripts/victory_overlay.gd")
const RecordsScreenScript: GDScript = preload("res://scripts/records_screen.gd")
const RunSummaryUIScript: GDScript = preload("res://scripts/run_summary_ui.gd")
const RunRecordsScript: GDScript = preload("res://scripts/run_records.gd")
const AchievementsScript: GDScript = preload("res://scripts/achievements.gd")

const SUMMARY := {"time": 1520.0, "tier": 10, "kills": 842, "layer": 0, "victory": true, "solo": true, "char_id": 3}

var _continue_count: int = 0
var _menu_count: int = 0
var _tmp: String = ""


func _on_continue() -> void:
	_continue_count += 1


func _on_menu() -> void:
	_menu_count += 1


func _overlay(is_host: bool, solo: bool) -> CanvasLayer:
	var ov := CanvasLayer.new()
	ov.set_script(VictoryOverlayScript)
	ov.call("setup", SUMMARY, is_host, solo)
	ov.connect("continue_pressed", _on_continue)
	ov.connect("menu_pressed", _on_menu)
	add_child(ov)
	return ov


func _labels(root: Node) -> Array[String]:
	var out: Array[String] = []
	for n in root.find_children("*", "Label", true, false):
		out.append((n as Label).text)
	return out


func _has_text(root: Node, needle: String) -> bool:
	for t in _labels(root):
		if t.contains(needle):
			return true
	return false


func test_format_time() -> void:
	assert(RunSummaryUIScript.format_time(0.0) == "00:00")
	assert(RunSummaryUIScript.format_time(65.0) == "01:05")
	assert(RunSummaryUIScript.format_time(1520.0) == "25:20")
	assert(RunSummaryUIScript.format_time(3725.0) == "1:02:05", "saat dilimi: %s" % RunSummaryUIScript.format_time(3725.0))
	assert(RunSummaryUIScript.format_time(-4.0) == "00:00", "negatif süre sıfıra kısılmalı")


func test_host_sees_continue_and_menu_buttons_and_they_emit() -> void:
	_continue_count = 0
	_menu_count = 0
	var ov: CanvasLayer = _overlay(true, true)
	var cont: Button = ov.get_node_or_null("Window/VBox/ButtonRow/ContinueButton")
	var menu: Button = ov.get_node_or_null("Window/VBox/ButtonRow/BackToMenuButton")
	assert(cont != null and menu != null, "host: Sonsuza Devam Et + Ana Menü düğmeleri")
	assert(ov.get_node_or_null("Window/VBox/ButtonRow/WaitLabel") == null, "host'ta 'bekleniyor' yazısı olmamalı")
	assert(cont.text == "Sonsuza Devam Et")
	cont.pressed.emit()
	assert(_continue_count == 1, "devam sinyali")
	assert(cont.disabled, "çift basılmasın: düğme kilitlenmeli")
	ov.call("unlock_continue")
	assert(not cont.disabled, "sonsuz mod başlayamadıysa düğme tekrar açılmalı")
	menu.pressed.emit()
	assert(_menu_count == 1, "menü sinyali")
	ov.free()


func test_client_has_no_continue_button_only_waiting_text_and_menu() -> void:
	var ov: CanvasLayer = _overlay(false, false)
	assert(ov.get_node_or_null("Window/VBox/ButtonRow/ContinueButton") == null, "istemcide devam düğmesi olmamalı (karar host'ta)")
	assert(ov.get_node_or_null("Window/VBox/ButtonRow/WaitLabel") != null, "'host karar veriyor' yazısı")
	assert(ov.get_node_or_null("Window/VBox/ButtonRow/BackToMenuButton") != null, "istemci de menüye dönebilmeli")
	assert(_has_text(ov, "yendiniz"), "çok oyunculu metin çoğul")
	ov.free()


func test_solo_text_and_board() -> void:
	var ov: CanvasLayer = _overlay(true, true)
	assert(_has_text(ov, "ZAFER!") and _has_text(ov, "yendin "), "tek oyunculu metin tekil")
	assert(_has_text(ov, "SONSUZ MOD"), "sonsuz modun ne olduğu anlatılmalı")
	assert(ov.get_node_or_null("Window/VBox/StatsBox/Board") != null, "ölüm ekranıyla aynı skor tablosu")
	assert(ov.get_node_or_null("Window/VBox/StatsBox/BoardTabs/ScoreTab") != null)
	assert(ov.get_node("Window/VBox/Medallion").get("glyph") == "crown", "zafer madalyonu taç")
	ov.free()


func test_tabs_switch_board_page() -> void:
	var ov: CanvasLayer = _overlay(true, false)
	var board: Control = ov.get_node("Window/VBox/StatsBox/Board")
	(ov.get_node("Window/VBox/StatsBox/BoardTabs/DamageTab") as Button).pressed.emit()
	assert(int(board.get("page")) == 2, "Hasar sekmesi")
	(ov.get_node("Window/VBox/StatsBox/BoardTabs/SummaryTab") as Button).pressed.emit()
	assert(int(board.get("page")) == 0, "Özet sekmesi")
	ov.free()


func test_stats_and_results_reach_the_board() -> void:
	var ov: CanvasLayer = _overlay(true, false)
	ov.call("refresh_stats", {
		1: {"name": "Ayşe", "dealt": 500.0, "taken": 10.0, "kills": 20},
		2: {"name": "Bora", "dealt": 9000.0, "taken": 70.0, "kills": 333},
	}, {}, 1)
	var board: Control = ov.get_node("Window/VBox/StatsBox/Board")
	var team: Array = board.get("_team")
	assert(team.size() == 2 and str(team[0]["name"]) == "Bora", "en çok hasar veren üstte: %s" % str(team))
	ov.call("set_results", {"records": ["victory_time"], "achievements": ["victory"], "mastery": 0})
	assert(int((board.get("_summary") as Dictionary).get("kills", 0)) == 842, "özet tabloya geçmeli")
	assert((board.get("_results") as Dictionary).get("records", []) == ["victory_time"])
	ov.free()


func test_victory_window_fits_the_screen() -> void:
	var ov: CanvasLayer = _overlay(true, false)
	var stats := {}
	for i in range(5):
		stats[i + 1] = {"name": "Oyuncu %d" % (i + 1), "dealt": 1000.0 * (i + 1), "taken": 10.0, "kills": 100}
	ov.call("refresh_stats", stats, {}, 1)
	ov.call("set_results", {"records": ["time", "tier", "kills", "layer", "victory_time"],
			"achievements": ["victory", "victory_coop", "tier_10"]})
	await get_tree().process_frame
	await get_tree().process_frame
	var win: PanelContainer = ov.get_node("Window")
	var vp: Vector2 = win.get_viewport().get_visible_rect().size
	var r := win.get_global_rect()
	var h: float = win.size.y * win.scale.y
	var w: float = win.size.x * win.scale.x
	assert(win.offset_top + h <= vp.y + 0.5, "zafer penceresi ekrandan taşıyor: üst=%.0f yükseklik=%.0f ekran=%.0f" % [win.offset_top, h, vp.y])
	assert(w <= vp.x, "zafer penceresi genişliği: %.0f > %.0f (%s)" % [w, vp.x, str(r)])
	ov.free()


## Madde 250: ekran ana menünün içinde, tasarım boyutunda (1920x1080) açılır; liste penceresi + kategori sütunu ekrandan taşmamalı.
func _screen() -> Control:
	var screen: Control = RecordsScreenScript.new()
	add_child(screen)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.position = Vector2.ZERO
	screen.size = Vector2(1920, 1080)
	return screen


func test_records_screen_fits_the_screen() -> void:
	_tmp = "user://test_records_ui_%d.cfg" % Time.get_ticks_usec()
	RunRecordsScript.set_path_override(_tmp)
	var screen := _screen()
	await get_tree().process_frame
	await get_tree().process_frame
	var list: ScrollContainer = screen.get_node("List")
	var r := list.get_global_rect()
	assert(r.end.y <= 1080.0 and r.end.x <= 1920.0, "liste penceresi ekrandan taşıyor: %s" % str(r))
	var rows: Control = screen.get_node("List/Rows")
	assert(rows.size.x <= list.size.x + 0.5, "satırlar liste penceresinden geniş: %.0f > %.0f" % [rows.size.x, list.size.x])
	var back: Control = screen.find_child("BackButton", true, false)
	assert(back.get_global_rect().end.y <= 952.0, "GERİ sol alttaki tuş ipuçlarının üstüne biniyor: %.0f" % back.get_global_rect().end.y)
	screen.free()
	RunRecordsScript.set_path_override("")


func test_records_screen_lists_every_achievement_with_state() -> void:
	_tmp = "user://test_records_ui_%d.cfg" % Time.get_ticks_usec()
	RunRecordsScript.set_path_override(_tmp)
	RunRecordsScript.record_victory({"time": 1520.0, "tier": 10, "kills": 842, "solo": true, "char_id": 3})
	var screen := _screen()
	var unlocked: int = (RunRecordsScript.load_all()["achievements"] as Dictionary).size()
	assert(_has_text(screen, "%d / %d açıldı" % [unlocked, AchievementsScript.DEFS.size()]), "sayaç: %s" % str(_labels(screen)))
	assert(_has_text(screen, "25:20"), "en hızlı zafer / en uzun süre değeri")
	assert(_has_text(screen, "842"), "en çok öldürme")
	assert(_has_text(screen, "FİNAL"), "en yüksek kademe Final")
	screen.call("_set_category", 1, false)
	for d: Dictionary in AchievementsScript.DEFS:
		var row: Node = screen.find_child("Row_" + str(d["id"]), true, false)
		assert(row != null and _has_text(row, str(d["name"])), "başarım listede olmalı: %s" % str(d["name"]))
	assert(_has_text(screen.find_child("Row_victory", true, false), ".20"), "açılan başarımın tarihi yazılı")
	assert(_has_text(screen.find_child("Row_layer_25", true, false), "0 / 25"), "kilitli başarımın ilerlemesi yazılı")
	assert(_has_text(screen, "AÇILANLAR") and _has_text(screen, "YAKINDA"), "iki bölüm")
	screen.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	RunRecordsScript.set_path_override("")


func test_records_screen_contract_page_shows_progress() -> void:
	var contracts: GDScript = load("res://scripts/contracts.gd")
	var ctmp: String = "user://test_contracts_ui_%d.cfg" % Time.get_ticks_usec()
	contracts.call("set_path_override", ctmp)
	_tmp = "user://test_records_ui_%d.cfg" % Time.get_ticks_usec()
	RunRecordsScript.set_path_override(_tmp)
	contracts.call("note_run", {"map": "dort_kose", "kills": 120, "time": 60.0, "boss_kills": 0}, {})
	var screen := _screen()
	assert(_has_text(screen, "HARİTA GÖREVLERİ"), "kategori düğmesi")
	screen.call("_set_category", 2, false)
	var row: Node = screen.find_child("Row_dk_kills", true, false)
	assert(row != null, "açık haritanın kontratı listede olmalı")
	assert(_has_text(row, "120 / 300"), "ilerleme yazılı: %s" % str(_labels(row)))
	assert(_has_text(screen, "AKTİF"), "aktif bölümü")
	screen.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ctmp))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	contracts.call("set_path_override", "")
	RunRecordsScript.set_path_override("")


## YENİ işareti sadece SON koşuda kırılan rekorda (run_records.last_run_records).
func test_records_screen_marks_only_last_run_records_new() -> void:
	_tmp = "user://test_records_ui_%d.cfg" % Time.get_ticks_usec()
	RunRecordsScript.set_path_override(_tmp)
	RunRecordsScript.record_run_end({"time": 600.0, "tier": 5, "kills": 300, "solo": true})
	RunRecordsScript.record_run_end({"time": 400.0, "tier": 4, "kills": 450, "solo": true})
	var screen := _screen()
	assert(_has_text(screen.find_child("Row_kills", true, false), "YENİ"), "son koşuda kırılan öldürme rekoru YENİ")
	for key: String in ["time", "tier", "layer", "victory_time"]:
		assert(not _has_text(screen.find_child("Row_" + key, true, false), "YENİ"), "eski rekor YENİ olmamalı: %s" % key)
	screen.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	RunRecordsScript.set_path_override("")


func test_records_screen_closes_and_signals() -> void:
	_tmp = "user://test_records_ui_%d.cfg" % Time.get_ticks_usec()
	RunRecordsScript.set_path_override(_tmp)
	var screen := _screen()
	var closed_box := [0]
	screen.connect("closed", func() -> void: closed_box[0] += 1)
	var btn: Button = screen.find_child("BackButton", true, false)
	btn.pressed.emit()
	assert(closed_box[0] == 1, "GERİ 'closed' yaymalı")
	await get_tree().process_frame
	assert(not is_instance_valid(screen), "ekran kendini silmeli")
	var screen2 := _screen()
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	screen2.call("_input", ev)
	await get_tree().process_frame
	assert(not is_instance_valid(screen2), "ESC ekranı kapatmalı")
	RunRecordsScript.set_path_override("")


## 2026-10-05: zafer penceresi telefon ölçeklemesine (mobile_ui.gd FIT_LAYER_SCRIPTS) eklendi. Rekorlar ekranı madde 250'den beri
## CanvasLayer değil, ana menünün çocuğu (ayarlar gibi) - menüyle birlikte RootFitter ölçekler, listede OLMAMALI (kökü Control).
func test_victory_and_records_screens_are_in_the_phone_fit_list() -> void:
	var list: Array = (load("res://scripts/mobile_ui.gd") as GDScript).get_script_constant_map()["FIT_LAYER_SCRIPTS"]
	assert(list.has(VictoryOverlayScript.resource_path), "zafer penceresi telefon ölçeklemesinde olmalı")
	assert(not list.has(RecordsScreenScript.resource_path), "rekorlar ekranı ana menünün içinde, katman ölçeklemesinde olmamalı")


## Zafer penceresinde diğer oyuncuların takım tablosu satırları ağdan geç gelir (pencere büyür): MenuFitter ilk 0.6 sn'den sonra da
## içerik boyu değişince baştan ölçüp ölçeği küçültmeli - yoksa büyüyen pencere ekran dışına taşardı.
func test_menu_fitter_refits_when_content_grows_after_the_fit_window() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	get_tree().root.size = Vector2i(1920, 1080)
	await get_tree().process_frame
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := Panel.new()
	panel.position = Vector2(580.0, 56.0)
	panel.size = Vector2(760.0, 300.0)
	layer.add_child(panel)
	var fitter_script: GDScript = (load("res://scripts/mobile_menu_fit.gd") as GDScript).get("MenuFitter")
	assert(fitter_script != null, "MenuFitter iç sınıfı bulunamadı")
	var fitter: Node = fitter_script.new()
	layer.add_child(fitter)
	await get_tree().create_timer(1.0).timeout
	var s_small: float = layer.transform.get_scale().x
	assert(s_small > 1.4, "kısa pencere büyütülmeli: %.2f" % s_small)
	panel.size = Vector2(760.0, 960.0) ## geç gelen satırlar
	await get_tree().create_timer(1.2).timeout
	var s_big: float = layer.transform.get_scale().x
	var bottom: float = (layer.transform * Rect2(panel.position, panel.size)).end.y
	assert(s_big < s_small, "büyüyen içerik için ölçek küçülmeli: %.2f -> %.2f" % [s_small, s_big])
	assert(bottom <= 1080.0 - 18.0, "pencere ekranın altından taşmamalı: alt=%.0f" % bottom)
	layer.queue_free()
