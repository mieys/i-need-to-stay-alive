extends Sprite2D

const DUR := 0.6
const DIR := "res://tools/proto_20261224/lyra_q/out/sheets/"

var target_set: int = 0
var _t := 0.0
var _tex: Dictionary = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = 6
	vframes = 4
	get_parent().get("anim").self_modulate.a = 0.0
	_sync()


func _exit_tree() -> void:
	get_parent().get("anim").self_modulate.a = 1.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= DUR:
		queue_free()
		return
	_sync()


func _sync() -> void:
	var a: AnimatedSprite2D = get_parent().get("anim")
	var clip: String = a.animation
	if not _tex.has(clip):
		var path: String = ProjectSettings.globalize_path(DIR + "kk_" + clip + ".png")
		_tex[clip] = ImageTexture.create_from_image(Image.load_from_file(path)) if FileAccess.file_exists(path) else null
	visible = _tex[clip] != null
	a.self_modulate.a = 0.0 if visible else 1.0
	if not visible:
		return
	texture = _tex[clip]
	hframes = texture.get_width() / 48
	position = a.position
	offset = a.offset
	scale = a.scale
	var row: int = 0
	if _t > 0.08 and _t < 0.2:
		row = 1 + (1 - target_set)
	elif _t >= 0.2 and _t < 0.27:
		row = 3
	elif _t >= 0.27 and _t < 0.54:
		row = 1 + target_set
	frame = row * hframes + mini(a.frame, hframes - 1)
