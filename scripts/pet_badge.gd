extends RefCounted


const PetCatalog := preload("res://scripts/pet_catalog.gd")
const PortraitFace := preload("res://scripts/portrait_face.gd")
const BG_DIR := "res://assets/ui/pet_bg/"
const BG_SIZE := 28

static var _cache: Dictionary = {}


static func background(key: String, n: int = BG_SIZE) -> Texture2D:
	n = clampi(n, 1, BG_SIZE)
	var ck: String = "%s_%d" % [key, n]
	if _cache.has(ck):
		return _cache[ck]
	var path: String = BG_DIR + key + ".png"
	var out: Texture2D = null
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path) as Texture2D
		if tex and n == BG_SIZE:
			out = tex
		elif tex:
			var at := AtlasTexture.new()
			at.atlas = tex
			var o: int = (BG_SIZE - n) / 2
			at.region = Rect2(o, o, n, n)
			out = at
	_cache[ck] = out
	return out


static func has_background(key: String) -> bool:
	return background(key) != null


static func fit(bw: float) -> Vector2i:
	var k: int = maxi(1, ceili(bw / float(BG_SIZE)))
	return Vector2i(k, mini(BG_SIZE, int(floorf(bw / float(k)))))


static func pet_scale(tex: Texture2D, side: float) -> float:
	var ts: Vector2 = tex.get_size()
	var m: float = maxf(ts.x, ts.y)
	return maxf(1.0, floorf(side / m)) if m <= side else side / m


static func box(key: String, bw: float, dim: bool = false) -> Control:
	var f: Vector2i = fit(bw)
	var side: float = float(f.x * f.y)
	var b := Control.new()
	b.custom_minimum_size = Vector2(side, side)
	b.clip_contents = true
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: Texture2D = background(key, f.y)
	if bg:
		var tb := TextureRect.new()
		tb.texture = bg
		tb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tb.stretch_mode = TextureRect.STRETCH_SCALE
		tb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tb.set_anchors_preset(Control.PRESET_FULL_RECT)
		tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tb)
	var tex: Texture2D = PetCatalog.icon(key)
	if tex:
		var s: float = pet_scale(tex, side)
		var sz: Vector2 = (tex.get_size() * s).floor()
		var tp := TextureRect.new()
		tp.texture = tex
		tp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tp.stretch_mode = TextureRect.STRETCH_SCALE
		tp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tp.position = ((Vector2(side, side) - sz) * 0.5).floor()
		tp.size = sz
		b.add_child(tp)
	if dim:
		b.modulate = Color(0.45, 0.45, 0.5, 1.0)
	return b


static func icon(key: String, bw: float, dim: bool = false) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.custom_minimum_size = Vector2(bw, bw)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(box(key, bw, dim))
	return cc


static func framed_icon(key: String, total: float, frame_px: float = 1.0, dim: bool = false) -> CenterContainer:
	var t: float = maxf(1.0, roundf(frame_px))
	var b: Control = box(key, total - 8.0 * t)
	return PortraitFace.wrap_framed(b, b.custom_minimum_size, t, dim)
