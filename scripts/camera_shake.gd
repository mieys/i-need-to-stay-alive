extends Node


const MAX_OFFSET := 12.0
const DECAY := 1.3
const STEP_HZ := 30.0
const FALLOFF_RADIUS := 1300.0

static var trauma: float = 0.0
static var strength_override: float = -1.0
static var _last_fire: Dictionary = {}

var _cam: Camera2D = null
var _applied: Vector2 = Vector2.ZERO
var _step_timer: float = 0.0
var _dir: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()


static func strength() -> float:
	if strength_override >= 0.0:
		return strength_override
	return clampf(UISound.camera_shake_percent / 100.0, 0.0, 1.0)


static func set_strength_override(v: float) -> void:
	strength_override = v


static func reset() -> void:
	trauma = 0.0
	_last_fire.clear()


static func add(amount: float) -> void:
	if strength() <= 0.0 or amount <= 0.0:
		return
	trauma = minf(1.0, trauma + amount)


static func hold(level: float) -> void:
	if strength() <= 0.0 or level <= 0.0:
		return
	trauma = maxf(trauma, minf(1.0, level))


static func add_at(world_pos: Vector2, amount: float, radius: float = FALLOFF_RADIUS) -> void:
	if strength() <= 0.0 or amount <= 0.0:
		return
	var loop: SceneTree = Engine.get_main_loop() as SceneTree
	if loop == null:
		return
	var cam: Camera2D = loop.root.get_viewport().get_camera_2d()
	if cam == null:
		return
	add(amount * falloff(cam.get_screen_center_position().distance_to(world_pos), radius))


static func mark_fx_origin(fx: Node) -> void:
	if fx == null or fx.has_meta(&"cs_remote_copy"):
		return
	fx.set_meta(&"cs_remote_copy", _detect_remote_copy(fx))


static func is_remote_fx(fx: Node) -> bool:
	if fx == null:
		return false
	if not fx.has_meta(&"cs_remote_copy"):
		mark_fx_origin(fx)
	return bool(fx.get_meta(&"cs_remote_copy", false))


static func _detect_remote_copy(fx: Node) -> bool:
	var p: Node = fx.get_parent()
	while p != null:
		if p.is_in_group(&"remote_players"):
			return true
		p = p.get_parent()
	return false


static func add_at_fx(fx: Node, world_pos: Vector2, amount: float, radius: float = FALLOFF_RADIUS) -> void:
	if is_remote_fx(fx):
		return
	add_at(world_pos, amount, radius)


static func add_limited(key: String, amount: float, interval: float, world_pos: Variant = null) -> void:
	var now: int = Time.get_ticks_msec()
	if now - int(_last_fire.get(key, -1000000)) < int(interval * 1000.0):
		return
	_last_fire[key] = now
	if world_pos == null:
		add(amount)
	else:
		add_at(world_pos as Vector2, amount)


static func falloff(distance: float, radius: float) -> float:
	if radius <= 0.0:
		return 0.0
	var f: float = clampf(1.0 - distance / radius, 0.0, 1.0)
	return f * f * (3.0 - 2.0 * f)


static func raw_offset(trauma_value: float, strength_value: float, dir: Vector2) -> Vector2:
	var t: float = clampf(trauma_value, 0.0, 1.0)
	return dir * (MAX_OFFSET * t * t * clampf(strength_value, 0.0, 1.0))


static func snap(offset: Vector2, zoom: float) -> Vector2:
	var step: float = 1.0 / maxf(zoom, 0.01)
	return Vector2(roundf(offset.x / step), roundf(offset.y / step)) * step


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()


func _exit_tree() -> void:
	_release()


func _process(delta: float) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam != _cam:
		_release()
		_cam = cam
	if _cam == null:
		return
	if get_tree().paused or strength() <= 0.0:
		trauma = 0.0
	trauma = maxf(0.0, trauma - DECAY * delta)
	var target: Vector2 = Vector2.ZERO
	if trauma > 0.0:
		_step_timer += delta
		if _step_timer >= 1.0 / STEP_HZ or _dir == Vector2.ZERO:
			_step_timer = 0.0
			_dir = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
		target = snap(raw_offset(trauma, strength(), _dir), _cam.zoom.x)
	if target != _applied:
		_cam.offset += target - _applied
		_applied = target


func _release() -> void:
	if _cam != null and is_instance_valid(_cam) and _applied != Vector2.ZERO:
		_cam.offset -= _applied
	_applied = Vector2.ZERO
	_cam = null
