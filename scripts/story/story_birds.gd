extends Node2D
class_name StoryBirds


const PixelDraw := preload("res://scripts/pixel_draw.gd")
const GULL: Texture2D = preload("res://assets/story/kuslar/marti.png")
const SPARROW: Texture2D = preload("res://assets/story/kuslar/serce.png")
const ROBIN: Texture2D = preload("res://assets/story/kuslar/kizilgerdan.png")
const CROW: Texture2D = preload("res://assets/story/kuslar/karga.png")

const CELL := 32.0
const FEET_ART := 25.0
const ROW_LEFT := 0
const ROW_UP := 1
const ROW_DOWN := 2
const ROW_RIGHT := 3
const ROW_SIT_LEFT := 4
const ROW_SIT_RIGHT := 7
const FLAP: Array[int] = [0, 1, 2, 1]
const GLIDE_COL := 1
const LIFE := 26.0
const LIFT := 26.0
const LAUNCH_SECONDS := 0.9
const HOP_SECONDS := 0.2
const HOP_HEIGHT := 4.0
const BIG_WINGS := {"size": 0.8, "fps": 8.0, "beats": Vector2(3.0, 6.0), "glide": Vector2(0.7, 1.7), "sink": 2.0}
const SMALL_WINGS := {"size": 0.66, "fps": 15.0, "beats": Vector2(4.0, 8.0), "glide": Vector2(0.12, 0.26), "sink": 9.0}
const SHADOW_EDGE := Color(0.0, 0.0, 0.0, 0.16)
const SHADOW_CORE := Color(0.0, 0.0, 0.0, 0.24)

enum { SIT, FLY }

var _birds: Array[Dictionary] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 70


func _new_bird(tex: Texture2D, at: Vector2, state: int) -> Dictionary:
	var wings: Dictionary = BIG_WINGS if tex == GULL or tex == CROW else SMALL_WINGS
	var b: Dictionary = {"tex": tex, "p": at, "state": state, "v": Vector2.ZERO, "wings": wings, "beat": randf() * 4.0, "left": 0.0,
			"glide": 0.0, "fall": 0.0, "age": 0.0, "wait": 0.0, "right": randf() < 0.5, "col": 0, "idle": randf_range(0.1, 1.2), "hop": 0.0, "hop_v": Vector2.ZERO}
	b["left"] = randf_range(0.0, (wings["beats"] as Vector2).y) * 4.0
	_birds.append(b)
	return b


func flock(tex: Texture2D, lead: Vector2, count: int, velocity: Vector2, spread: Vector2) -> void:
	for i in count:
		var rank: float = ceilf(float(i) * 0.5)
		var arm: float = -1.0 if i % 2 == 0 else 1.0
		var spot := Vector2(-signf(velocity.x) * rank * spread.x + randf_range(-3.0, 3.0), arm * rank * spread.y + randf_range(-2.0, 2.0))
		var b: Dictionary = _new_bird(tex, lead + spot, FLY)
		b["v"] = velocity
		b["age"] = LAUNCH_SECONDS


func settle(kinds: Array[Texture2D], spots: PackedVector2Array) -> void:
	for i in spots.size():
		_new_bird(kinds[i % kinds.size()], spots[i], SIT)


func startle(velocity: Vector2, spread_seconds: float = 0.5) -> void:
	for b: Dictionary in _birds:
		if b["state"] == SIT and b["v"] == Vector2.ZERO:
			b["v"] = velocity * randf_range(0.85, 1.15) + Vector2(0.0, randf_range(-8.0, 8.0))
			b["wait"] = randf_range(0.0, spread_seconds)


func count_sitting() -> int:
	return _birds.filter(func(b: Dictionary) -> bool: return b["state"] == SIT).size()


func _process(delta: float) -> void:
	if _birds.is_empty():
		return
	for i in range(_birds.size() - 1, -1, -1):
		var b: Dictionary = _birds[i]
		if b["state"] == SIT:
			_tick_sit(b, delta)
		else:
			_tick_fly(b, delta)
			if float(b["age"]) > LIFE:
				_birds.remove_at(i)
	queue_redraw()


