extends RefCounted


const Logo := preload("res://scripts/potpourri_logo.gd")
const RING: Texture2D = preload("res://assets/ui/acilis/yukleme_halkasi.png")
const SIZE := Vector2i(640, 360)
const SCREEN_PX := 3
const LOGO_SCALE := 2
const LOGO_TOP := 133
const RING_TOP := 185
const RING_FRAMES := 8
const RING_SIZE := 44
const RING_MSEC := 100

static var _logo: Image = null
static var _ring: Image = null


static func ring_frame(msec: int) -> int:
	return (msec / RING_MSEC) % RING_FRAMES


static func logo_offsets(msec: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var t: float = fmod(msec / 1000.0, Logo.PERIOD)
	for i in Logo.LETTER_W.size():
		var o: float = snappedf(sin(TAU * t / Logo.PERIOD - float(i) * Logo.PHASE) * Logo.AMP_ART * Logo.K, Logo.STEP_PX)
		out.append(roundi(o / SCREEN_PX))
	return out


static func key_at(msec: int) -> String:
	return "%d %s" % [ring_frame(msec), logo_offsets(msec)]


static func frame(msec: int) -> Image:
	if _logo == null:
		_logo = _rgba(Logo.TEX)
		_logo.resize(_logo.get_width() * LOGO_SCALE, _logo.get_height() * LOGO_SCALE, Image.INTERPOLATE_NEAREST)
		_ring = _rgba(RING)
	var img: Image = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	var offs: PackedInt32Array = logo_offsets(msec)
	var left: int = (SIZE.x - _logo.get_width()) / 2
	var x: int = Logo.PAD
	for i in Logo.LETTER_W.size():
		var w: int = Logo.LETTER_W[i]
		var src := Rect2i((x - 1) * LOGO_SCALE, 0, (w + 2) * LOGO_SCALE, _logo.get_height())
		img.blend_rect(_logo, src, Vector2i(left + src.position.x, LOGO_TOP + offs[i]))
		x += w + Logo.GAP
	var ring := Rect2i(RING_SIZE * ring_frame(msec), 0, RING_SIZE, RING_SIZE)
	img.blend_rect(_ring, ring, Vector2i((SIZE.x - RING_SIZE) / 2, RING_TOP))
	return img


static func _rgba(tex: Texture2D) -> Image:
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img
