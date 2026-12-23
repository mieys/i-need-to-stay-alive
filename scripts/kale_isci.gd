extends Node2D


const EntityScaleScript := preload("res://scripts/entity_scale.gd")
const FRAMES: Array = [preload("res://assets/characters/isci_erkek_frames.tres"), preload("res://assets/characters/isci_kadin_frames.tres")]
const ShadowScript := preload("res://scripts/shadow_blob.gd")
const SHADOW_SIZE := Vector2(8.4, 2.8)
const CharAnim := preload("res://scripts/char_anim.gd")
const PixelDrawScript := preload("res://scripts/pixel_draw.gd")
const KaleSesScript := preload("res://scripts/kale_ses.gd")
const TreeFallScript := preload("res://scripts/tree_fall_fx.gd")
const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")

const SPEED := 42.0
const CHOP_SECONDS := 8.0
const FALL_LEAD := 5.4
const TREE_UP := 11.0
const FALL_DIR := -1
const ARMS := Vector2(0, -16)
const DROP_SECONDS := 1.2
const BASE_SCALE := 1.27575
const FEET := 12.75

var gender: int = 0
var start_path := PackedVector2Array()
var out_path := PackedVector2Array()
var back_path := PackedVector2Array()
var t: float = 0.0
var fells: bool = true
var carrying: bool = false
var _anim: AnimatedSprite2D = null
var _fall: Node2D = null
var _stamp: Dictionary = {}
var _down: bool = false


func setup(g: int, first: PackedVector2Array, out_p: PackedVector2Array, back_p: PackedVector2Array, at_t: float) -> void:
	gender = clampi(g, 0, 1)
	start_path = first
	out_path = out_p
	back_path = back_p
	t = at_t


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shadow: Node2D = ShadowScript.new()
	shadow.scale = SHADOW_SIZE
	add_child(shadow)
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = FRAMES[gender]
	_anim.scale = Vector2.ONE * BASE_SCALE * EntityScaleScript.SIZE
	_anim.position = Vector2(0, -FEET)
	_anim.offset = Vector2(0, -5)
	_anim.frame_changed.connect(_on_frame_changed)
	add_child(_anim)
	apply_pose(pose_at(t))
	if fells:
		_setup_tree()
		_tick_tree(tree_age(t))


func _exit_tree() -> void:
	if _down and not _stamp.is_empty() and is_instance_valid(_stamp["layer"]):
		TreeFallScript.set_tiles(_stamp["layer"], _stamp["tiles"], true)
	_down = false
	if _fall != null and is_instance_valid(_fall):
		_fall.queue_free()


static func path_length(p: PackedVector2Array) -> float:
	var sum: float = 0.0
	for i in range(1, p.size()):
		sum += p[i - 1].distance_to(p[i])
	return sum


static func along(p: PackedVector2Array, dist: float) -> Array:
	var left: float = maxf(0.0, dist)
	for i in range(1, p.size()):
		var seg: float = p[i - 1].distance_to(p[i])
		if left <= seg and seg > 0.0:
			return [p[i - 1].lerp(p[i], left / seg), p[i] - p[i - 1]]
		left -= seg
	return [p[p.size() - 1], p[p.size() - 1] - p[maxi(0, p.size() - 2)]]


func first_trip() -> float:
	return path_length(start_path) / SPEED


func cycle_length() -> float:
	return path_length(out_path) / SPEED + CHOP_SECONDS + path_length(back_path) / SPEED + DROP_SECONDS


func deliveries_at(time: float) -> int:
	var first: float = first_trip() + CHOP_SECONDS + path_length(back_path) / SPEED
	if time < first:
		return 0
	return 1 + int((time - first) / cycle_length())


