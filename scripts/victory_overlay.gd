extends CanvasLayer


signal continue_pressed
signal menu_pressed

const UiAnim := preload("res://scripts/ui_anim.gd")
const ShopDarkKitScript := preload("res://scripts/shop_dark_kit.gd")
const WoodFontScript := preload("res://scripts/wood_font.gd")
const GameOverBoardScript := preload("res://scripts/game_over_board.gd")
const HT := preload("res://scripts/hud_theme.gd")

const WINDOW_TOP := 72.0
const TABS := [["SummaryTab", "Özet", 0], ["ScoreTab", "Skor Tablosu", 1], ["DamageTab", "Hasar", 2], ["GearTab", "Donanım", 3]]

var _summary: Dictionary = {}
var _is_host: bool = true
var _solo: bool = true
var _kit = null
var _window: PanelContainer = null
var _tabs: HBoxContainer = null
var _board: Control = null
var _continue_btn: Button = null
var _menu_btn: Button = null
var _wait_label: Label = null


func setup(summary: Dictionary, is_host: bool, solo: bool) -> void:
	_summary = summary
	_is_host = is_host
	_solo = solo


func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"gamepad_modal")
	_kit = ShopDarkKitScript.new(ShopDarkKitScript.PAL_WOOD)

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(HT.DEEP, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_window = PanelContainer.new()
	_window.name = "Window"
	_window.theme = _kit.theme()
	var win_style = _kit.sb(_kit.c("panel"), _kit.c("line_hi"), 3, 8)
	win_style.shadow_color = Color(0, 0, 0, 0.45)
	win_style.shadow_size = 14
	win_style.shadow_offset = Vector2(0, 8)
	win_style.content_margin_left = 40
	win_style.content_margin_right = 40
	win_style.content_margin_top = 64
	win_style.content_margin_bottom = 28
	_window.add_theme_stylebox_override("panel", win_style)
	_window.custom_minimum_size = Vector2(760, 0)
	_window.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_window.offset_top = WINDOW_TOP
	_window.offset_left = -380
	_window.offset_right = 380
	_window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_window.resized.connect(_fit_window)
	add_child(_window)

	var box := VBoxContainer.new()
	box.name = "VBox"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	_window.add_child(box)

	var medallion: Control = GameOverBoardScript.Medallion.new()
	medallion.name = "Medallion"
	medallion.lift = 60.0
	medallion.glyph = "crown"
	box.add_child(medallion)

	var title := Label.new()
	title.name = "Title"
	title.text = "ZAFER!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	WoodFontScript.apply_label(title, "gold")
	box.add_child(title)

	var sub := Label.new()
	sub.name = "Subtitle"
	sub.text = "Final Kademesi'nin 13 bossunu da yendin - hayatta kaldın!" if _solo \
			else "Final Kademesi'nin 13 bossunu da yendiniz - hayatta kaldınız!"
	if _castle():
		sub.text = "Kaleyi yıktın!" if _solo else "Kaleyi yıktınız!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	UIKit.style_label(sub, UIKit.FS_BODY, HT.DIM, 0)
	_shadow(sub, 3, 0.45)
	box.add_child(sub)

	var stats_box := VBoxContainer.new()
	stats_box.name = "StatsBox"
	stats_box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(stats_box)

	_tabs = HBoxContainer.new()
	_tabs.name = "BoardTabs"
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override("separation", 12)
	stats_box.add_child(_tabs)
	for spec: Array in TABS:
		var tb := Button.new()
		tb.name = spec[0]
		tb.text = spec[1]
		tb.custom_minimum_size = Vector2(300, 56)
		tb.set_meta(&"page", spec[2])
		tb.pressed.connect(set_page.bind(int(spec[2])))
		_tabs.add_child(tb)

	_board = GameOverBoardScript.new()
	_board.name = "Board"
	stats_box.add_child(_board)

	var hint := Label.new()
	hint.name = "EndlessHint"
	hint.text = "Kademeler sürer ve güçlenir, her 5. kademede bir boss gelir. Ne kadar dayanabileceksin?" if _castle() \
			else "SONSUZ MOD: yaratıklar her kat güçlenir, 3 katta bir boss dalgası gelir. Ne kadar dayanabileceksin?"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	UIKit.style_label(hint, UIKit.FS_BODY, HT.TEXT, 0)
	_shadow(hint, 3, 0.45)
	box.add_child(hint)

	var btn_row := HBoxContainer.new()
	btn_row.name = "ButtonRow"
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	box.add_child(btn_row)

	if _is_host:
		_continue_btn = Button.new()
		_continue_btn.name = "ContinueButton"
		_continue_btn.text = "Kademelere Devam Et" if _castle() else "Sonsuza Devam Et"
		_continue_btn.custom_minimum_size = Vector2(380, 64)
		_continue_btn.pressed.connect(_on_continue)
		btn_row.add_child(_continue_btn)
	else:
		_wait_label = Label.new()
		_wait_label.name = "WaitLabel"
		_wait_label.text = "Devam kararını host veriyor..."
		_wait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_wait_label.custom_minimum_size = Vector2(380, 64)
		_wait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UIKit.style_label(_wait_label, UIKit.FS_BODY, HT.ACCENT, 0)
		btn_row.add_child(_wait_label)

	_menu_btn = Button.new()
	_menu_btn.name = "BackToMenuButton"
	_menu_btn.text = "Ana Menüye Dön"
	_menu_btn.custom_minimum_size = Vector2(380, 64)
	_menu_btn.pressed.connect(func() -> void: menu_pressed.emit())
	btn_row.add_child(_menu_btn)

	UISound.connect_all_buttons(self)
	UISound.apply_wood_buttons(self)
	if _continue_btn:
		_kit.btn_style(_continue_btn, "primary")
		_continue_btn.add_theme_font_size_override("font_size", UIKit.FS_BODY)
	_kit.btn_style(_menu_btn, "ghost")
	_menu_btn.add_theme_font_size_override("font_size", UIKit.FS_BODY)
	_style_tabs()
	UiAnim.window_in(self)


func _shadow(lbl: Label, off: int, alpha: float) -> void:
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, alpha))
	lbl.add_theme_constant_override("shadow_offset_x", off)
	lbl.add_theme_constant_override("shadow_offset_y", off)


