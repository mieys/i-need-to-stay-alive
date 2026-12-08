extends RefCounted


const TILES := preload("res://assets/fx/lightning_staff/bolt_tiles.png")
const TILE_W := 24.0
const TILE_H := 15.0
const MID := 7.0
const VARIANTS := 6


static func reroll(count: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(maxi(count, 1))
	for i in range(out.size()):
		out[i] = randi() % VARIANTS + (VARIANTS if randf() < 0.5 else 0)
	return out


static func tile_count(from: Vector2, to: Vector2) -> int:
	return int(ceil(from.distance_to(to) / TILE_W))


static func draw(ci: CanvasItem, from: Vector2, to: Vector2, tiles: PackedInt32Array, tint: Color = Color.WHITE) -> void:
	var length: float = from.distance_to(to)
	if length < 1.0 or tiles.is_empty():
		return
	var dir: Vector2 = (to - from) / length
	var angle: float = dir.angle()
	var n: int = int(ceil(length / TILE_W))
	for i in range(n):
		var start: Vector2 = from + dir * (TILE_W * i)
		var w: float = minf(TILE_W, length - TILE_W * i)
		var code: int = tiles[i % tiles.size()]
		var variant: int = code % VARIANTS
		var flip: float = -1.0 if code >= VARIANTS else 1.0
		ci.draw_set_transform(start, angle, Vector2(1.0, flip))
		ci.draw_texture_rect_region(TILES, Rect2(0.0, -MID, w, TILE_H), Rect2(variant * TILE_W, 0.0, w, TILE_H), tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
