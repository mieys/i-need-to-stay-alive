extends Node


const MobileUIScript := preload("res://scripts/mobile_ui.gd")

const TEX_NORMAL := preload("res://assets/ui/cursor/imlec_normal.png")
const TEX_HAND := preload("res://assets/ui/cursor/imlec_el.png")
const TEX_PRESSED := preload("res://assets/ui/cursor/imlec_basili.png")
const HOTSPOT := Vector2i(5, 5)
const MAX_SCALE := 4
const SIZE_FACTOR := 0.75
const MAX_W := 1300.0
const MAX_H := 520.0
const META_HOOKED := &"_gc_hooked"

static var _inst = null

var _scale: int = 0
var _pressed: bool = false
var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if MobileUIScript.is_real_phone():
		return
	_inst = self
	get_tree().node_added.connect(_on_node_added)
	get_tree().root.size_changed.connect(_refresh)
	_refresh()


func _exit_tree() -> void:
	if _inst == self:
		_inst = null


static func scale_for(win: Vector2i) -> int:
	var ui := minf(win.x / 1920.0, win.y / 1080.0) * 2.0
	return clampi(floori(ui * SIZE_FACTOR + 0.05), 1, MAX_SCALE)


static func scaled_image(tex: Texture2D, s: int) -> Image:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(img.get_width() * s, img.get_height() * s, Image.INTERPOLATE_NEAREST)
	return img


func _refresh() -> void:
	var s := scale_for(DisplayServer.window_get_size())
	if s == _scale:
		return
	_scale = s
	_apply()


func _images(s: int) -> Dictionary:
	if not _cache.has(s):
		_cache[s] = {
			"normal": scaled_image(TEX_NORMAL, s),
			"el": scaled_image(TEX_HAND, s),
			"basili": scaled_image(TEX_PRESSED, s),
		}
	return _cache[s]


func _apply() -> void:
	var imgs := _images(_scale)
	var hot := Vector2(HOTSPOT * _scale)
	Input.set_custom_mouse_cursor(imgs["basili"] if _pressed else imgs["normal"], Input.CURSOR_ARROW, hot)
	Input.set_custom_mouse_cursor(imgs["basili"] if _pressed else imgs["el"], Input.CURSOR_POINTING_HAND, hot)


func _input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		_set_pressed(mb.pressed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_set_pressed(false)


func _set_pressed(p: bool) -> void:
	if p == _pressed or _scale == 0:
		return
	_pressed = p
	_apply()


func _on_node_added(n: Node) -> void:
	if n is BaseButton:
		_hook(n as BaseButton)


func _hook(b: BaseButton) -> void:
	if b.has_meta(META_HOOKED):
		return
	if b.mouse_default_cursor_shape != Control.CURSOR_ARROW:
		return
	b.set_meta(META_HOOKED, true)
	sync_shape(b)
	b.mouse_entered.connect(sync_shape.bind(b))


static func sync_shape(b: BaseButton) -> void:
	var catcher := b.size.x > MAX_W or b.size.y > MAX_H
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW if (b.disabled or catcher) else Control.CURSOR_POINTING_HAND
