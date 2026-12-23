extends RefCounted


const Logo := preload("res://scripts/potpourri_logo.gd")
const RING: Texture2D = preload("res://assets/ui/acilis/yukleme_halkasi.png")
const SIZE := Vector2i(640, 360)
const SCREEN_PX := 3
const LOGO_SCALE := 1
const LOGO_TOP := 124
const RING_TOP := 185
const RING_FRAMES := 8
const RING_SIZE := 44
const RING_MSEC := 100

static var _logo: Image = null
static var _back: Image = null
static var _weapon: Image = null
static var _ring: Image = null


static func ring_frame(msec: int) -> int:
	return (msec / RING_MSEC) % RING_FRAMES


static func logo_offsets(msec: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for o: float in Logo.letter_offsets(msec / 1000.0):
		out.append(roundi(o / SCREEN_PX))
	return out


static func key_at(msec: int) -> String:
	return "%d %s %s" % [ring_frame(msec), logo_offsets(msec), Logo.extra_state(msec / 1000.0)]


static func frame(msec: int) -> Image:
	if _logo == null:
		_logo = _rgba(Logo.TEX)
		_back = _rgba(Logo.BACK)
		_weapon = _rgba(Logo.WEAPON)
		for layer: Image in [_logo, _back, _weapon]:
			layer.resize(layer.get_width() * LOGO_SCALE, layer.get_height() * LOGO_SCALE, Image.INTERPOLATE_NEAREST)
		_ring = _rgba(RING)
	var img: Image = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	var offs: PackedInt32Array = logo_offsets(msec)
	var left: int = (SIZE.x - _logo.get_width()) / 2
	var x: int = Logo.PAD
	var state: PackedInt32Array = Logo.extra_state(msec / 1000.0)
	var lift := Vector2i(0, roundi(state[0] * Logo.K / SCREEN_PX) * LOGO_SCALE)
	var staff: Image = Logo.staff_glow(state[1], true) if state[1] > 0 else _back
	img.blend_rect(staff, Rect2i(Vector2i.ZERO, staff.get_size()), Vector2i(left, LOGO_TOP) + lift)
	img.blend_rect(_weapon, Rect2i(Vector2i.ZERO, _weapon.get_size()), Vector2i(left, LOGO_TOP))
	for i in Logo.LETTER_W.size():
		var w: int = Logo.LETTER_W[i]
		var src := Rect2i(x * LOGO_SCALE, 0, w * LOGO_SCALE, _logo.get_height())
		img.blend_rect(_logo, src, Vector2i(left + src.position.x, LOGO_TOP + offs[i]))
		x += w + Logo.GAP
	var sparks: Array[Dictionary] = Logo.sparks()
	for i in sparks.size():
		var code: int = state[i + 2]
		if code < 0:
			continue
		var spark: Image = Logo.spark_frame(sparks[i], code, true)
		img.blend_rect(spark, Rect2i(Vector2i.ZERO, spark.get_size()), Vector2i(left, LOGO_TOP) + Vector2i(sparks[i]["pos"]) * LOGO_SCALE)
	var ring := Rect2i(RING_SIZE * ring_frame(msec), 0, RING_SIZE, RING_SIZE)
	img.blend_rect(_ring, ring, Vector2i((SIZE.x - RING_SIZE) / 2, RING_TOP))
	return img


static func _rgba(tex: Texture2D) -> Image:
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img
