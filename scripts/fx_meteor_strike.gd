extends Node2D
class_name FxMeteorStrike
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")
const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")


const START_OFFSET := Vector2(-120.0, -420.0)
const FX_FPS := 15.0
const CRATER_FPS := 7.5
const FALL_OFFSET := Vector2(0.0, -14.0)

var target_pos: Vector2 = Vector2.ZERO
var start_pos: Vector2 = Vector2.ZERO
var duration: float = 0.45
var elapsed: float = 0.0
var has_exploded: bool = false
var leave_crater: bool = true
var _rock: Sprite2D = null
var _warn: Sprite2D = null
var _started: bool = false


func setup(p_target: Vector2) -> void:
	CameraShakeScript.mark_fx_origin(self)
	target_pos = p_target
	start_pos = target_pos + START_OFFSET
	global_position = target_pos
	z_index = 0
	if _started:
		return
	_started = true
	_warn = _sheet("meteor_warn", float(BuyucuFxScript.SHEETS["meteor_warn"]) / duration, 0)
	_rock = _sheet("meteor_fall", FX_FPS, 52, true)
	_rock.offset = FALL_OFFSET
	_rock.position = START_OFFSET / maxf(absf(scale.x), 0.01)


func _sheet(name: String, fps: float, z: int, loop: bool = false) -> Sprite2D:
	var s: Sprite2D = BuyucuFxScript.Sheet.new()
	s.centered = true
	s.z_index = z
	s.scale = Vector2.ONE * BuyucuFxScript.PX
	add_child(s)
	s.call("setup", [[name, loop]], fps)
	return s


func _process(delta: float) -> void:
	if not _started or has_exploded:
		return
	elapsed += delta
	var p: float = clampf(elapsed / duration, 0.0, 1.0)
	if is_instance_valid(_rock):
		_rock.position = START_OFFSET * (1.0 - p * p) / maxf(absf(scale.x), 0.01)
	if p >= 1.0:
		_explode()


func _explode() -> void:
	if has_exploded:
		return
	has_exploded = true
	global_position = target_pos
	CameraShakeScript.add_at_fx(self, target_pos, 0.55, 1200.0)
	for n in [_rock, _warn]:
		if is_instance_valid(n):
			n.queue_free()
	var burst: Sprite2D = _sheet("meteor_burst", FX_FPS, 53)
	_sheet("meteor_ring", FX_FPS, 1)
	if not leave_crater:
		burst.tree_exited.connect(queue_free)
		return
	var crater: Sprite2D = _sheet("meteor_crater", CRATER_FPS, 0)
	crater.tree_exited.connect(queue_free)
