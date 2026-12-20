extends RefCounted


const BIG: Texture2D = preload("res://assets/ui/skull/skull.png")
const BIG_RED: Texture2D = preload("res://assets/ui/skull/skull_red.png")
const SMALL: Texture2D = preload("res://assets/ui/skull/skull_s.png")
const SMALL_RED: Texture2D = preload("res://assets/ui/skull/skull_s_red.png")

const BIG_SIZE := Vector2(22, 30)
const SMALL_SIZE := Vector2(11, 15)

const GHOST := Color(0.3, 0.27, 0.24, 0.6)

const STEPS: Array = [[true, 1, 15.0], [false, 1, 30.0], [false, 2, 60.0], [false, 3, 90.0], [false, 4, 120.0]]
const FIT_SLACK := 1.12

static var hell: bool = false


static func tex(red: bool = false, small: bool = false, plain: bool = false) -> Texture2D:
	red = red or (hell and not plain)
	if small:
		return SMALL_RED if red else SMALL
	return BIG_RED if red else BIG


static func pick(target_h: float) -> Array:
	var best: Array = STEPS[0]
	for st: Array in STEPS:
		if float(st[2]) <= target_h * FIT_SLACK:
			best = st
	return [best[0], int(best[1])]


static func draw(ci: CanvasItem, pos: Vector2, k: float, fill: int = 2, red: bool = false, small: bool = false,
		mod: Color = Color.WHITE, plain: bool = false) -> void:
	var t: Texture2D = tex(red, small, plain)
	var sz: Vector2 = t.get_size()
	var ghost := Color(GHOST.r * mod.r, GHOST.g * mod.g, GHOST.b * mod.b, GHOST.a * mod.a)
	if fill >= 2:
		ci.draw_texture_rect(t, Rect2(pos, sz * k), false, mod)
		return
	if fill <= 0:
		ci.draw_texture_rect(t, Rect2(pos, sz * k), false, ghost)
		return
	var left_w: float = ceilf(sz.x * 0.5)
	ci.draw_texture_rect_region(t, Rect2(pos, Vector2(left_w, sz.y) * k), Rect2(0.0, 0.0, left_w, sz.y), mod)
	ci.draw_texture_rect_region(t, Rect2(pos + Vector2(left_w * k, 0.0), Vector2(sz.x - left_w, sz.y) * k),
			Rect2(left_w, 0.0, sz.x - left_w, sz.y), ghost)


static func draw_fit(ci: CanvasItem, center: Vector2, target_h: float, fill: int = 2, red: bool = false,
		mod: Color = Color.WHITE, plain: bool = false) -> void:
	var p: Array = pick(target_h)
	var small: bool = p[0]
	var k: float = float(p[1])
	var sz: Vector2 = (SMALL_SIZE if small else BIG_SIZE) * k
	draw(ci, (center - sz * 0.5).round(), k, fill, red, small, mod, plain)
