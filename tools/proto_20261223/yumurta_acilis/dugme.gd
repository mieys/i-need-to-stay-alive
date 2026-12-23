extends "res://scripts/plank_button.gd"

const DK := preload("res://scripts/menu_dark_kit.gd")


func _content_width() -> float:
	if disabled:
		return _text_w(caption, int(32.0 * _u))
	var w: float = _text_w(caption, _fs())
	if gold:
		return w
	return w + 18.0 * _u + 46.0 * _u + 9.0 * _u + _text_w(str(price), int(27.0 * _u), NUM_FONT)


func _draw_content(mid: float, _hot_now: bool) -> void:
	var x: float = roundf((size.x - _content_width()) * 0.5)
	var base: float = mid + 12.0 * _u
	_emboss(Vector2(x, base), HT.EMBOSS_GOLD if gold else HT.EMBOSS_CREAM)
	if gold:
		return
	x += _text_w(caption, _fs()) + 18.0 * _u
	var h: float = 46.0 * _u
	DK.ShardIcon.paint(self, Vector2(roundf(x), roundf(mid - h * 0.5)), h)
	_outlined(NUM_FONT, Vector2(roundf(x + h + 9.0 * _u), mid + 10.0 * _u), str(price), int(27.0 * _u), HT.PRICE)
