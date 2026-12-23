extends Control


const SHEET := preload("res://assets/pickups/gold/gold_coin.png")
const FRAMES := 5
const FRAME_PX := 16.0
const COINS := 80
const GRAVITY := 780.0
const SPREAD_TIME := 0.48
const FADE_FROM := 0.45

var _coins: Array[Dictionary] = []
var _t: float = 0.0
var _end: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in COINS:
		var side: float = randf_range(-1.0, 1.0)
		var c := {
			"at": pow(float(i) / COINS, 1.2) * SPREAD_TIME,
			"x": randf_range(-66.0, 66.0),
			"v": Vector2(signf(side) * pow(absf(side), 1.35) * randf_range(260.0, 860.0), -randf_range(0.55, 1.0) * (1080.0 - absf(side) * 380.0)),
			"life": randf_range(0.6, 1.05),
			"px": 2.0 if randf() < 0.4 else 3.0,
			"spin": randf_range(9.0, 18.0),
			"frame": randf_range(0.0, FRAMES),
		}
		_coins.append(c)
		_end = maxf(_end, float(c["at"]) + float(c["life"]))


func _process(delta: float) -> void:
	_t += minf(delta, 0.05)
	if _t >= _end:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for c in _coins:
		var z: float = _t - float(c["at"])
		var u: float = z / float(c["life"])
		if u <= 0.0 or u >= 1.0:
			continue
		var alpha: float = 1.0 - clampf((u - FADE_FROM) / (1.0 - FADE_FROM), 0.0, 1.0)
		var sz: float = FRAME_PX * float(c["px"])
		var pos: Vector2 = Vector2(float(c["x"]), 0.0) + (c["v"] as Vector2) * z + Vector2(0.0, GRAVITY * z * z)
		var f: int = int(float(c["frame"]) + z * float(c["spin"])) % FRAMES
		draw_texture_rect_region(SHEET, Rect2((pos - Vector2.ONE * sz * 0.5).round(), Vector2(sz, sz)),
				Rect2(f * FRAME_PX, 0.0, FRAME_PX, FRAME_PX), Color(1.0, 1.0, 1.0, alpha))
