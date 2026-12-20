extends Node
class_name GrannyDeathCinematic


signal finished

const SLOW_SCALE := 0.3
const ZOOM_MULT := 1.8
const MOVE_SECONDS := 0.9
const HOLD_SECONDS := 4.0

var camera: Camera2D = null
var target: Node2D = null
var _done: bool = false
var _tw: Tween = null


static func play(host: Node, who: Node2D) -> GrannyDeathCinematic:
	var c: GrannyDeathCinematic = GrannyDeathCinematic.new()
	c.name = "GrannyDeathCinematic"
	c.target = who
	host.add_child(c)
	return c


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var at: Vector2 = _target_pos()
	var cur: Camera2D = get_viewport().get_camera_2d()
	camera = Camera2D.new()
	camera.name = "GrannyDeathCamera"
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.global_position = cur.get_screen_center_position() if cur != null else at
	var base_zoom: Vector2 = cur.zoom if cur != null else Vector2.ONE
	camera.zoom = base_zoom
	camera.make_current()
	Engine.time_scale = SLOW_SCALE
	_tw = create_tween().set_ignore_time_scale(true).set_parallel(true)
	_tw.tween_property(camera, "global_position", at, MOVE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_property(camera, "zoom", base_zoom * ZOOM_MULT, MOVE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(HOLD_SECONDS, true, false, true).timeout.connect(_finish)


func _process(_delta: float) -> void:
	if camera == null or not is_instance_valid(target):
		return
	if _tw != null and _tw.is_valid() and _tw.is_running():
		return
	camera.global_position = _target_pos()


func _target_pos() -> Vector2:
	if is_instance_valid(target):
		return target.call("feet_world") if target.has_method("feet_world") else target.global_position
	return camera.global_position if camera != null else Vector2.ZERO


func _finish() -> void:
	if _done:
		return
	_done = true
	Engine.time_scale = 1.0
	finished.emit()


func _exit_tree() -> void:
	if not _done:
		Engine.time_scale = 1.0
