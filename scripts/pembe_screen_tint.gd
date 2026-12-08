extends CanvasLayer


const PembeMath := preload("res://scripts/pembe_math.gd")
const FADE_IN := 0.3
const FADE_OUT := 0.5

static var _want_frame: int = -10

var amount: float = 0.0
var _rect: ColorRect = null


static func request() -> void:
	_want_frame = Engine.get_process_frames()


static func requested() -> bool:
	return Engine.get_process_frames() - _want_frame <= 1


func _ready() -> void:
	layer = 1
	_rect = ColorRect.new()
	_rect.name = "PembeTint"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	add_child(_rect)


func _process(delta: float) -> void:
	var target: float = 1.0 if requested() else 0.0
	amount = move_toward(amount, target, delta / (FADE_IN if target > amount else FADE_OUT))
	var on: bool = amount > 0.001
	_rect.visible = on
	if on:
		_rect.color = Color(PembeMath.C_DEEP, PembeMath.EVO_R_TINT * amount)
