extends RefCounted


const FRAME := Vector2i(70, 130)
const FEET := Vector2(35, 128)
const FRAME_MSEC := 150


static func dress(spr: Sprite2D, tex: Texture2D) -> void:
	spr.texture = tex
	spr.frame = 0
	spr.hframes = maxi(1, int(tex.get_width() / float(FRAME.x)))
	spr.centered = false
	spr.offset = -FEET
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func animate(spr: Sprite2D, phase: int = 0) -> void:
	if spr == null or spr.hframes <= 1:
		return
	var f: int = (Time.get_ticks_msec() / FRAME_MSEC + phase) % spr.hframes
	if spr.frame != f:
		spr.frame = f
