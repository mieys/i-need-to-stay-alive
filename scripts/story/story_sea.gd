extends Node2D
class_name StorySea


const LAYERS: Array[String] = ["Su/Su altı", "Su/Su"]
const TILE := 16

var size_px: Vector2 = Vector2.ZERO


func build(harita: Node, sample: Rect2i, cols: int, rows: int, flow: Vector2) -> void:
	name = "StorySea"
	size_px = Vector2(cols, rows) * float(TILE)
	for path: String in LAYERS:
		var src: TileMapLayer = harita.get_node_or_null(path) as TileMapLayer
		if src == null:
			continue
		var pick: Array = _common_cell(src, sample)
		if pick.is_empty():
			continue
		var l := TileMapLayer.new()
		l.name = src.name
		l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		l.tile_set = src.tile_set
		l.modulate = src.modulate
		l.collision_enabled = false
		if src.material is ShaderMaterial:
			l.material = _open_sea_material(src.material as ShaderMaterial, flow)
		else:
			l.material = src.material
		for y in rows:
			for x in cols:
				l.set_cell(Vector2i(x, y), pick[0], pick[1], pick[2])
		add_child(l)


func _common_cell(src: TileMapLayer, sample: Rect2i) -> Array:
	var count: Dictionary = {}
	var best: Array = []
	var best_n: int = 0
	for y in range(sample.position.y, sample.end.y):
		for x in range(sample.position.x, sample.end.x):
			var c := Vector2i(x, y)
			var sid: int = src.get_cell_source_id(c)
			if sid < 0:
				continue
			var key: Array = [sid, src.get_cell_atlas_coords(c), src.get_cell_alternative_tile(c)]
			var n: int = int(count.get(key, 0)) + 1
			count[key] = n
			if n > best_n:
				best_n = n
				best = key
	return best


func _open_sea_material(src: ShaderMaterial, flow: Vector2) -> ShaderMaterial:
	var m: ShaderMaterial = src.duplicate() as ShaderMaterial
	var f: Vector2 = flow.normalized() * 0.5 + Vector2(0.5, 0.5)
	m.set_shader_parameter("su_mesafe", _flat(Color(1.0, 1.0, 1.0)))
	m.set_shader_parameter("su_akis", _flat(Color(f.x, f.y, 1.0)))
	return m


static func _flat(c: Color) -> ImageTexture:
	var img: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return ImageTexture.create_from_image(img)
