extends RefCounted
## Mavi Küre (Yin Yang) efekt yardımcıları, madde 1136: prototip `tools/proto_20261210/kure_efekt` B "Yıldız Tozu".
## Piksel ızgarası 0,903 dünya px (staff_tip_fx TEXEL ile aynı). Çizimler küresel koordinatta:
## çizen düğüm `_draw` başında `draw_set_transform_matrix(get_global_transform().affine_inverse())` çağırır.

const PX := 0.903
const W := Color(1.0, 1.0, 1.0)
const C0 := Color(0.91, 0.984, 1.0)
const C1 := Color(0.682, 0.918, 1.0)
const C2 := Color(0.361, 0.784, 1.0)
const C3 := Color(0.165, 0.561, 0.878)
const Z := 60
const DUST_NAME := &"YildizTozuDust"
const GLOW_CELLS := 10
const DOT := 0
const TWINKLE := 1
const PETAL := 2
const MOTE := 3

static var _glow_tex: ImageTexture = null
static var _add_mat: CanvasItemMaterial = null
static var _dust: Node2D = null
static var _dust_script: GDScript = null


static func grid(v: Vector2) -> Vector2i:
	return Vector2i(floori(v.x / PX), floori(v.y / PX))


static func cell(ci: CanvasItem, x: int, y: int, col: Color, a: float = 1.0) -> void:
	if a <= 0.02:
		return
	ci.draw_rect(Rect2(x * PX, y * PX, PX, PX), Color(col.r, col.g, col.b, col.a * minf(a, 1.0)))


static func plus(ci: CanvasItem, x: int, y: int, i: int, col: Color, a: float = 1.0) -> void:
	cell(ci, x + i, y, col, a)
	cell(ci, x - i, y, col, a)
	cell(ci, x, y + i, col, a)
	cell(ci, x, y - i, col, a)


static func cross(ci: CanvasItem, x: int, y: int, i: int, col: Color, a: float = 1.0) -> void:
	cell(ci, x + i, y + i, col, a)
	cell(ci, x - i, y - i, col, a)
	cell(ci, x + i, y - i, col, a)
	cell(ci, x - i, y + i, col, a)


## Dönen dört kollu yıldız (saniyede 16 kez artı <-> çarpı); n = kol boyu (küçük 2, büyük 3).
static func star(ci: CanvasItem, at: Vector2, t: float, n: int, a: float = 1.0) -> void:
	var g := grid(at)
	cell(ci, g.x, g.y, W, a)
	plus(ci, g.x, g.y, 1, C0, a)
	if int(t * 16.0) % 2 == 0:
		for i in range(2, n + 2):
			plus(ci, g.x, g.y, i, C1 if i < n + 1 else C2, a)
	else:
		for i in range(1, n + 1):
			cross(ci, g.x, g.y, i, C1 if i == 1 else C2, a)


## Doğup sönen ışıltı: kollar sin(pi*u) ile uzar kısalır.
static func twinkle(ci: CanvasItem, at: Vector2, u: float, big: bool, a: float = 1.0) -> void:
	var g := grid(at)
	var n: int = roundi(sin(PI * clampf(u, 0.0, 1.0)) * (3.0 if big else 2.0))
	cell(ci, g.x, g.y, W, a)
	var cols: Array[Color] = [C0, C1, C2]
	for i in range(1, n + 1):
		plus(ci, g.x, g.y, i, cols[i - 1], a)


static func glow_texture() -> ImageTexture:
	if _glow_tex == null:
		var n: int = GLOW_CELLS * 2 + 1
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in range(n):
			for x in range(n):
				var d: float = Vector2(x - GLOW_CELLS, y - GLOW_CELLS).length() / float(GLOW_CELLS)
				var v: float = 1.0 - d
				var b: float = 0.0 if v <= 0.0 else (1.0 if v > 0.66 else (0.6 if v > 0.33 else 0.28))
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, b))
		_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


static func add_material() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat


## Kademeli (3 bant) toplamalı ışık; `set_glow` ile her karede yeri / boyu / rengi verilir.
static func make_glow(parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = glow_texture()
	s.material = add_material()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.top_level = true
	parent.add_child(s)
	return s


static func set_glow(s: Sprite2D, at: Vector2, radius: float, col: Color, a: float) -> void:
	if s == null or not is_instance_valid(s):
		return
	s.visible = a > 0.01 and radius > 0.5
	if not s.visible:
		return
	s.global_position = at
	s.global_rotation = 0.0
	s.global_scale = Vector2.ONE * radius / float(GLOW_CELLS)
	s.modulate = Color(col.r, col.g, col.b, a)


## Sahnede tek ortak toz düğümü (yıldız izi, ışıltılar, taç yaprakları).
static func dust(tree: SceneTree) -> Node2D:
	if _dust != null and is_instance_valid(_dust) and not _dust.is_queued_for_deletion():
		return _dust
	if tree == null or tree.current_scene == null:
		return null
	var found: Node = tree.current_scene.get_node_or_null(NodePath(DUST_NAME))
	if found is Node2D and found.has_method("add"):
		_dust = found
		return _dust
	if _dust_script == null:
		_dust_script = load("res://scripts/yildiz_tozu_dust.gd")
	var d: Node2D = _dust_script.new()
	d.name = DUST_NAME
	tree.current_scene.add_child.call_deferred(d)
	_dust = d
	return d


static func emit(tree: SceneTree, p: Dictionary) -> void:
	var d: Node2D = dust(tree)
	if d != null:
		d.call("add", p)
