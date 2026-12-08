extends RefCounted


const AudioBuses := preload("res://scripts/audio_buses.gd")

const SWORD_STREAMS: Array[AudioStream] = [
	preload("res://assets/audio/necro/necro_kilic_1.ogg"),
	preload("res://assets/audio/necro/necro_kilic_2.ogg"),
	preload("res://assets/audio/necro/necro_kilic_3.ogg"),
]
const SOUNDS := {
	&"rise": {"streams": [preload("res://assets/audio/necro/necro_dogma.ogg")], "db": -12.0, "voices": 1, "window": 0.3, "per_window": 1},
	&"death": {"streams": [preload("res://assets/audio/necro/necro_olum.ogg")], "db": -5.0, "voices": 3, "window": 0.2, "per_window": 3},
	&"sword": {"streams": SWORD_STREAMS, "db": 0.0, "voices": 4},
	&"arrow": {"streams": [preload("res://assets/audio/necro/necro_ok.ogg")], "db": 0.0, "voices": 4, "from": 0.1},
	&"fire": {"streams": [preload("res://assets/audio/necro/necro_buyu_ates.ogg")], "db": -6.0, "voices": 3},
	&"slam": {"streams": [preload("res://assets/audio/necro/necro_dev_3vurus.wav")], "db": -5.0, "voices": 2},
}
const MAX_DISTANCE := 1100.0
const PITCH_JITTER := 0.05
const KNIGHT_SWORD_PITCH := 0.85

static var _voices: Dictionary = {}
static var _starts: Dictionary = {}


static func active_voices(key: StringName) -> Array:
	var alive: Array = []
	for p in _voices.get(key, []):
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			alive.append(p)
	_voices[key] = alive
	return alive


static func reset() -> void:
	for key in _voices:
		for p in active_voices(key):
			p.queue_free()
	_voices.clear()
	_starts.clear()


static func _audible(scene: Node, world_pos: Vector2) -> bool:
	var vp: Viewport = scene.get_viewport()
	var ear: Vector2 = vp.get_canvas_transform().affine_inverse() * (vp.get_visible_rect().size * 0.5)
	return ear.distance_to(world_pos) < MAX_DISTANCE


static func play(tree: SceneTree, key: StringName, world_pos: Vector2, remote: bool = false, pitch: float = 1.0) -> AudioStreamPlayer2D:
	if tree == null or tree.current_scene == null or not _audible(tree.current_scene, world_pos):
		return null
	var row: Dictionary = SOUNDS[key]
	var alive: Array = active_voices(key)
	if alive.size() >= int(row["voices"]):
		return null
	if row.has("window"):
		var now: int = Time.get_ticks_msec()
		var recent: Array = []
		for t: int in _starts.get(key, []):
			if now - t < int(float(row["window"]) * 1000.0):
				recent.append(t)
		_starts[key] = recent
		if recent.size() >= int(row["per_window"]):
			return null
		recent.append(now)
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = row["streams"].pick_random()
	sfx.volume_db = float(row["db"]) + (AudioBuses.remote_weapon_db() if remote else 0.0)
	sfx.max_distance = MAX_DISTANCE
	sfx.pitch_scale = pitch * (1.0 + randf_range(-PITCH_JITTER, PITCH_JITTER))
	tree.current_scene.add_child(sfx)
	sfx.global_position = world_pos
	sfx.finished.connect(sfx.queue_free)
	sfx.play(float(row.get("from", 0.0)))
	alive.append(sfx)
	return sfx
