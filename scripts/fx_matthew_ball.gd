extends Node2D


const ML := preload("res://scripts/matthew_lightning.gd")
const HUM_PATH := "res://assets/audio/lightning/electric_loop.mp3"
const SparkScript := preload("res://scripts/fx_matthew_ground_spark.gd")
const HOT_TINT := Color(1.25, 0.7, 0.36)
const HOT_SPARK_EVERY_MIN := 0.04
const HOT_SPARK_EVERY_MAX := 0.08
const HOT_SPARK_R_MIN := 10.0
const HOT_SPARK_R_MAX := 24.0
const HOT_SPARK_BIG_MULT := 1.3
const HOT_SPARK_LIFE_MIN := 0.16
const HOT_SPARK_LIFE_MAX := 0.28
const HOT_SPARK_Z := 12

var big: bool = false
var hot: bool = false
var _sprite: AnimatedSprite2D = null
var _hot_shown: bool = false
var _spark_t: float = 0.0


func _ready() -> void:
	position = ML.BODY_CENTER
	_sprite = ML.make_sprite("ball_big" if big else "ball")
	if _sprite == null:
		return
	add_child(_sprite)
	_sprite.play(&"fx")
	if ResourceLoader.exists(HUM_PATH):
		var stream: AudioStream = (load(HUM_PATH) as AudioStream).duplicate() as AudioStream
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		var asp := AudioStreamPlayer2D.new()
		asp.stream = stream
		asp.volume_db = -9.0
		asp.max_distance = 1200.0
		add_child(asp)
		asp.play()


func _process(delta: float) -> void:
	if hot != _hot_shown:
		_hot_shown = hot
		if _sprite != null:
			_sprite.modulate = HOT_TINT if hot else Color.WHITE
		_spark_t = 0.0
	if not hot or not is_inside_tree():
		return
	_spark_t -= delta
	while _spark_t <= 0.0:
		_spark_t += randf_range(HOT_SPARK_EVERY_MIN, HOT_SPARK_EVERY_MAX)
		_spawn_hot_spark()


func _spawn_hot_spark() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var ang: float = randf() * TAU
	var r: float = randf_range(HOT_SPARK_R_MIN, HOT_SPARK_R_MAX) * (HOT_SPARK_BIG_MULT if big else 1.0)
	var s := Node2D.new()
	s.set_script(SparkScript)
	s.set("z", HOT_SPARK_Z)
	s.set("life", randf_range(HOT_SPARK_LIFE_MIN, HOT_SPARK_LIFE_MAX))
	s.set("big", randf() < 0.35)
	var at: Vector2 = global_position + Vector2.from_angle(ang) * r
	s.global_position = at
	s.set("arc_from", global_position)
	root.add_child(s)
	s.global_position = at
