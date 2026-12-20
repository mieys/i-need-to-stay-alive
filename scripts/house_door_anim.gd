extends Node2D
class_name HouseDoorAnim

const FRAMES := 4
const FRAME_TIME := 0.075
const SORT_SLACK := 0.05
const SFX_OPEN: AudioStream = preload("res://assets/audio/ev_kapi/kapi_acilis.ogg")
const SFX_CLOSE: AudioStream = preload("res://assets/audio/ev_kapi/kapi_kapanis.ogg")
const SFX_DB := -4.0
const SFX_LOCAL_DB := -6.0
const SFX_MAX_DISTANCE := 900.0
const STRIPS := {
	"Exterrior_objects.png": ["res://assets/map/ev_kapi/hamam.png", Vector2i(4, 5)],
	"Exterior_house.png": ["res://assets/map/ev_kapi/koy.png", Vector2i(14, 11)],
	"Avci_ev_dis.png": ["res://assets/map/ev_kapi/avci.png", Vector2i(6, 6)],
	"Col_ev_dis.png": ["res://assets/map/ev_kapi/col.png", Vector2i(5, 4)],
}

static var _masked_cache: Dictionary = {}

var frame: int = 0
var _target: int = 0
var _acc: float = 0.0
var _stay_left: float = 0.0
var _sprite: Sprite2D = null
var _layer: TileMapLayer = null
var _sorted: bool = false
var _top_left: Vector2 = Vector2.ZERO
var _local_sfx: bool = false
var last_sfx: String = ""


static func strip_for(layer: TileMapLayer) -> Dictionary:
	if layer == null or layer.tile_set == null:
		return {}
	var cells: Array[Vector2i] = layer.get_used_cells()
	if cells.is_empty():
		return {}
	var lo: Vector2i = cells[0]
	var hi: Vector2i = cells[0]
	for c: Vector2i in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	if not cells.has(lo):
		return {}
	var src := layer.tile_set.get_source(layer.get_cell_source_id(lo)) as TileSetAtlasSource
	if src == null or src.texture == null:
		return {}
	var key: String = src.texture.resource_path.get_file()
	if not STRIPS.has(key) or layer.get_cell_atlas_coords(lo) != STRIPS[key][1]:
		return {}
	var tex: Texture2D = load(STRIPS[key][0]) as Texture2D
	if tex == null:
		return {}
	var ts := Vector2(layer.tile_set.tile_size)
	var size := Vector2(hi - lo + Vector2i.ONE) * ts
	if not tex.get_size().is_equal_approx(Vector2(size.x * FRAMES, size.y)):
		return {}
	return {"texture": masked_strip(tex, Vector2i(size)), "top_left": layer.to_global(layer.map_to_local(lo) - ts * 0.5), "size": size}


static func masked_strip(tex: Texture2D, frame_size: Vector2i) -> Texture2D:
	var key: String = tex.resource_path
	if _masked_cache.has(key) and is_instance_valid(_masked_cache[key]):
		return _masked_cache[key]
	var img: Image = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for f in range(1, FRAMES):
		var ox: int = f * frame_size.x
		for y in range(frame_size.y):
			for x in range(frame_size.x):
				if img.get_pixel(ox + x, y) == img.get_pixel(x, y):
					img.set_pixel(ox + x, y, Color(0.0, 0.0, 0.0, 0.0))
	var out := ImageTexture.create_from_image(img)
	_masked_cache[key] = out
	return out


static func create(layer: TileMapLayer, host: Node) -> HouseDoorAnim:
	var info: Dictionary = strip_for(layer)
	if info.is_empty() or host == null:
		return null
	var door := HouseDoorAnim.new()
	door.name = "HouseDoorAnim"
	door._layer = layer
	door.visible = false
	door.set_meta("_foot_visual", door)
	door.set_meta("_foot_local", 0.0)
	host.add_child(door)
	var top_left: Vector2 = info["top_left"]
	var size: Vector2 = info["size"]
	door._top_left = top_left
	door.global_position = Vector2(top_left.x, top_left.y + size.y)
	var s := Sprite2D.new()
	s.texture = info["texture"]
	s.hframes = FRAMES
	s.centered = false
	s.texture_filter = layer.texture_filter
	s.light_mask = layer.light_mask
	door.add_child(s)
	s.global_position = top_left
	door._sprite = s
	door.z_index = layer.z_index
	door.add_to_group("ysort_props")
	return door


func open_duration() -> float:
	return float(FRAMES - 1) * FRAME_TIME


func open(stay: float, local: bool = false) -> void:
	_prepare()
	_local_sfx = local
	if _target == 0:
		_sfx(SFX_OPEN, "open")
	_target = FRAMES - 1
	_stay_left = stay
	set_process(true)


func open_now(stay: float, local: bool = false) -> void:
	_prepare()
	_local_sfx = local
	if _target == 0:
		_sfx(SFX_OPEN, "open")
	_set_frame(FRAMES - 1)
	_target = FRAMES - 1
	_stay_left = stay
	set_process(true)


func is_closed() -> bool:
	return frame == 0 and _target == 0


func _prepare() -> void:
	if _sprite == null:
		return
	_sprite.material = _layer_material()
	if not _sorted:
		_sorted = true
		_sort_after_house()


func _layer_material() -> Material:
	var n: Node = _layer
	while n is CanvasItem:
		var ci := n as CanvasItem
		if ci.material != null or not ci.use_parent_material:
			return ci.material
		n = n.get_parent()
	return null


func _sort_after_house() -> void:
	var y: float = global_position.y
	for occ: Node in get_tree().get_nodes_in_group("depth_occluders"):
		var sorts: Variant = occ.get("building_sorts")
		if not sorts is Array:
			continue
		for n: Variant in sorts:
			var node := n as Node2D
			if node == null or not is_instance_valid(node) or node.get_node_or_null(NodePath(_layer.name)) == null:
				continue
			y = maxf(y, node.global_position.y + SORT_SLACK)
	global_position.y = y
	_sprite.global_position = _top_left


func _set_frame(f: int) -> void:
	frame = f
	if _sprite != null:
		_sprite.frame = f
	visible = f > 0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if frame == _target:
		if _target == 0:
			set_process(false)
			return
		_stay_left -= delta
		if _stay_left <= 0.0:
			_target = 0
			_sfx(SFX_CLOSE, "close")
		return
	_acc += delta
	if _acc < FRAME_TIME:
		return
	_acc = 0.0
	_set_frame(frame + (1 if _target > frame else -1))


func _sfx(stream: AudioStream, tag: String) -> void:
	last_sfx = tag
	if not is_inside_tree() or stream == null:
		return
	if _local_sfx:
		var a := AudioStreamPlayer.new()
		a.stream = stream
		a.volume_db = SFX_LOCAL_DB
		add_child(a)
		a.finished.connect(a.queue_free)
		a.play()
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.volume_db = SFX_DB
	p.max_distance = SFX_MAX_DISTANCE
	add_child(p)
	p.global_position = _top_left + _sprite.texture.get_size() / Vector2(FRAMES, 1.0) * 0.5 if _sprite != null else global_position
	p.finished.connect(p.queue_free)
	p.play()
