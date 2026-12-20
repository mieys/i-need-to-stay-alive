extends Node2D

const GroundSparkScript := preload("res://scripts/fx_matthew_ground_spark.gd")
const LOOP_STREAM: AudioStream = preload("res://assets/audio/matthew/ulti_dongu.ogg")
const CRACKLE_STREAMS: Array[AudioStream] = [
	preload("res://assets/audio/matthew/ulti_kivilcim_1.wav"),
	preload("res://assets/audio/matthew/ulti_kivilcim_2.wav"),
	preload("res://assets/audio/matthew/ulti_kivilcim_3.wav"),
	preload("res://assets/audio/matthew/ulti_kivilcim_4.wav"),
	preload("res://assets/audio/matthew/ulti_kivilcim_5.wav"),
	preload("res://assets/audio/matthew/ulti_kivilcim_6.wav"),
	preload("res://assets/audio/matthew/ulti_kivilcim_7.wav"),
	preload("res://assets/audio/matthew/ulti_kivilcim_8.wav"),
]
const CRACKLE_LOUD_SEC: Array[float] = [0.55, 0.47, 0.75, 0.3, 0.44, 0.72, 0.75, 0.42]
const LOOP_DB_MIN := -9.0
const LOOP_DB_MAX := -3.0
const LOOP_FADE_IN_SEC := 0.25
const LOOP_FADE_OUT_SEC := 0.35
const CRACKLE_DB := -10.0
const CRACKLE_DB_JITTER := 2.5
const INTERVAL_MAX := 0.5
const INTERVAL_MIN := 0.14
const FIRST_SPARK_DELAY := 0.25
const MAX_LIVE_SPARKS := 6
const ARC_FROM := Vector2(0.0, -14.0)
const RADIUS_MIN := 14.0
const RADIUS_MAX := 38.0
const GROUND_Y_SQUASH := 0.55
const SPARK_LIFE_MIN := 0.32
const SPARK_LIFE_MAX := 0.6
const BIG_POWER := 0.35

var active: bool = false
var power: float = 0.0

var _was_active: bool = false
var _loop: AudioStreamPlayer2D = null
var _loop_k: float = 0.0
var _next_spark: float = 0.0
var _live: Array = []
var _last_clip: int = -1


static func spark_interval(p: float) -> float:
	return lerpf(INTERVAL_MAX, INTERVAL_MIN, clampf(p, 0.0, 1.0))


static func loop_db(p: float) -> float:
	return lerpf(LOOP_DB_MIN, LOOP_DB_MAX, clampf(p, 0.0, 1.0))


func _process(delta: float) -> void:
	if active and not _was_active:
		_next_spark = FIRST_SPARK_DELAY
		_last_clip = -1
	_was_active = active
	_update_loop(delta)
	if not active:
		return
	_next_spark -= delta
	if _next_spark <= 0.0:
		_next_spark = spark_interval(power) * randf_range(0.6, 1.35)
		_spawn_spark()


func _update_loop(delta: float) -> void:
	if active:
		_loop_k = minf(1.0, _loop_k + delta / LOOP_FADE_IN_SEC)
	else:
		_loop_k = maxf(0.0, _loop_k - delta / LOOP_FADE_OUT_SEC)
	if _loop_k <= 0.0:
		if _loop != null and is_instance_valid(_loop) and _loop.playing:
			_loop.stop()
		return
	if _loop == null or not is_instance_valid(_loop):
		var ogg: Variant = LOOP_STREAM
		if ogg is AudioStreamOggVorbis:
			ogg.loop = true
		_loop = AudioStreamPlayer2D.new()
		_loop.stream = LOOP_STREAM
		_loop.max_distance = 1500.0
		add_child(_loop)
	_loop.volume_db = loop_db(power) + linear_to_db(_loop_k)
	if not _loop.playing:
		_loop.play()


func _spawn_spark() -> void:
	var scene_root: Node = get_tree().current_scene if is_inside_tree() else null
	if scene_root == null:
		return
	_live = _live.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	if _live.size() >= MAX_LIVE_SPARKS:
		return
	var clip: int = randi() % CRACKLE_STREAMS.size()
	if clip == _last_clip:
		clip = (clip + 1) % CRACKLE_STREAMS.size()
	_last_clip = clip
	var ang: float = randf() * TAU
	var r: float = randf_range(RADIUS_MIN, RADIUS_MAX)
	var spark := Node2D.new()
	spark.set_script(GroundSparkScript)
	spark.set("stream", CRACKLE_STREAMS[clip])
	spark.set("volume_db", CRACKLE_DB + randf_range(-CRACKLE_DB_JITTER, CRACKLE_DB_JITTER * 0.4))
	spark.set("pitch", randf_range(0.92, 1.12))
	spark.set("life", clampf(CRACKLE_LOUD_SEC[clip], SPARK_LIFE_MIN, SPARK_LIFE_MAX))
	spark.set("big", power >= BIG_POWER and randf() < 0.5 + 0.5 * power)
	spark.global_position = global_position + Vector2(cos(ang) * r, sin(ang) * r * GROUND_Y_SQUASH)
	spark.set("arc_from", global_position + ARC_FROM)
	scene_root.add_child(spark)
	spark.global_position = global_position + Vector2(cos(ang) * r, sin(ang) * r * GROUND_Y_SQUASH)
	_live.append(spark)
