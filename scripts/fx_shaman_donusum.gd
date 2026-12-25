extends Node2D


const Data := preload("res://scripts/shaman_donusum_data.gd")
const GolemMath := preload("res://scripts/shaman_golem_math.gd")
const GroundSlot := preload("res://scripts/ground_slot.gd")
const ATLAS: Texture2D = preload("res://assets/fx/shaman_golem/donusum_atlas.png")
const LAYER_GROUND := 0
const LAYER_BACK := 1
const LAYER_FRONT := 2
const CELL_FEET := Vector2(0.0, 12.0)

var _host: Node2D = null
var _sprite: AnimatedSprite2D = null
var _ground: Node2D = null
var _back: Node2D = null
var _dir: int = 0
var _age: float = 0.0
var _frame: int = 0
var _released: bool = false
var _exit: bool = false


static func start(host: Node2D, sprite: AnimatedSprite2D, dir: String, big: bool) -> Node2D:
	if host == null or sprite == null or not host.is_inside_tree():
		return null
	var fx: Node2D = (load("res://scripts/fx_shaman_donusum.gd") as GDScript).new()
	fx._begin(host, sprite, dir, big)
	return fx


static func start_exit(host: Node2D, sprite: AnimatedSprite2D, dir: String, big: bool, burst: bool = false) -> Node2D:
	if host == null or sprite == null or not host.is_inside_tree():
		return null
	var fx: Node2D = (load("res://scripts/fx_shaman_donusum.gd") as GDScript).new()
	fx._exit = true
	if burst:
		fx._frame = Data.EXIT_BREAK_FRAME
		fx._age = float(Data.EXIT_BREAK_FRAME) / Data.FPS
	fx._begin(host, sprite, dir, big)
	if burst:
		fx._to_world()
	return fx


func _begin(host: Node2D, sprite: AnimatedSprite2D, dir: String, big: bool) -> void:
	name = "ShamanDonusum"
	_host = host
	_sprite = sprite
	_dir = maxi(0, GolemMath.DIRS.find(dir))
	var k: Vector2 = sprite.scale * GolemMath.form_sprite_scale(big)
	var feet: Vector2 = sprite.position + (sprite.offset + CELL_FEET) * k
	_back = _make_layer(LAYER_BACK)
	_ground = _make_layer(LAYER_GROUND)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw.connect(_draw_layer.bind(self, LAYER_FRONT))
	for n: Node2D in [_back, self]:
		n.scale = k
		n.position = feet
	host.add_child(_back)
	host.move_child(_back, sprite.get_index())
	host.add_child(self)
	host.move_child(self, sprite.get_index() + 1)
	GroundSlot.add_on_floor(_ground, host)
	if _ground.is_inside_tree():
		_ground.global_transform = global_transform
	if _ground.get_parent() == host.get_parent() and _ground.get_index() > host.get_index():
		host.get_parent().move_child(_ground, host.get_index())


func _make_layer(layer: int) -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.draw.connect(_draw_layer.bind(n, layer))
	return n


func is_released() -> bool:
	return _released


func get_frame_index() -> int:
	return _frame


func _process(delta: float) -> void:
	_age += delta
	if _exit:
		_process_exit()
		return
	if not _released:
		if not is_instance_valid(_host) or not is_instance_valid(_sprite):
			queue_free()
			return
		var clip: String = String(_sprite.animation)
		if GolemMath.is_golem_anim(clip):
			_release()
		elif not GolemMath.is_form_anim(clip):
			queue_free()
			return
	var f: int = int(_age * Data.FPS)
	if not _released:
		f = mini(f, Data.FORM_FRAMES - 1)
	elif f >= Data.FRAMES:
		queue_free()
		return
	if f == _frame:
		return
	_show_frame(f)


func _process_exit() -> void:
	if not _released:
		if not is_instance_valid(_host) or not is_instance_valid(_sprite):
			queue_free()
			return
		if not GolemMath.is_unform_anim(String(_sprite.animation)):
			_age = maxf(_age, float(Data.EXIT_BREAK_FRAME) / Data.FPS)
			_to_world()
		elif _age * Data.FPS >= Data.UNFORM_FRAMES:
			_to_world()
	var f: int = int(_age * Data.FPS)
	if f >= Data.EXIT_FRAMES:
		queue_free()
	elif f != _frame:
		_show_frame(f)


func _show_frame(f: int) -> void:
	_frame = f
	for n: Node2D in [_ground, _back, self]:
		if is_instance_valid(n):
			n.queue_redraw()


func _release() -> void:
	_age = float(Data.FORM_FRAMES) / Data.FPS
	_to_world()


func _to_world() -> void:
	_released = true
	var world: Node = _host.get_parent()
	if world == null:
		return
	if is_instance_valid(_back):
		_back.reparent(world)
		world.move_child(_back, _host.get_index())
	reparent(world)
	world.move_child(self, _host.get_index() + 1)


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for n: Variant in [_ground, _back]:
		if is_instance_valid(n):
			(n as Node2D).queue_free()


func _draw_layer(node: Node2D, layer: int) -> void:
	var i: int = ((layer * GolemMath.DIRS.size() + _dir) * (Data.EXIT_FRAMES if _exit else Data.FRAMES) + _frame) * Data.STRIDE
	var r: PackedInt32Array = Data.EXIT_RECTS if _exit else Data.RECTS
	if r[i + 2] == 0:
		return
	var size := Vector2(r[i + 2], r[i + 3])
	node.draw_texture_rect_region(ATLAS, Rect2(Vector2(r[i + 4], r[i + 5]), size), Rect2(Vector2(r[i], r[i + 1]), size))
