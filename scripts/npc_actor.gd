extends Node2D
class_name NpcActor


signal arrived

const DepthOccludersScript := preload("res://scripts/depth_occluders.gd")
const ChatBubbleScript := preload("res://scripts/chat_bubble.gd")
const GroundShadowScript := preload("res://scripts/ground_shadow.gd")

const GROUP := &"npc_actors"
const ROOT_SCALE := 0.5
const BASE_SPRITE_SCALE := 2.2368375
const SPRITE_OFFSET := Vector2(0.0, -5.0)
const FEET_OFFSET: float = DepthOccludersScript.FEET_OFFSET
const BUBBLE_Y := 70.0
const SHADOW_Y := 25.7
const WALK_SPEED := 46.0
const ARRIVE_EPS := 1.5

var sprite: AnimatedSprite2D = null
var facing: String = "down"
var _path: PackedVector2Array = PackedVector2Array()
var _path_i: int = 0
var _speed: float = WALK_SPEED
var _bubble: Node2D = null
var _locked_clip: String = ""
var carry_prefix: String = ""
var carry_map: Dictionary = {}
var shadow: Node2D = null


func setup(frames: SpriteFrames) -> void:
	add_to_group(GROUP)
	scale = Vector2(ROOT_SCALE, ROOT_SCALE)
	z_index = 1
	sprite = AnimatedSprite2D.new()
	sprite.name = "AnimatedSprite2D"
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE * BASE_SPRITE_SCALE * EntityScale.SIZE
	sprite.offset = SPRITE_OFFSET
	add_child(sprite)
	_bubble = Node2D.new()
	_bubble.name = "ChatBubble"
	_bubble.set_script(ChatBubbleScript)
	_bubble.position = Vector2(0.0, BUBBLE_Y)
	add_child(_bubble)
	play_idle()


func add_ground_shadow(r: Vector2, y: float = SHADOW_Y) -> void:
	if shadow != null:
		return
	shadow = GroundShadowScript.new()
	shadow.name = "Shadow"
	shadow.position = Vector2(0.0, y * EntityScale.BODY_REL)
	shadow.set("radius", r * EntityScale.BODY_REL)
	add_child(shadow)
	move_child(shadow, 0)


func feet() -> Vector2:
	return position + Vector2(0.0, FEET_OFFSET)


func set_feet(p: Vector2) -> void:
	position = p - Vector2(0.0, FEET_OFFSET)


func is_walking() -> bool:
	return _path_i < _path.size()


func walk_path(points: PackedVector2Array, speed: float = WALK_SPEED) -> void:
	_path = points
	_path_i = 0
	_speed = speed
	_locked_clip = ""
	if not is_walking():
		play_idle()
		arrived.emit()


func stop_walking() -> void:
	_path = PackedVector2Array()
	_path_i = 0
	if _locked_clip == "":
		play_idle()


func play_idle(dir: String = "") -> void:
	if dir != "":
		facing = dir
	_play(_locked_clip if _locked_clip != "" else "idle")


func lock_clip(clip: String, dir: String = "") -> void:
	if dir != "":
		facing = dir
	_locked_clip = clip
	_path = PackedVector2Array()
	_path_i = 0
	_play(clip if clip != "" else "idle")


func unlock_clip() -> void:
	_locked_clip = ""
	play_idle()


func face_point(p: Vector2) -> void:
	var d: String = dir_from_vector(p - feet(), facing)
	if d != facing:
		facing = d
		if not is_walking():
			_play(_locked_clip if _locked_clip != "" else "idle")


func say(text: String) -> void:
	if _bubble != null and _bubble.has_method("show_message"):
		_bubble.show_message(TranslationServer.translate(text))


func current_clip() -> String:
	return String(sprite.animation) if sprite != null else ""


static func dir_from_vector(v: Vector2, current: String = "down") -> String:
	if v.length() < 0.001:
		return current
	var ax: float = absf(v.x)
	var ay: float = absf(v.y)
	var horizontal: bool = current == "left" or current == "right"
	if horizontal and ax > ay * 0.7:
		return "right" if v.x > 0.0 else "left"
	if not horizontal and ay > ax * 0.7:
		return "down" if v.y > 0.0 else "up"
	if ax > ay:
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"


func _play(base: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var clip: String = "%s_%s" % [base, facing]
	if carry_prefix != "":
		var carried: String = "%s%s_%s" % [carry_prefix, String(carry_map.get(base, "idle")), facing]
		if sprite.sprite_frames.has_animation(carried):
			clip = carried
	if not sprite.sprite_frames.has_animation(clip):
		return
	if sprite.animation != StringName(clip) or not sprite.is_playing():
		sprite.play(clip)


func _process(delta: float) -> void:
	_step_walk(delta)
	_behave(delta)


func _step_walk(delta: float) -> void:
	if not is_walking():
		return
	var cur: Vector2 = feet()
	var target: Vector2 = _path[_path_i]
	var to: Vector2 = target - cur
	var dist: float = to.length()
	var step: float = _speed * delta
	if dist <= maxf(step, ARRIVE_EPS):
		set_feet(target)
		_path_i += 1
		if not is_walking():
			_path = PackedVector2Array()
			_path_i = 0
			play_idle()
			arrived.emit()
		return
	facing = dir_from_vector(to, facing)
	set_feet(cur + to / dist * step)
	_play("walk")


func _behave(_delta: float) -> void:
	pass


static func live_players(tree: SceneTree) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for group_name in ["player", "remote_players"]:
		for n in tree.get_nodes_in_group(group_name):
			if n is Node2D and is_instance_valid(n) and n.get("is_dead") != true:
				out.append(n as Node2D)
	return out
