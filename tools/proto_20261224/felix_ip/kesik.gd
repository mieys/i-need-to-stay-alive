extends Node2D


static var look: String = "1"
const TEXEL := 1.212
const FPS := 24.0
const FRAMES := 7
const SIDE := 56

var _s: Sprite2D = null
var _t: float = 0.0


func _ready() -> void:
	_s = Sprite2D.new()
	_s.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://tools/proto_20261224/felix_ip/kesik_%s.png" % look)))
	_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_s.region_enabled = true
	_s.scale = Vector2.ONE * TEXEL
	_s.visible = false
	add_child(_s)


func _process(delta: float) -> void:
	var f: int = int(_t * FPS)
	if f >= FRAMES:
		queue_free()
		return
	var row: int = posmod(roundi(rotation / (PI / 4.0)), 8)
	_s.global_rotation = 0.0
	_s.visible = true
	_s.region_rect = Rect2(f * SIDE, row * SIDE, SIDE, SIDE)
	_t += delta
