extends Control


const TEX: Texture2D = preload("res://assets/ui/ana_menu/logo_potpourri_yazi.png")
const BACK: Texture2D = preload("res://assets/ui/ana_menu/logo_potpourri_arka.png")
const FRONT: Texture2D = preload("res://assets/ui/ana_menu/logo_potpourri_on.png")
const K := 3.0
const LETTER_W: Array[int] = [12, 12, 12, 12, 12, 12, 12, 12, 10]
const GAP := 1
const PAD := 28
const AMP_ART := 1.0
const CYCLE := 5.5
const EVENT_AT := 0.8
const GLOW_LEN := 0.42
const GLOW_SEQ: Array[int] = [1, 2, 2, 2, 1]
const GLOW_ARM_MIX := 0.6
const WAVE_AT := 0.25
const WAVE_STEP := 0.055
const WAVE_LEN := 0.17
const SPARK_AFTER := 0.07
const SPARK_GAP := 0.1
const SPARK_STEP := 0.05
const SPARK_SEQ: Array[int] = [4, 4, 3, 2, 1, 0, -1, -1, -1, -1, 0, 1, 2]
const SPARK_REST := 5
const SPARK_KEEP: Array[float] = [0.0, 0.4, 0.7, 1.0, 1.0]
const SPARK_BOOST := 1.2
const SPARK_CORE := 0.65
const SPARK_FLASH := 0.45

static var _sparks: Array[Dictionary] = []
static var _glow: Array[Texture2D] = []
static var _glow_img: Array[Image] = []

var _t: float = 0.0
var _cols: Array[Vector2i] = []
var _offs: PackedFloat32Array = PackedFloat32Array()
var _state: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var x := PAD
	var total := PAD * 2 + GAP * (LETTER_W.size() - 1)
	for w: int in LETTER_W:
		total += w
	if total == TEX.get_width():
		for w: int in LETTER_W:
			_cols.append(Vector2i(x, w))
			x += w + GAP
	else:
		push_warning("potpourri_logo: doku genişliği %d, beklenen %d - harf dilimleri devre dışı" % [TEX.get_width(), total])
		_cols.append(Vector2i(0, TEX.get_width()))
	_offs = letter_offsets(0.0, _cols.size())
	_state = extra_state(0.0)
	custom_minimum_size = Vector2(TEX.get_width(), TEX.get_height() + AMP_ART * 2.0) * K


static func art_top() -> float:
	return AMP_ART * K


static func _event_time(t: float) -> float:
	return fmod(t, CYCLE) - EVENT_AT


static func letter_offsets(t: float, count: int = LETTER_W.size()) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(count)
	if count < 2:
		return out
	var e: float = _event_time(t) - WAVE_AT
	for i in count:
		var local: float = e - i * WAVE_STEP
		out[i] = -AMP_ART * K if local >= 0.0 and local < WAVE_LEN else 0.0
	return out


static func extra_state(t: float) -> PackedInt32Array:
	var e: float = _event_time(t)
	var glow: bool = e >= 0.0 and e < GLOW_LEN
	var glint: int = GLOW_SEQ[mini(int(e / GLOW_LEN * GLOW_SEQ.size()), GLOW_SEQ.size() - 1)] if glow else 0
	var out := PackedInt32Array([-1 if glow else 0, glint])
	var list: Array[Dictionary] = sparks()
	var start: float = WAVE_AT + LETTER_W.size() * WAVE_STEP + SPARK_AFTER
	for i in list.size():
		var local: float = e - start - int(list[i]["order"]) * SPARK_GAP
		var step: int = floori(local / SPARK_STEP)
		out.append(SPARK_SEQ[step] if step >= 0 and step < SPARK_SEQ.size() else SPARK_REST)
	return out


static func _readable(tex: Texture2D) -> Image:
	var img: Image = tex.get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


static func spark_frame(spark: Dictionary, code: int, as_image: bool = false) -> Variant:
	return spark["images" if as_image else "textures"][code]


static func staff_glow(level: int, as_image: bool = false) -> Variant:
	if _glow_img.is_empty():
		var base: Image = _readable(BACK)
		var hot := Vector2i.ZERO
		var best := -1.0
		for y in base.get_height():
			for x in base.get_width():
				var col: Color = base.get_pixel(x, y)
				if col.a > 0.0 and col.get_luminance() > best:
					best = col.get_luminance()
					hot = Vector2i(x, y)
		for arms: bool in [false, true]:
			var img: Image = base.duplicate()
			img.set_pixelv(hot, Color.WHITE)
			if arms:
				for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					var p: Vector2i = hot + d
					var col: Color = img.get_pixelv(p)
					img.set_pixelv(p, col.lerp(Color(1, 1, 1, col.a), GLOW_ARM_MIX))
			_glow_img.append(img)
			_glow.append(ImageTexture.create_from_image(img))
	return _glow_img[level - 1] if as_image else _glow[level - 1]


