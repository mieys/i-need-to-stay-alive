extends Node2D
class_name StorySeason


enum Kind { NONE, SPRING, AUTUMN }

const SHADER: Shader = preload("res://shaders/story_season.gdshader")
const PAD := 32.0
const BIT_COUNT := {Kind.SPRING: 34, Kind.AUTUMN: 54}
static var PETALS: Array[Color] = [Color("f7c9d4"), Color("f2a9bd"), Color("fdf1ee")]
static var LEAVES: Array[Color] = [Color("d9822b"), Color("b8532a"), Color("e3b23c"), Color("9c3f26")]

var kind: int = Kind.NONE
var _rect: Node2D = null
var _bits_node: Node2D = null
var _mat: ShaderMaterial = null
var _bits: Array[Dictionary] = []
var _view: Rect2 = Rect2()
var _t: float = 0.0


func _ready() -> void:
	name = "StorySeason"
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect = Node2D.new()
	_rect.name = "Tint"
	_rect.z_as_relative = false
	_rect.z_index = 4
	_rect.material = _mat
	_rect.draw.connect(func() -> void: _rect.draw_rect(_view.grow(PAD), Color.WHITE))
	add_child(_rect)
	_bits_node = Node2D.new()
	_bits_node.name = "Bits"
	_bits_node.z_as_relative = false
	_bits_node.z_index = 72
	_bits_node.draw.connect(_draw_bits)
	add_child(_bits_node)
	_rect.visible = false


func set_kind(k: int, view: Rect2) -> void:
	kind = k
	_view = view
	_mat.set_shader_parameter("bahar", 1.0 if k == Kind.SPRING else 0.0)
	_mat.set_shader_parameter("guz", 1.0 if k == Kind.AUTUMN else 0.0)
	_rect.visible = k != Kind.NONE
	_rect.queue_redraw()
	_bits.clear()
	for i in int(BIT_COUNT.get(k, 0)):
		_bits.append(_new_bit(true))
	_bits_node.queue_redraw()


func _new_bit(anywhere: bool) -> Dictionary:
	var pal: Array[Color] = PETALS if kind == Kind.SPRING else LEAVES
	return {"p": Vector2(randf_range(_view.position.x - 40.0, _view.end.x + 120.0),
			randf_range(_view.position.y - 10.0, _view.end.y) if anywhere else _view.position.y - randf_range(4.0, 40.0)),
			"v": Vector2(randf_range(-20.0, -9.0), randf_range(13.0, 25.0)), "c": pal[randi() % pal.size()], "ph": randf() * TAU,
			"big": kind == Kind.AUTUMN and randf() < 0.7}


func _process(delta: float) -> void:
	if _bits.is_empty():
		return
	_t += delta
	for i in _bits.size():
		var b: Dictionary = _bits[i]
		b["p"] = (b["p"] as Vector2) + ((b["v"] as Vector2) + Vector2(sin(_t * 2.1 + float(b["ph"])) * 14.0, 0.0)) * delta
		if (b["p"] as Vector2).y > _view.end.y + 8.0 or (b["p"] as Vector2).x < _view.position.x - 60.0:
			_bits[i] = _new_bit(false)
	_bits_node.queue_redraw()


func _draw_bits() -> void:
	for b: Dictionary in _bits:
		var p: Vector2 = (b["p"] as Vector2).floor()
		var c: Color = b["c"]
		var flat: bool = sin(_t * 3.4 + float(b["ph"])) > 0.0
		if not bool(b["big"]):
			_bits_node.draw_rect(Rect2(p, Vector2(2.0, 1.0) if flat else Vector2(1.0, 2.0)), c)
			continue
		if flat:
			_bits_node.draw_rect(Rect2(p, Vector2(3.0, 1.0)), c)
			_bits_node.draw_rect(Rect2(p + Vector2(1.0, 1.0), Vector2(3.0, 1.0)), c.darkened(0.22))
		else:
			_bits_node.draw_rect(Rect2(p, Vector2(1.0, 3.0)), c)
			_bits_node.draw_rect(Rect2(p + Vector2(1.0, 1.0), Vector2(1.0, 2.0)), c.darkened(0.22))
