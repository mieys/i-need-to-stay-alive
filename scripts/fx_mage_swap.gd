extends Node2D


const DUR := 0.6
const OLD_AT := 0.08
const FLASH_AT := 0.2
const NEW_AT := 0.27
const PLAIN_AT := 0.54
const CELL := 48
const COLS := 16
const CLIPS := {"idle_": [0, 4], "walk_": [4, 6], "run_": [10, 6]}
const DIRS: Array[String] = ["down", "left", "right"]
const META := &"mage_swap_fx"
const Sheet: Texture2D = preload("res://assets/characters/buyucu/sheets/kitap.png")

static var _variants: Dictionary = {}

var target_set: int = 0
var _t: float = 0.0
var _phase: int = -1
var _anim: AnimatedSprite2D = null
var _base: SpriteFrames = null


static func phase_at(t: float, target: int) -> int:
	if t < OLD_AT or t >= PLAIN_AT:
		return 0
	if t < FLASH_AT:
		return 2 - target
	return 3 if t < NEW_AT else 1 + target


static func variant(base: SpriteFrames, phase: int) -> SpriteFrames:
	var id: String = base.resource_path if base.resource_path != "" else str(base.get_instance_id())
	var key: String = "%s_%d" % [id, phase]
	if _variants.has(key):
		return _variants[key]
	var out: SpriteFrames = base.duplicate()
	for prefix: String in CLIPS:
		for d in DIRS.size():
			var clip: String = prefix + DIRS[d]
			if not out.has_animation(clip):
				continue
			for i in mini(int(CLIPS[prefix][1]), out.get_frame_count(clip)):
				var tex := AtlasTexture.new()
				tex.atlas = Sheet
				tex.region = Rect2((int(CLIPS[prefix][0]) + i) * CELL, (phase * DIRS.size() + d) * CELL, CELL, CELL)
				out.set_frame(clip, i, tex, out.get_frame_duration(clip, i))
	_variants[key] = out
	return out


func _ready() -> void:
	var p: Node = get_parent()
	_anim = p.get("anim") as AnimatedSprite2D if p != null else null
	if _anim == null or _anim.sprite_frames == null:
		queue_free()
		return
	if p.has_meta(META):
		var prev: Object = instance_from_id(int(p.get_meta(META)))
		if prev != null:
			prev.call("finish")
	p.set_meta(META, get_instance_id())
	_base = _anim.sprite_frames
	_sync()


func _process(delta: float) -> void:
	_t += delta
	var p: Node = get_parent()
	if _t >= DUR or p.get("is_dead") == true or p.get("is_downed") == true:
		finish()
		return
	_sync()


func _exit_tree() -> void:
	_restore()


func finish() -> void:
	_restore()
	queue_free()


func _sync() -> void:
	if _base == null:
		return
	var phase: int = phase_at(_t, clampi(target_set, 0, 1))
	if phase == _phase:
		return
	_phase = phase
	_show(variant(_base, phase))


func _restore() -> void:
	if _base != null and is_instance_valid(_anim):
		_show(_base)
	_base = null


func _show(frames: SpriteFrames) -> void:
	var clip: StringName = _anim.animation
	var at: int = _anim.frame
	var progress: float = _anim.frame_progress
	var playing: bool = _anim.is_playing()
	_anim.sprite_frames = frames
	_anim.animation = clip
	if playing:
		_anim.play(clip)
	_anim.set_frame_and_progress(at, progress)