static func sparks() -> Array[Dictionary]:
	if not _sparks.is_empty():
		return _sparks
	var img: Image = _readable(FRONT)
	for cells: Array[Vector2i] in _clusters(img):
		_sparks.append(_spark(img, cells))
	var xs: Array[int] = []
	for s: Dictionary in _sparks:
		xs.append(s["pos"].x)
	xs.sort()
	for s: Dictionary in _sparks:
		s["order"] = xs.find(s["pos"].x)
	return _sparks


static func _clusters(img: Image) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for y in img.get_height():
		for x in img.get_width():
			var start := Vector2i(x, y)
			if seen.has(start) or img.get_pixelv(start).a <= 0.0:
				continue
			var cells: Array[Vector2i] = [start]
			seen[start] = true
			var head := 0
			while head < cells.size():
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var nb: Vector2i = cells[head] + Vector2i(dx, dy)
						if nb.x < 0 or nb.y < 0 or nb.x >= img.get_width() or nb.y >= img.get_height():
							continue
						if seen.has(nb) or img.get_pixelv(nb).a <= 0.0:
							continue
						seen[nb] = true
						cells.append(nb)
				head += 1
			out.append(cells)
	return out


static func _spark(img: Image, cells: Array[Vector2i]) -> Dictionary:
	var rect := Rect2i(cells[0], Vector2i.ONE)
	for c: Vector2i in cells:
		rect = rect.expand(c).expand(c + Vector2i.ONE)
	var mid: Vector2 = Vector2(rect.size - Vector2i.ONE) * 0.5
	var reach := 0.0
	var near := INF
	for c: Vector2i in cells:
		var d: Vector2 = (Vector2(c - rect.position) - mid).abs()
		reach = maxf(reach, d.x + d.y)
		near = minf(near, d.x + d.y)
	var core: float = maxf(reach * 0.25, near)
	var images: Array[Image] = []
	var textures: Array[Texture2D] = []
	for level in SPARK_KEEP.size() + 1:
		var frame: Image = Image.create_empty(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
		var flash: bool = level == SPARK_KEEP.size() - 1
		for c: Vector2i in cells:
			var d: Vector2 = (Vector2(c - rect.position) - mid).abs()
			var dist: float = d.x + d.y
			var col: Color = img.get_pixelv(c)
			if level < SPARK_REST:
				if dist > maxf(reach * SPARK_KEEP[level], near):
					continue
				col.s = minf(col.s * SPARK_BOOST, 1.0)
				col.v = minf(col.v * SPARK_BOOST + 0.08, 1.0)
				if flash:
					col = col.lerp(Color(1, 1, 1, col.a), SPARK_FLASH)
				if dist <= core:
					col = col.lerp(Color(1, 1, 1, col.a), 1.0 if flash else SPARK_CORE)
			frame.set_pixelv(c - rect.position, col)
		images.append(frame)
		textures.append(ImageTexture.create_from_image(frame))
	return {"pos": rect.position, "images": images, "textures": textures}


func _anim_on() -> bool:
	var ui: Node = get_node_or_null("/root/UISound") if is_inside_tree() else null
	return ui == null or bool(ui.get("ui_anim_enabled"))


func _process(delta: float) -> void:
	if not _anim_on():
		if _t != 0.0:
			_t = 0.0
			_offs = letter_offsets(0.0, _cols.size())
			_state = extra_state(0.0)
			queue_redraw()
		return
	_t = fmod(_t + delta, CYCLE)
	var offs: PackedFloat32Array = letter_offsets(_t, _cols.size())
	var state: PackedInt32Array = extra_state(_t)
	if offs != _offs or state != _state:
		_offs = offs
		_state = state
		queue_redraw()


func _draw() -> void:
	var h: float = TEX.get_height()
	var full := Rect2(Vector2(0.0, art_top()), TEX.get_size() * K)
	var staff: Texture2D = staff_glow(_state[1]) if _state[1] > 0 else BACK
	draw_texture_rect(staff, Rect2(full.position + Vector2(0.0, _state[0] * K), full.size), false)
	for i in _cols.size():
		var c: Vector2i = _cols[i]
		draw_texture_rect_region(TEX, Rect2(c.x * K, art_top() + _offs[i], c.y * K, h * K), Rect2(c.x, 0, c.y, h))
	var list: Array[Dictionary] = sparks()
	for i in list.size():
		var code: int = _state[i + 2]
		if code < 0:
			continue
		var tex: Texture2D = spark_frame(list[i], code)
		draw_texture_rect(tex, Rect2(full.position + Vector2(list[i]["pos"]) * K, tex.get_size() * K), false)
