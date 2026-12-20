extends CanvasLayer

const Loc := preload("res://scripts/localization.gd")
const HT := preload("res://scripts/hud_theme.gd")
const FONT := preload("res://assets/fonts/m5x7.ttf")
const BLUR_SHADER := preload("res://shaders/backdrop_blur.gdshader")

const LAYER := 89
const FADE_IN := 0.35
const FADE_OUT := 0.25
const DOTS := 12
const RADIUS := 33.0
const DOT := 6.0
const SPIN_SEC := 1.1
const BLUR := 5.0

var _blur: ColorRect = null
var _board: Control = null
var _alpha: float = 0.0
var _t: float = 0.0
var _main: Node = null


static func open(parent: Node) -> CanvasLayer:
	var o: CanvasLayer = (load("res://scripts/reconnect_overlay.gd") as GDScript).new()
	o.set("_main", parent)
	parent.add_child(o)
	return o


static func dot_alpha(index: int, head: float) -> float:
	var behind: float = fposmod(head - float(index), float(DOTS))
	return clampf(1.0 - behind / float(DOTS), 0.12, 1.0)


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_blur = ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = BLUR_SHADER
	mat.set_shader_parameter("blur_amount", BLUR)
	_blur.material = mat
	_blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_blur)
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_board.draw.connect(_draw_board)
	add_child(_board)
	_apply_alpha()


func _process(delta: float) -> void:
	var want: bool = NetworkManager.is_reconnecting() and not GameManager.is_game_over
	if want:
		_alpha = minf(1.0, _alpha + delta / FADE_IN)
	else:
		_alpha = maxf(0.0, _alpha - delta / FADE_OUT)
	_apply_alpha()
	if _alpha <= 0.0:
		return
	_t += delta
	_board.queue_redraw()
	_open_pause_menu_while_paused()


func _apply_alpha() -> void:
	_blur.visible = _alpha > 0.0
	_board.visible = _alpha > 0.0
	_blur.modulate.a = _alpha
	_board.modulate.a = _alpha


func _open_pause_menu_while_paused() -> void:
	if not get_tree().paused or _main == null or not is_instance_valid(_main):
		return
	if not Input.is_action_just_pressed("pause_game") or GameManager.was_ui_cancel_consumed():
		return
	var existing: Variant = _main.get("pause_menu_instance")
	if existing != null and is_instance_valid(existing):
		return
	if _main.has_method("_toggle_pause"):
		_main.call("_toggle_pause")


func _draw_board() -> void:
	var size_: Vector2 = _board.size
	var c: Vector2 = (size_ * 0.5).floor()
	_board.draw_rect(Rect2(Vector2.ZERO, size_), Color(0.07, 0.045, 0.03, 0.34))
	var head: float = fposmod(_t / SPIN_SEC, 1.0) * float(DOTS)
	for i in range(DOTS):
		var ang: float = TAU * float(i) / float(DOTS) - PI * 0.5
		var p: Vector2 = (c + Vector2(cos(ang), sin(ang)) * RADIUS + Vector2(0.0, -26.0)).floor()
		var a: float = dot_alpha(i, floorf(head))
		var col: Color = HT.ACCENT
		col.a = a
		_board.draw_rect(Rect2(p - Vector2(DOT, DOT) * 0.5 + Vector2(1.0, 1.0), Vector2(DOT, DOT)), Color(HT.OUTLINE, a))
		_board.draw_rect(Rect2(p - Vector2(DOT, DOT) * 0.5, Vector2(DOT, DOT)), col)
	_text(Loc.t("YENİDEN BAĞLANIYOR"), c + Vector2(0.0, 58.0), 32, HT.TEXT)
	_text(Loc.t("Bağlantı kesildi. Oyuna geri dönülüyor..."), c + Vector2(0.0, 88.0), 16, HT.DIM)
	_text(Loc.t("ESC: menü"), c + Vector2(0.0, 112.0), 16, HT.DIM)


func _text(s: String, center: Vector2, fs: int, col: Color) -> void:
	var w: float = FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
	var pos: Vector2 = Vector2(roundf(center.x - w * 0.5), roundf(center.y))
	_board.draw_string(FONT, pos + Vector2(2.0, 2.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(HT.OUTLINE, col.a))
	_board.draw_string(FONT, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, col)
