extends Sprite2D


const TEX: Texture2D = preload("res://assets/map/baca_dumani.png")
const FRAMES := 6
const FRAME_SEC := 0.15
const MOUTH_IN_FRAME := Vector2(18.0, 34.0)
const MOUTH_IN_TILE := Vector2(7.5, 16.0)
const CHIMNEY_ATLAS := Vector2i(6, 0)
const CHIMNEY_TEX_PART := "Hamam ev/Exterrior_objects"
const ROOF_LAYER := "ev/Ev Çatı 1"
const SMOKE_Z := 4
const SELF_PATH := "res://scripts/baca_dumani.gd"

var _t: float = 0.0


static func attach_to_map(harita: Node) -> Sprite2D:
	if harita == null:
		return null
	var layer: TileMapLayer = harita.get_node_or_null(ROOF_LAYER) as TileMapLayer
	if layer == null or layer.tile_set == null or layer.get_parent() == null:
		return null
	for cell: Vector2i in layer.get_used_cells():
		if layer.get_cell_atlas_coords(cell) != CHIMNEY_ATLAS:
			continue
		var src: TileSetAtlasSource = layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
		if src == null or src.texture == null or not src.texture.resource_path.contains(CHIMNEY_TEX_PART):
			continue
		var smoke: Sprite2D = (load(SELF_PATH) as GDScript).new()
		var parent: Node2D = layer.get_parent() as Node2D
		parent.add_child(smoke)
		var half: Vector2 = Vector2(layer.tile_set.tile_size) * 0.5
		var mouth_global: Vector2 = layer.to_global(layer.map_to_local(cell) - half + MOUTH_IN_TILE)
		smoke.position = parent.to_local(mouth_global) - MOUTH_IN_FRAME
		return smoke
	return null


func _init() -> void:
	name = "BacaDumani"
	texture = TEX
	hframes = FRAMES
	centered = false
	z_index = SMOKE_Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modulate = Color(1.0, 1.0, 1.0, 0.85)


func _process(delta: float) -> void:
	_t = fmod(_t + delta, FRAME_SEC * FRAMES)
	var f: int = int(_t / FRAME_SEC) % FRAMES
	if f != frame:
		frame = f
