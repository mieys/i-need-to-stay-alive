extends Node2D
## Mavi Küre isabeti (madde 1136, "Yıldız Tozu"): artı + çarpı ışınlı yıldız patlaması, ışık, saçılan ışıltılar.
## `fx_yinyang_hit.tscn` kökü; mermi isabetinde projectile.gd, dosta gidecek kalkan yokken yinyang_light (small) üretir.

const YT := preload("res://scripts/yildiz_tozu_fx.gd")
const DUR := 0.3
const RAY := 6.0
const SMALL_RAY := 4.0
const SPARKS := 7
const SMALL_SPARKS := 4

var small: bool = false
var _t: float = 0.0
var _glow: Sprite2D = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glow = YT.make_glow(self)
	_burst.call_deferred()


func _burst() -> void:
	if not is_inside_tree():
		return
	for i in range(SMALL_SPARKS if small else SPARKS):
		var a: float = randf() * TAU
		var v: float = randf_range(50.0, 95.0)
		YT.emit(get_tree(), {"pos": global_position, "vel": Vector2.from_angle(a) * v, "drag": 5.0,
			"life": randf_range(0.35, 0.55), "kind": YT.TWINKLE})


func _process(delta: float) -> void:
	_t += delta
	if _t >= DUR:
		queue_free()
		return
	var u: float = _t / DUR
	YT.set_glow(_glow, global_position, 10.0, YT.C2, 0.6 * (1.0 - u))
	queue_redraw()


func _draw() -> void:
	draw_set_transform_matrix(get_global_transform().affine_inverse())
	var u: float = clampf(_t / DUR, 0.0, 1.0)
	var k: float = sin(PI * u)
	var big: float = SMALL_RAY if small else RAY
	var n: int = roundi(big * k)
	var m: int = roundi(big * 0.6 * k)
	var g: Vector2i = YT.grid(global_position)
	YT.cell(self, g.x, g.y, YT.W)
	for i in range(1, n + 1):
		YT.plus(self, g.x, g.y, i, YT.W if i <= 1 else (YT.C0 if i < n else YT.C2))
	for i in range(1, m + 1):
		YT.cross(self, g.x, g.y, i, YT.C1 if i < m else YT.C3)
