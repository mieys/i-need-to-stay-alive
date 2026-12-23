extends CanvasLayer


signal voted(approved: bool)

const HT := preload("res://scripts/hud_theme.gd")
const DarkKit := preload("res://scripts/shop_dark_kit.gd")
const WoodFont := preload("res://scripts/wood_font.gd")
const VotePanel := preload("res://scripts/surrender_vote_panel.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const Loc := preload("res://scripts/localization.gd")

const MESSAGE := "Host oyunu yeniden başlatmak istiyor.\nOnaylarsanız herkes odaya dönüp\nkarakterini yeniden seçecek. Onaylıyor musunuz?"
const BTN_SIZE := Vector2(240, 64)
const BAR_H := 15.0
const INPUT_GUARD := 0.4
const CLOSE_GRACE := 3.0
const PHONE_SCALE := 1.4

var _window: PanelContainer = null
var _buttons: HBoxContainer = null
var _waiting: Label = null
var _time: Label = null
var _bar: VotePanel.TimeBar = null
var _t: float = 0.0
var _answered: bool = false


func _ready() -> void:
	name = "RestartVoteDialog"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"gamepad_modal")
	var dim := ColorRect.new()
	dim.color = Color(HT.DEEP, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var kit := DarkKit.new(DarkKit.PAL_WOOD)
	_window = PanelContainer.new()
	_window.name = "Window"
	_window.theme = kit.theme()
	_window.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var box := kit.sb(kit.c("panel"), kit.c("line_hi"), 3, 8)
	box.content_margin_left = 48
	box.content_margin_right = 48
	box.content_margin_top = 24
	box.content_margin_bottom = 30
	_window.add_theme_stylebox_override("panel", box)
	_window.set_anchors_preset(Control.PRESET_CENTER)
	_window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_window.grow_vertical = Control.GROW_DIRECTION_BOTH
	_window.resized.connect(_fit)
	add_child(_window)

	var v := kit.v(18)
	_window.add_child(v)
	var title := kit.lbl("YENİDEN BAŞLA", 32, HT.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "Title"
	WoodFont.apply_label(title, "gold")
	v.add_child(title)
	v.add_child(kit.lbl(MESSAGE, 32, HT.TEXT, HORIZONTAL_ALIGNMENT_CENTER))

	var row := kit.h(15)
	v.add_child(row)
	_bar = VotePanel.TimeBar.new()
	_bar.custom_minimum_size = Vector2(0, BAR_H)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_bar)
	_time = kit.lbl("", 32, HT.PRICE, HORIZONTAL_ALIGNMENT_RIGHT)
	_time.name = "Time"
	_time.custom_minimum_size.x = 72
	row.add_child(_time)

	var foot := Control.new()
	foot.name = "Foot"
	foot.custom_minimum_size = Vector2(BTN_SIZE.x * 2.0 + 18.0, BTN_SIZE.y)
	v.add_child(foot)
	_buttons = kit.h(18)
	_buttons.name = "Buttons"
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.set_anchors_preset(Control.PRESET_FULL_RECT)
	foot.add_child(_buttons)
	var yes := kit.btn("Onayla", "primary", 32, BTN_SIZE.y, BTN_SIZE.x)
	yes.name = "ApproveButton"
	yes.pressed.connect(_answer.bind(true))
	_buttons.add_child(yes)
	var no := kit.btn("Reddet", "ghost", 32, BTN_SIZE.y, BTN_SIZE.x)
	no.name = "RejectButton"
	no.pressed.connect(_answer.bind(false))
	_buttons.add_child(no)
	_waiting = kit.lbl("Onay bekleniyor...", 32, HT.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_waiting.name = "Waiting"
	_waiting.set_anchors_preset(Control.PRESET_FULL_RECT)
	_waiting.visible = false
	foot.add_child(_waiting)
	UISound.connect_all_buttons(self)
	_sync_time()


func _process(delta: float) -> void:
	_t += delta
	_sync_time()
	if _t >= NetworkManager.RESTART_VOTE_TIMEOUT + CLOSE_GRACE:
		queue_free()


func _sync_time() -> void:
	var left: float = maxf(0.0, NetworkManager.RESTART_VOTE_TIMEOUT - _t)
	var text: String = Loc.t("%d sn") % ceili(left)
	if _time.text != text:
		_time.text = text
	_bar.frac = left / NetworkManager.RESTART_VOTE_TIMEOUT
	_bar.queue_redraw()


func _answer(approved: bool) -> void:
	if _answered or _t < INPUT_GUARD:
		return
	_answered = true
	_buttons.visible = false
	_waiting.visible = true
	voted.emit(approved)


func _fit() -> void:
	_window.pivot_offset = _window.size * 0.5
	if MobileUIScript.enabled:
		_window.scale = Vector2(PHONE_SCALE, PHONE_SCALE)
