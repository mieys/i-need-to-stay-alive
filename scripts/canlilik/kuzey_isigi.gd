extends CanvasLayer

const Ortak := preload("res://scripts/canlilik/canlilik_ortak.gd")
const SHADER := preload("res://shaders/kuzey_isigi.gdshader")
const FADE_SPEED := 0.5

var _rect: ColorRect = null
var _mat: ShaderMaterial = null
var _atmosphere: Node = null
var _guc: float = 0.0


func _ready() -> void:
	layer = 1
	_rect = ColorRect.new()
	_rect.name = "Perde"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)


func _process(delta: float) -> void:
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = Ortak.atmosphere(get_tree())
	var hedef: float = 0.0 if Ortak.wet(_atmosphere) else Ortak.night_alpha(_atmosphere)
	_guc = move_toward(_guc, hedef, delta * FADE_SPEED)
	var on: bool = _guc > 0.005
	if _rect.visible != on:
		_rect.visible = on
	if on:
		_mat.set_shader_parameter("guc", _guc)


func strength() -> float:
	return _guc
