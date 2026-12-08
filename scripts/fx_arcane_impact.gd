extends Node2D
class_name FxArcaneImpact

const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")
const GroundSlotScript := preload("res://scripts/ground_slot.gd")
const BounceScript := preload("res://scripts/fx_arcane_skull_bounce.gd")
const FPS := 20.0
const THREAD_LIFE := 8.0 / FPS
const BRAND_DROP := 8.0

var p0: Vector2 = Vector2.ZERO
var hop: int = 0
var fx_scale: float = 1.0
var blast: bool = false
var elapsed: float = 0.0
var _n: Vector2 = Vector2.UP
var _amp: float = 0.0


func _ready() -> void:
	z_index = 50
	var size: float = fx_scale * (1.0 + BounceScript.HOP_GROWTH * float(hop))
	var pos: Vector2 = global_position
	call_deferred("_spawn_sheets", size)
	var b: Array = BounceScript.bulge(p0, pos)
	_n = b[0]
	_amp = b[1]


func _spawn_sheets(size: float) -> void:
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if not blast:
		BuyucuFxScript.spawn_world(tree, "lanet_burst", global_position, 50, FPS, size)
	var brand: Sprite2D = BuyucuFxScript.spawn_world(tree, "lanet_brand", global_position + Vector2(0.0, BRAND_DROP * BuyucuFxScript.PX * size), 0, FPS, size)
	GroundSlotScript.place(brand)
	var b: Array = BounceScript.bulge(p0, global_position)
	_n = b[0]
	_amp = b[1]


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= THREAD_LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var px: float = BuyucuFxScript.PX
	var pal: Array[Color] = BuyucuFxScript.HEX
	var k: float = elapsed / THREAD_LIFE
	var p1: Vector2 = global_position
	var s := Vector2(px, px)
	for q in range(40):
		var t: float = float(q) / 39.0
		if t < k or (q % 2 == 1 and k > 0.4):
			continue
		var w: Vector2 = p0.lerp(p1, t) + _n * sin(PI * t) * _amp
		draw_rect(Rect2(w - p1 - s * 0.5, s), pal[3] if q % 3 else pal[2])
