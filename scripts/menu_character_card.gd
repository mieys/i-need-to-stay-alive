extends Control


signal pressed(char_id: int)

const UiAnim := preload("res://scripts/ui_anim.gd")
const PreviewScript: GDScript = preload("res://scripts/menu_character_preview.gd")
const LobbyUI := preload("res://scripts/menu_lobby_ui.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const LockBadgeScript: GDScript = preload("res://scripts/lock_badge.gd")

var char_id: int = -1
var selected: bool = false: set = set_selected

var _hover: bool = false
var _preview: Control = null


var _k: float = 1.0


const FACE_SCALE := 5.0


func setup(id: int, def: Dictionary, k: float = 1.0, face: bool = false) -> void:
	char_id = id
	_k = k
	var card_size: Vector2 = MenuKit.CARD_SIZE * k
	custom_minimum_size = card_size
	size = card_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	tooltip_text = ""

	var face_tex: Texture2D = LobbyUI.face_texture(str(def.get("portrait", ""))) if face else null
	if face_tex != null:
		var px: float = roundf(FACE_SCALE * k) * float(LobbyUI.FACE_ART)
		var face_rect := TextureRect.new()
		face_rect.texture = face_tex
		face_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(face_rect)
		MenuKit.place(face_rect, Vector2(roundf((card_size.x - px) * 0.5), MenuKit.CARD_GROUND_Y * k - px), Vector2(px, px))
	else:
		_preview = PreviewScript.new()
		add_child(_preview)
		MenuKit.place(_preview, Vector2.ZERO, card_size)
		_preview.setup(def, roundi(3.0 * k), MenuKit.CARD_GROUND_Y * k)

	var plate := Rect2(MenuKit.CARD_PLATE_RECT.position * k, MenuKit.CARD_PLATE_RECT.size * k)
	var name_fs: int = 40 if k > 1.0 else MenuKit.FS_BODY
	var name_label := MenuKit.make_label(str(def.get("name", "")), name_fs, MenuKit.C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	name_label.name = "NameLabel"
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	add_child(name_label)
	MenuKit.fit_label_font(name_label, name_label.text, name_fs, plate.size.x - 6.0)
	MenuKit.place(name_label, plate.position, plate.size)

	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	focus_entered.connect(_set_hover.bind(true))
	focus_exited.connect(_set_hover.bind(false))


func set_locked(value: bool) -> void:
	var old: Node = get_node_or_null("LockBadge")
	if old:
		old.queue_free()
	if value:
		LockBadgeScript.attach(self)
		tooltip_text = MetaProgressScript.lock_text(MetaProgressScript.CHAR, char_id)
	else:
		tooltip_text = ""


func set_selected(value: bool) -> void:
	selected = value
	_refresh()


func _set_hover(value: bool) -> void:
	_hover = value
	if value:
		UiAnim.pop(self)
	_refresh()


func _refresh() -> void:
	queue_redraw()


func _draw() -> void:
	var state: String = "selected" if selected else ("hover" if _hover else "normal")
	draw_texture_rect(MenuKit.tex("card_%s.png" % state), Rect2(Vector2.ZERO, MenuKit.CARD_SIZE * _k), false)


var _press_armed: bool = false


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_press_armed = true
		elif _press_armed:
			_press_armed = false
			if Rect2(Vector2.ZERO, size).has_point(mb.position):
				_activate()
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		_activate()
		accept_event()


func _activate() -> void:
	UISound.play_click()
	pressed.emit(char_id)
