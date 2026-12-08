extends RefCounted


const PembeMath := preload("res://scripts/pembe_math.gd")
const DIR := "res://assets/audio/pembe/"
const E_SHOT := DIR + "pembe_e_shot.wav"
const R_BEAM := DIR + "pembe_r_beam.wav"
const R_CRACKLE := DIR + "pembe_r_crackle_loop.wav"
const WALL_FORM := DIR + "pembe_wall_form.wav"
const Q_HITS: Array[String] = [DIR + "pembe_q_hit_1.wav", DIR + "pembe_q_hit_2.wav"]
const Q_BREAKS: Array[String] = [DIR + "pembe_q_break_1.wav", DIR + "pembe_q_break_2.wav", DIR + "pembe_q_break_3.wav",
		DIR + "pembe_q_break_4.wav", DIR + "pembe_q_break_5.wav", DIR + "pembe_q_break_6.wav", DIR + "pembe_q_break_7.wav"]
const Q_BREAK_AUDIBLE: Array[float] = [1.20, 1.68, 1.64, 1.38, 1.20, 1.82, 0.96]
const Q_BREAK_JITTER := 0.04
const E_SHOT_DB := -12.0
const WALL_FORM_DB := -8.0
const Q_HIT_DB := -9.0
const Q_BREAK_DB := -5.0
const R_BEAM_DB := -7.0
const R_STOP_FADE := 0.25
const R_CRACKLE_DB := -15.0
const R_CRACKLE_IN := 0.35
const R_CRACKLE_OUT := 0.65
const MAX_DISTANCE := 1100.0

static var _cache: Dictionary = {}
static var _last_pick: Dictionary = {}


static func stream(path: String) -> AudioStream:
	var s: AudioStream = _cache.get(path)
	if s == null and ResourceLoader.exists(path):
		s = load(path) as AudioStream
		_cache[path] = s
	return s


static func pick(list: Array[String]) -> String:
	var key: String = list[0]
	var idx: int = randi() % list.size()
	var prev: int = int(_last_pick.get(key, -1))
	if list.size() > 1 and idx == prev:
		idx = (idx + 1 + randi() % (list.size() - 1)) % list.size()
	_last_pick[key] = idx
	return list[idx]


static func break_index(owner_peer: int, wall_id: int) -> int:
	return posmod(owner_peer + wall_id * 3, Q_BREAKS.size())


static func crackle_db(t: float) -> float:
	var k: float = minf(t / R_CRACKLE_IN, (PembeMath.R_DURATION - t) / R_CRACKLE_OUT)
	return R_CRACKLE_DB + linear_to_db(clampf(k, 0.001, 1.0))


static func play_at(parent: Node, path: String, world_pos: Vector2, volume_db: float, pitch_jitter: float = 0.05) -> AudioStreamPlayer2D:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree() or DisplayServer.get_name() == "headless":
		return null
	var s: AudioStream = stream(path)
	if s == null:
		return null
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = s
	sfx.volume_db = volume_db
	sfx.max_distance = MAX_DISTANCE
	sfx.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	parent.add_child(sfx)
	sfx.global_position = world_pos
	sfx.finished.connect(sfx.queue_free)
	sfx.play()
	return sfx


static func fade_out(sfx: AudioStreamPlayer2D, time: float = R_STOP_FADE) -> void:
	if sfx == null or not is_instance_valid(sfx) or not sfx.is_inside_tree():
		return
	var tw: Tween = sfx.create_tween()
	tw.tween_property(sfx, "volume_db", -60.0, time)
	tw.tween_callback(sfx.queue_free)
