extends RefCounted


const CHOPS: Array[AudioStream] = [
	preload("res://assets/audio/kale/odun_vur_1.wav"),
	preload("res://assets/audio/kale/odun_vur_2.wav"),
	preload("res://assets/audio/kale/odun_vur_3.wav"),
	preload("res://assets/audio/kale/odun_vur_4.wav"),
	preload("res://assets/audio/kale/odun_vur_5.wav"),
	preload("res://assets/audio/kale/odun_vur_6.wav"),
]
const HIT_FRAME := 3
const FALL: AudioStream = preload("res://assets/audio/kale/agac_devril.wav")
const CHOP_DB := -8.0
const WORKER_DB := -13.0
const FALL_DB := -4.0
const WORKER_FALL_DB := -11.0
const WORKER_FALL_DISTANCE := 500.0
const CHOP_DISTANCE := 420.0
const FALL_DISTANCE := 800.0
const CHOP_GAP_MSEC := 45
const PITCH_JITTER := 0.07

static var _last_chop: int = -1000000


static func is_hit_frame(sprite: AnimatedSprite2D) -> bool:
	return sprite != null and sprite.frame == HIT_FRAME and String(sprite.animation).begins_with("chop_")


static func chop(tree: SceneTree, pos: Vector2, volume_db: float = CHOP_DB) -> AudioStreamPlayer2D:
	var now: int = Time.get_ticks_msec()
	if now - _last_chop < CHOP_GAP_MSEC:
		return null
	_last_chop = now
	return _play(tree, pos, CHOPS[randi() % CHOPS.size()], volume_db, CHOP_DISTANCE)


static func fall(tree: SceneTree, pos: Vector2, volume_db: float = FALL_DB, reach: float = FALL_DISTANCE) -> AudioStreamPlayer2D:
	return _play(tree, pos, FALL, volume_db, reach)


static func _play(tree: SceneTree, pos: Vector2, stream: AudioStream, volume_db: float, reach: float) -> AudioStreamPlayer2D:
	if tree == null or tree.current_scene == null:
		return null
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.volume_db = volume_db
	p.max_distance = reach
	p.attenuation = 1.5
	p.pitch_scale = randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)
	p.finished.connect(p.queue_free)
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.play()
	return p
