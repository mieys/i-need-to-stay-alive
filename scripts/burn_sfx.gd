extends RefCounted


const STREAM: AudioStream = preload("res://assets/audio/yanma/yanma_cizirti.ogg")
const VOLUME_DB := -4.0
const LENGTH := 0.45
const FADE_IN := 0.1
const FADE_OUT := 0.22
const SKIP_HEAD := 1.0
const MAX_VOICES := 3
const MIN_GAP_MSEC := 90
const MAX_DISTANCE := 900.0
const PITCH_JITTER := 0.06
const SILENT := 0.0001

static var _voices: Array = []
static var _last_start: int = -1000000


static func active_voices() -> Array:
	var alive: Array = []
	for p in _voices:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			alive.append(p)
	_voices = alive
	return alive


static func reset() -> void:
	for p in active_voices():
		p.queue_free()
	_voices.clear()
	_last_start = -1000000


static func pick_start(stream_len: float, rnd: float) -> float:
	var hi: float = maxf(0.0, stream_len - LENGTH)
	var lo: float = minf(SKIP_HEAD, hi)
	return lerpf(lo, hi, clampf(rnd, 0.0, 1.0))


static func envelope(t: float) -> float:
	if t <= 0.0 or t >= LENGTH:
		return 0.0
	if t < FADE_IN:
		return t / FADE_IN
	var out_at: float = LENGTH - FADE_OUT
	if t > out_at:
		return (LENGTH - t) / FADE_OUT
	return 1.0


static func play(tree: SceneTree, world_pos: Vector2) -> AudioStreamPlayer2D:
	if tree == null or tree.current_scene == null or DisplayServer.get_name() == "headless":
		return null
	var vp: Viewport = tree.current_scene.get_viewport()
	var ear: Vector2 = vp.get_canvas_transform().affine_inverse() * (vp.get_visible_rect().size * 0.5)
	if ear.distance_to(world_pos) > MAX_DISTANCE:
		return null
	var now: int = Time.get_ticks_msec()
	if now - _last_start < MIN_GAP_MSEC or active_voices().size() >= MAX_VOICES:
		return null
	_last_start = now
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = STREAM
	sfx.max_distance = MAX_DISTANCE
	sfx.volume_db = linear_to_db(SILENT)
	sfx.pitch_scale = 1.0 + randf_range(-PITCH_JITTER, PITCH_JITTER)
	tree.current_scene.add_child(sfx)
	sfx.global_position = world_pos
	sfx.play(pick_start(STREAM.get_length(), randf()))
	_voices.append(sfx)
	var tw: Tween = sfx.create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(sfx):
			sfx.volume_db = VOLUME_DB + linear_to_db(maxf(envelope(t), SILENT)), 0.0, LENGTH, LENGTH / sfx.pitch_scale)
	tw.tween_callback(sfx.queue_free)
	return sfx


const LOOP_STREAM_PATH := "res://assets/audio/yanma/yanma_dongu.wav"
const LOOP_NAME := "BurnLoop"
const LOOP_DB := -11.0
const MAX_LOOPS := 4
const LOOP_FADE_IN := 0.12
const LOOP_FADE_OUT := 0.3

static var _loops: Array = []


static func active_loops() -> Array:
	var alive: Array = []
	for p in _loops:
		if is_instance_valid(p) and not p.is_queued_for_deletion() and p.get_parent() != null and p.name == LOOP_NAME:
			alive.append(p)
	_loops = alive
	return alive


static func loop_slot_free(count: int) -> bool:
	return count < MAX_LOOPS


static func ensure_loop(fx: Node2D) -> AudioStreamPlayer2D:
	if fx == null or not fx.is_inside_tree() or DisplayServer.get_name() == "headless":
		return null
	var have: Node = fx.get_node_or_null(LOOP_NAME)
	if have != null:
		return have as AudioStreamPlayer2D
	var tree: SceneTree = fx.get_tree()
	if tree.current_scene == null or not ResourceLoader.exists(LOOP_STREAM_PATH):
		return null
	var vp: Viewport = tree.current_scene.get_viewport()
	var ear: Vector2 = vp.get_canvas_transform().affine_inverse() * (vp.get_visible_rect().size * 0.5)
	if ear.distance_to(fx.global_position) > MAX_DISTANCE or not loop_slot_free(active_loops().size()):
		return null
	var stream: AudioStream = load(LOOP_STREAM_PATH)
	var p := AudioStreamPlayer2D.new()
	p.name = LOOP_NAME
	p.stream = stream
	p.max_distance = MAX_DISTANCE
	p.volume_db = linear_to_db(SILENT)
	p.pitch_scale = 1.0 + randf_range(-PITCH_JITTER, PITCH_JITTER)
	fx.add_child(p)
	p.play(randf() * maxf(0.0, stream.get_length() - 0.1))
	_loops.append(p)
	p.create_tween().tween_property(p, "volume_db", LOOP_DB, LOOP_FADE_IN).from(linear_to_db(SILENT))
	return p


static func release_loop(fx: Node) -> void:
	if fx == null or not is_instance_valid(fx):
		return
	var p: AudioStreamPlayer2D = fx.get_node_or_null(LOOP_NAME) as AudioStreamPlayer2D
	if p == null:
		return
	_loops.erase(p)
	var tree: SceneTree = p.get_tree()
	if tree == null or tree.current_scene == null:
		p.queue_free()
		return
	var at: Vector2 = p.global_position
	p.name = "BurnLoopOut"
	p.get_parent().remove_child(p)
	tree.current_scene.add_child(p)
	p.global_position = at
	var tw: Tween = p.create_tween()
	tw.tween_property(p, "volume_db", linear_to_db(SILENT), LOOP_FADE_OUT)
	tw.tween_callback(p.queue_free)
