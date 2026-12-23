extends CanvasLayer


signal closed

const LevelMarketView := preload("res://scripts/level_market_view.gd")
const Market := preload("res://scripts/level_market.gd")
const ReadingUiWatcher := preload("res://scripts/reading_ui_watcher.gd")
const BgBlur := preload("res://scripts/menu_bg_blur.gd")

var player_ref: Node = null
var level: int = 1
var offers: Dictionary = {}

var view: Control = null
var _closing: bool = false
var _space_armed: bool = false


func _enter_tree() -> void:
	add_to_group(ReadingUiWatcher.GROUP)
	GameManager.register_blocking_panel(self)


func _exit_tree() -> void:
	GameManager.unregister_blocking_panel(self)


func _ready() -> void:
	layer = 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	BgBlur.add_under_hud(self)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.02, 0.04, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	view = LevelMarketView.new()
	view.name = "LevelMarket"
	add_child(view)
	view.setup_market(player_ref, level, offers)
	view.continue_pressed.connect(close)
	if NetworkManager.net_active(self):
		NetworkManager.multiplayer_level_up_timer_tick.connect(_on_timer_tick)
		if NetworkManager.level_up_timer_active:
			view.set_countdown(NetworkManager.level_up_countdown)


func _input(event: InputEvent) -> void:
	if _closing or not (event is InputEventKey) or event.echo:
		return
	var p: Node = get_tree().get_first_node_in_group("player")
	if p and bool(p.get("is_chat_typing")):
		return
	var k: int = (event as InputEventKey).keycode
	if k == KEY_SPACE:
		get_viewport().set_input_as_handled()
		if event.pressed:
			_space_armed = true
		elif _space_armed:
			close()
	elif event.pressed and (k == KEY_ENTER or k == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		close()


func _on_timer_tick(remaining: float) -> void:
	if view:
		view.set_countdown(remaining)
	if remaining <= 0.0:
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