func _fit_window() -> void:
	if _window == null or not is_instance_valid(_window) or not _window.is_inside_tree():
		return
	var vp: Vector2 = _window.get_viewport().get_visible_rect().size
	var s: float = minf(1.0, minf((vp.y - WINDOW_TOP - 12.0) / maxf(_window.size.y, 1.0), (vp.x - 32.0) / maxf(_window.size.x, 1.0)))
	_window.pivot_offset = Vector2(_window.size.x * 0.5, 0.0)
	_window.scale = Vector2(s, s)


func set_page(p: int) -> void:
	if _board and is_instance_valid(_board):
		_board.call("set_page", p)
	_style_tabs()


func _style_tabs() -> void:
	if _tabs == null or _board == null:
		return
	var cur: int = int(_board.get("page"))
	for tb: Node in _tabs.get_children():
		if tb is Button:
			_kit.btn_style(tb, "primary" if int(tb.get_meta(&"page", -1)) == cur else "ghost")
			(tb as Button).add_theme_font_size_override("font_size", UIKit.FS_BODY)


func _on_continue() -> void:
	lock_for_continue()
	continue_pressed.emit()


func lock_for_continue() -> void:
	if _continue_btn:
		_continue_btn.disabled = true
		_continue_btn.text = "Başlıyor..."


static func _castle() -> bool:
	return (preload("res://scripts/map_profiles.gd") as GDScript).call("castle_mode")


func unlock_continue() -> void:
	if _continue_btn:
		_continue_btn.disabled = false
		_continue_btn.text = "Kademelere Devam Et" if _castle() else "Sonsuza Devam Et"


func show_host_gone() -> void:
	if _wait_label:
		_wait_label.text = "Host oyundan ayrıldı"
	if _continue_btn:
		_continue_btn.visible = false


func refresh_stats(stats_by_peer: Dictionary, char_by_peer: Dictionary = {}, my_peer: int = 0, details: Dictionary = {}) -> void:
	if _board and is_instance_valid(_board):
		_board.call("set_team", stats_by_peer, char_by_peer, my_peer, details)


func set_results(results: Dictionary) -> void:
	if _board and is_instance_valid(_board):
		_board.call("set_summary", _summary, results)