func _tick_sit(b: Dictionary, delta: float) -> void:
	if b["v"] != Vector2.ZERO:
		b["wait"] = float(b["wait"]) - delta
		if float(b["wait"]) <= 0.0:
			b["state"] = FLY
			b["age"] = 0.0
			b["beat"] = 0.0
			b["left"] = (b["wings"]["beats"] as Vector2).y * 4.0
			return
	if float(b["hop"]) > 0.0:
		b["hop"] = maxf(0.0, float(b["hop"]) - delta)
		b["p"] = (b["p"] as Vector2) + (b["hop_v"] as Vector2) * delta
		return
	b["idle"] = float(b["idle"]) - delta
	if float(b["idle"]) > 0.0:
		return
	if int(b["col"]) > 0:
		b["col"] = (int(b["col"]) + 1) % 3
		b["idle"] = 0.16 if int(b["col"]) > 0 else randf_range(0.3, 1.1)
	elif randf() < 0.55:
		b["col"] = 1
		b["idle"] = 0.16
	elif randf() < 0.6:
		b["right"] = randf() < 0.5
		b["hop"] = HOP_SECONDS
		b["hop_v"] = Vector2(26.0 if b["right"] else -26.0, randf_range(-8.0, 8.0))
		b["idle"] = randf_range(0.25, 0.8)
	else:
		b["right"] = not b["right"]
		b["idle"] = randf_range(0.4, 1.0)


func _tick_fly(b: Dictionary, delta: float) -> void:
	var wings: Dictionary = b["wings"]
	b["age"] = float(b["age"]) + delta
	var up: float = clampf(float(b["age"]) / LAUNCH_SECONDS, 0.0, 1.0)
	var v: Vector2 = (b["v"] as Vector2) * lerpf(0.3, 1.0, up) - Vector2(0.0, LIFT * (1.0 - up))
	if float(b["glide"]) > 0.0:
		b["glide"] = float(b["glide"]) - delta
		b["fall"] = move_toward(float(b["fall"]), float(wings["sink"]), delta * 14.0)
		if float(b["glide"]) <= 0.0:
			b["left"] = roundf(randf_range((wings["beats"] as Vector2).x, (wings["beats"] as Vector2).y)) * 4.0
			b["beat"] = 1.0
	else:
		var step: float = float(wings["fps"]) * lerpf(1.7, 1.0, up) * delta
		b["beat"] = float(b["beat"]) + step
		b["left"] = float(b["left"]) - step
		b["fall"] = move_toward(float(b["fall"]), -float(wings["sink"]) * 0.6, delta * 18.0)
		if float(b["left"]) <= 0.0 and up >= 1.0 and FLAP[int(b["beat"]) % FLAP.size()] == GLIDE_COL:
			b["glide"] = randf_range((wings["glide"] as Vector2).x, (wings["glide"] as Vector2).y)
	b["p"] = (b["p"] as Vector2) + (v + Vector2(0.0, float(b["fall"]))) * delta


func _row(v: Vector2) -> int:
	if absf(v.x) >= absf(v.y) * 0.8:
		return ROW_RIGHT if v.x > 0.0 else ROW_LEFT
	return ROW_DOWN if v.y > 0.0 else ROW_UP


func _draw() -> void:
	for b: Dictionary in _birds:
		if b["state"] == SIT:
			PixelDraw.ground_shadow(self, b["p"], Vector2(7.5, 2.6) * float(b["wings"]["size"]), SHADOW_EDGE, SHADOW_CORE)
	for b: Dictionary in _birds:
		var p: Vector2 = b["p"]
		var row: int = ROW_SIT_RIGHT if b["right"] else ROW_SIT_LEFT
		var col: int = int(b["col"])
		var top: float = -FEET_ART
		if b["state"] == FLY:
			row = _row(b["v"])
			col = GLIDE_COL if float(b["glide"]) > 0.0 else FLAP[int(b["beat"]) % FLAP.size()]
			top = -lerpf(FEET_ART, CELL * 0.5, clampf(float(b["age"]) / LAUNCH_SECONDS, 0.0, 1.0))
		elif float(b["hop"]) > 0.0:
			p.y -= sin(float(b["hop"]) / HOP_SECONDS * PI) * HOP_HEIGHT
		draw_set_transform(p, 0.0, Vector2.ONE * float(b["wings"]["size"]))
		draw_texture_rect_region(b["tex"], Rect2(-CELL * 0.5, top, CELL, CELL), Rect2(float(col) * CELL, float(row) * CELL, CELL, CELL))
	draw_set_transform(Vector2.ZERO)
