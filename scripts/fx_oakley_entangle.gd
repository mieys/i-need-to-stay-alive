extends Node2D


const FeetTable := preload("res://scripts/enemy_root_feet_table.gd")
const TEXEL := 0.903
const SIZES := {
	"s": [preload("res://assets/fx/oakley/sarmasik/sargi_s_arka.png"), preload("res://assets/fx/oakley/sarmasik/sargi_s_on.png"), Vector2(28.0, 28.0)],
	"m": [preload("res://assets/fx/oakley/sarmasik/sargi_m_arka.png"), preload("res://assets/fx/oakley/sarmasik/sargi_m_on.png"), Vector2(31.0, 32.0)],
	"l": [preload("res://assets/fx/oakley/sarmasik/sargi_l_arka.png"), preload("res://assets/fx/oakley/sarmasik/sargi_l_on.png"), Vector2(39.0, 41.0)],
}
const FRAMES := 10
const GROW_TIME := 0.42
const RELEASE_TIME := 0.35
const SELF_RELEASE_GRACE := 0.25

var _back: Sprite2D = null
var _front: Sprite2D = null
var _time_left: float = 0.0
var _grown: float = 0.0
var _releasing: bool = false


static func feet_y(e: Node) -> float:
	if e == null or not is_instance_valid(e):
		return 0.0
	var key: String = e.scene_file_path.get_file().get_basename().trim_prefix("enemy_")
	var sprite: Variant = e.get("frame_sprite")
	if not FeetTable.FEET.has(key) or not (sprite is Sprite2D):
		return 0.0
	var s := sprite as Sprite2D
	return (float(FeetTable.FEET[key]) + s.offset.y) * s.scale.y


func setup(duration: float, body_radius: float) -> void:
	var key: String = "s" if body_radius <= 16.0 else ("m" if body_radius <= 30.0 else "l")
	var cfg: Array = SIZES[key]
	var host: Node = get_parent()
	var at := Vector2(0.0, feet_y(host))
	show_behind_parent = true
	_back = _make_layer(cfg[0], cfg[2], at)
	add_child(_back)
	_front = _make_layer(cfg[1], cfg[2], at)
	if host != null:
		host.add_child.call_deferred(_front)
	_time_left = duration


func refresh(duration: float) -> void:
	_time_left = maxf(_time_left, duration)
	_releasing = false


func release() -> void:
	_releasing = true


func _make_layer(tex: Texture2D, anchor: Vector2, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = FRAMES
	s.centered = false
	s.offset = -anchor
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * TEXEL
	s.position = at
	return s


func _exit_tree() -> void:
	if is_instance_valid(_front):
		_front.queue_free()


func _process(delta: float) -> void:
	if _back == null:
		return
	if _releasing:
		_grown -= delta / RELEASE_TIME
		if _grown <= 0.0:
			queue_free()
			return
	else:
		_grown = minf(1.0, _grown + delta / GROW_TIME)
		_time_left -= delta
		if _time_left <= -SELF_RELEASE_GRACE:
			release()
	var f: int = roundi(_grown * float(FRAMES - 1))
	if _back.frame != f:
		_back.frame = f
	if is_instance_valid(_front) and _front.frame != f:
		_front.frame = f