func pose_at(time: float) -> Dictionary:
	var first: float = first_trip()
	if time < first:
		var a: Array = along(start_path, time * SPEED)
		return {"pos": a[0], "dir": a[1], "clip": "walk", "log": false}
	var u: float = time - first
	var chop_back: float = CHOP_SECONDS + path_length(back_path) / SPEED + DROP_SECONDS
	if u >= chop_back:
		u = fmod(u - chop_back, cycle_length())
		var go: float = path_length(out_path) / SPEED
		if u < go:
			var b: Array = along(out_path, u * SPEED)
			return {"pos": b[0], "dir": b[1], "clip": "walk", "log": false}
		u -= go
	if u < CHOP_SECONDS:
		return {"pos": back_path[0], "dir": Vector2.UP, "clip": "chop" if u < CHOP_SECONDS - FALL_LEAD else "idle", "log": false}
	u -= CHOP_SECONDS
	var home: float = path_length(back_path) / SPEED
	if u < home:
		var c: Array = along(back_path, u * SPEED)
		return {"pos": c[0], "dir": c[1], "clip": "carry", "log": true}
	return {"pos": back_path[back_path.size() - 1], "dir": Vector2.DOWN, "clip": "idle", "log": false}


func apply_pose(pose: Dictionary) -> void:
	global_position = pose["pos"]
	carrying = bool(pose["log"])
	if _anim == null:
		return
	var clip: String = "%s_%s" % [pose["clip"], CharAnim.facing_of(pose["dir"])]
	if _anim.animation != StringName(clip) or not _anim.is_playing():
		_anim.play(clip)


func advance(delta: float) -> int:
	var before: int = deliveries_at(t)
	t += delta
	apply_pose(pose_at(t))
	_tick_tree(tree_age(t))
	return deliveries_at(t) - before


func tree_age(time: float) -> float:
	var first: float = first_trip()
	if time < first:
		return -1.0
	var u: float = time - first
	var chop_back: float = CHOP_SECONDS + path_length(back_path) / SPEED + DROP_SECONDS
	if u >= chop_back:
		u = fmod(u - chop_back, cycle_length()) - path_length(out_path) / SPEED
	var start: float = CHOP_SECONDS - FALL_LEAD
	return u - start if u >= start else -1.0


func _setup_tree() -> void:
	var forest: TileMapLayer = GameManager.get_forest_layer()
	var harita: Node = TerrainCollisionScript._find_harita(forest) if forest != null else null
	_stamp = TreeFallScript.find_stamp(harita, back_path[0] - Vector2(0, TREE_UP))
	if _stamp.is_empty():
		return
	_fall = TreeFallScript.make(get_tree().current_scene, harita, _stamp["layer"], _stamp["tiles"])


func _tick_tree(age: float) -> void:
	if _fall == null or not is_instance_valid(_fall) or not is_instance_valid(_stamp["layer"]):
		return
	if age < 0.0:
		if _down:
			_down = false
			TreeFallScript.set_tiles(_stamp["layer"], _stamp["tiles"], true)
			_fall.call("clear")
			if _near_view():
				PixelDrawScript.spawn_burst(get_tree().current_scene, back_path[0] - Vector2(0, TREE_UP + 30.0), "leaf", 12, 60.0, 0.6)
		return
	if _down:
		return
	_down = true
	TreeFallScript.set_tiles(_stamp["layer"], _stamp["tiles"], false)
	_fall.call("fell", FALL_DIR, self, ARMS, age)
	if age < 0.5:
		KaleSesScript.fall(get_tree(), back_path[0] - Vector2(0, TREE_UP), KaleSesScript.WORKER_FALL_DB, KaleSesScript.WORKER_FALL_DISTANCE)


func _on_frame_changed() -> void:
	if not KaleSesScript.is_hit_frame(_anim) or not _near_view():
		return
	PixelDrawScript.spawn_burst(get_tree().current_scene, global_position + Vector2(randf_range(-5.0, 5.0), -14.0), "wood", 4, 45.0, 0.35)
	KaleSesScript.chop(get_tree(), global_position + Vector2(0.0, -14.0), KaleSesScript.WORKER_DB)


func _near_view() -> bool:
	var p: Node = get_tree().get_first_node_in_group("player")
	return p is Node2D and (p as Node2D).global_position.distance_to(global_position) < 420.0
