extends Control


const ANIM := &"idle_down"

var frames: SpriteFrames = null
var pixel_scale: int = 3
var ground_y: float = 0.0
var center_x: float = -1.0
var playing: bool = false: set = set_playing
var fit_margin: float = 0.0
const FIT_ART_H := 40.0

var still: Texture2D = null

var _anim: StringName = ANIM
var _frame: int = 0
var _time: float = 0.0
var _frame_size: Vector2 = Vector2(48, 48)
var _feet_row: float = 41.0
var _content_cx: float = 24.0
var _content_top: float = 8.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	set_process(playing)


func setup(def: Dictionary, scale_px: int, ground: float) -> void:
	still = null
	pixel_scale = scale_px
	ground_y = ground
	var path: String = str(def.get("frames", ""))
	frames = load(path) as SpriteFrames if path != "" and ResourceLoader.exists(path) else null
	_anim = ANIM
	if frames and not frames.has_animation(_anim):
		var names: PackedStringArray = frames.get_animation_names()
		_anim = StringName(names[0]) if names.size() > 0 else ANIM
	_frame = 0
	_time = 0.0
	_measure()
	queue_redraw()


func show_still(tex: Texture2D) -> void:
	still = tex
	frames = null
	queue_redraw()


func set_playing(value: bool) -> void:
	if playing == value:
		return
	playing = value
	set_process(value)
	if not value:
		_frame = 0
		_time = 0.0
	queue_redraw()


func _frame_texture(i: int) -> Texture2D:
	if frames == null or not frames.has_animation(_anim):
		return null
	var n: int = frames.get_frame_count(_anim)
	if n <= 0:
		return null
	return frames.get_frame_texture(_anim, i % n)


static var _measure_cache: Dictionary = {}


static func _measure_frames(fr: SpriteFrames, anim: StringName) -> Array:
	if fr == null or not fr.has_animation(anim) or fr.get_frame_count(anim) <= 0:
		return []
	var key: String = "%s|%s" % [fr.resource_path, anim]
	if fr.resource_path != "" and _measure_cache.has(key):
		return _measure_cache[key]
	var t: Texture2D = fr.get_frame_texture(anim, 0)
	if t == null:
		return []
	var img: Image = _cpu_image(t)
	if img == null:
		return []
	var used: Rect2i = img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return []
	var m: Array = [t.get_size(), float(used.end.y), used.position.x + used.size.x * 0.5, float(used.position.y)]
	if fr.resource_path != "":
		_measure_cache[key] = m
	return m


static func _cpu_image(t: Texture2D) -> Image:
	var at := t as AtlasTexture
	if at != null and at.atlas != null and at.atlas.resource_path.begins_with("res://") \
			and FileAccess.file_exists(at.atlas.resource_path):
		var whole: Image = Image.load_from_file(at.atlas.resource_path)
		if whole != null:
			var r: Rect2i = Rect2i(at.region)
			if at.region.size.x <= 0.0 or at.region.size.y <= 0.0:
				r = Rect2i(Vector2i.ZERO, whole.get_size())
			return whole.get_region(r)
	return t.get_image()


static func warm(def: Dictionary) -> void:
	var path: String = str(def.get("frames", ""))
	if path == "" or not ResourceLoader.exists(path):
		return
	var fr := load(path) as SpriteFrames
	if fr == null:
		return
	var anim: StringName = ANIM
	if not fr.has_animation(anim):
		var names: PackedStringArray = fr.get_animation_names()
		if names.size() == 0:
			return
		anim = StringName(names[0])
	_measure_frames(fr, anim)


func _measure() -> void:
	var m: Array = _measure_frames(frames, _anim)
	if m.is_empty():
		var t: Texture2D = _frame_texture(0)
		if t != null:
			_frame_size = t.get_size()
		return
	_frame_size = m[0]
	_feet_row = m[1]
	_content_cx = m[2]
	_content_top = m[3]


func effective_scale() -> int:
	if fit_margin > 0.0:
		return maxi(1, floori((size.y - 2.0 * fit_margin) / maxf(FIT_ART_H, _feet_row - _content_top)))
	return maxi(1, roundi(pixel_scale * 48.0 / maxf(1.0, _frame_size.y)))


func _process(delta: float) -> void:
	if not playing or frames == null or not frames.has_animation(_anim):
		return
	var n: int = frames.get_frame_count(_anim)
	if n <= 1:
		return
	var fps: float = maxf(0.1, frames.get_animation_speed(_anim))
	var dur: float = frames.get_frame_duration(_anim, _frame) / fps
	_time += delta
	if _time >= dur:
		_time -= dur
		_frame = (_frame + 1) % n
		queue_redraw()


func _draw() -> void:
	if still != null:
		var side: Vector2 = still.get_size() * maxf(1.0, floorf(size.y * 0.6 / still.get_height()))
		draw_texture_rect(still, Rect2(((size - side) * 0.5).floor(), side), false)
		return
	var t: Texture2D = _frame_texture(_frame)
	if t == null:
		return
	var k: float = float(effective_scale())
	var cx: float = center_x if center_x >= 0.0 else size.x * 0.5
	var pos := Vector2(roundf((cx - _content_cx * k) / 3.0) * 3.0, roundf(ground_y - _feet_row * k))
	if fit_margin > 0.0:
		pos.y = roundf((size.y - (_feet_row - _content_top) * k) * 0.5 - _content_top * k)
	draw_texture_rect(t, Rect2(pos, _frame_size * k), false)


func content_span() -> Vector2:
	var h: float = (_feet_row - _content_top) * float(effective_scale())
	var top: float = (size.y - h) * 0.5
	return Vector2(top, top + h)
