extends Node2D


const PixelDraw := preload("res://scripts/pixel_draw.gd")
const EnchantLayer := preload("res://scripts/enchant_layer.gd")
const FLY := 0.16
const POP := 0.16
const TAIL_PX := 3.2
const ARC_K := 0.22
const ARC_MAX := 22.0
const SIZES := [4, 4, 4, 3, 3, 3, 2, 2, 2, 1, 1]

var to_off: Vector2 = Vector2.ZERO
var color: Color = Color.WHITE
var _t: float = 0.0
var _arc: float = 0.0
var _side: float = 1.0
var _rot: float = 0.0


func _ready() -> void:
	z_index = EnchantLayer.Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arc = minf(ARC_MAX, to_off.length() * ARC_K)
	_side = 1.0 if randf() < 0.5 else -1.0
	_rot = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	if _t >= FLY + POP:
		queue_free()
		return
	queue_redraw()


func _at(u: float) -> Vector2:
	var n: Vector2 = to_off.orthogonal().normalized() * _side
	return to_off * u + n * _arc * 4.0 * u * (1.0 - u)


func _draw() -> void:
	var hot: Color = color.lerp(Color.WHITE, 0.7)
	var dark: Color = color.darkened(0.3)
	var u: float = _t / FLY
	var gap: float = TAIL_PX / maxf(8.0, to_off.length())
	for i in range(SIZES.size() - 1, -1, -1):
		var v: float = u - gap * float(i)
		if v <= 0.0 or v > 1.0:
			continue
		var c: Color = hot if i < 2 else (color if i < 6 else dark)
		PixelDraw.px(self, _at(v), int(SIZES[i]), c)
	if u < 1.0:
		return
	var k: float = (_t - FLY) / POP
	for i in range(5):
		var d: Vector2 = Vector2.from_angle(_rot + TAU * float(i) / 5.0) * (3.0 + 9.0 * sqrt(k))
		PixelDraw.px(self, to_off + d, 3 if k < 0.35 else (2 if k < 0.7 else 1), hot if k < 0.35 else color)
