extends Sprite2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const ART := 1.56

var fps: float = 14.0
var _t: float = 0.0


static func play(parent: Node, pos: Vector2, tex: Texture2D, nframes: int, frame_fps: float, scale_mult: float = 1.0, rot: float = 0.0,
		z: int = 6, anchor_bottom: bool = false) -> Sprite2D:
	if parent == null or tex == null or not parent.is_inside_tree():
		return null
	var s := Sprite2D.new()
	s.set_script(load("res://scripts/kardes_sheet_fx.gd"))
	s.texture = tex
	s.hframes = maxi(nframes, 1)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.set("fps", frame_fps)
	s.z_index = z
	s.z_as_relative = false
	s.rotation = rot
	s.scale = Vector2.ONE * ART * scale_mult
	if anchor_bottom:
		s.offset = Vector2(0.0, -float(tex.get_height()) * 0.5 + 6.0)
	parent.add_child(s)
	s.global_position = pos
	return s


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	var f: int = int(_t * fps)
	if f >= hframes:
		queue_free()
		return
	frame = f
