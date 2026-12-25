extends NpcActor
class_name StoryActor


const HEART: Texture2D = preload("res://assets/ui/house_bar/heart_small_red_100.png")
const TUCK_SHADER: Shader = preload("res://shaders/story_tuck.gdshader")
const TUCK_Z := 30
const BASE_Z := 1
const DOORWAY_Z := 2
const DOORSTEP_Z := 3
const SOFA_Z := 4
const DOOR_SPILL := 9.0
const MEAL_REST := 3
const MEAL_CUT := 30
const MEAL_SHIFT := {"left": 5, "right": -5, "up": 0, "down": 0}
const MEAL_DROP: Array[int] = [0, 2, 2]
const MEAL_BEATS: Array[float] = [0.55, 0.4, 0.5]
const BUBBLE_TOP := -59.0
const BUBBLE_GAP := 5.0
const DOOR_DEPTH := 29.0
const DOOR_SHADE := 0.72
const DOOR_SHADE_DEPTH := 20.0
const SEAT_FEET := {"up": Vector2(0.0, 6.0), "down": Vector2(0.0, 8.0), "right": Vector2(5.0, 7.0), "left": Vector2(-5.0, 7.0)}
const CHAIR_CLIPS: Array[String] = ["ride", "seated"]
const CHAIR_FRAME := 3
const BUBBLE_BASE := 132.0
const BUBBLE_MARGIN := 8.0
const HEAD_ROWS := 14
const TEXT_PX := 48.0
const BUBBLE_WIDTH := 560.0
const BUBBLE_FONT_WORLD := 16.0
const WALK_REF_SPEED := 46.0
const HEART_RISE := 15.0
const HEART_SECONDS := 1.7

var char_id: int = 0
var lift: float = 0.0
var bites: int = 0
var _sprite_rest: Vector2 = Vector2.ZERO
var _view_of: Callable = Callable()
var _bubble_at: Vector2 = Vector2.ZERO
var _doorway: Rect2 = Rect2()
var _emerge_y: float = INF
var _hop: Tween = null
var _meal_rest: Vector2 = Vector2.ZERO
var _meal_step: int = MEAL_REST
var _meal_t: float = 0.0


static func from_character(id: int) -> StoryActor:
	var a := StoryActor.new()
	var def: Dictionary = Characters.get_def(id)
	a.char_id = id
	a.name = "StoryChar%d" % id
	a.setup(load(String(def["frames"])) as SpriteFrames)
	a.sprite.scale = (def.get("scale", Vector2.ONE * BASE_SPRITE_SCALE) as Vector2) * EntityScale.SIZE
	a.sprite.offset = def.get("offset", SPRITE_OFFSET)
	var sh := Node2D.new()
	sh.name = "Shadow"
	a.add_child(sh)
	a.move_child(sh, 0)
	if GroundShadowScript.apply_to(sh, def):
		a.shadow = sh
	else:
		sh.queue_free()
	return a


static func from_frames(node_name: String, frames: SpriteFrames, shadow_radius: Vector2, shadow_y: float = SHADOW_Y) -> StoryActor:
	var a := StoryActor.new()
	a.name = node_name
	a.setup(frames)
	a.add_ground_shadow(shadow_radius, shadow_y)
	return a


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func stroll(points: PackedVector2Array, speed: float = WALK_SPEED) -> void:
	sprite.speed_scale = clampf(speed / WALK_REF_SPEED, 0.6, 1.6)
	walk_path(points, speed)


func hold(clip: String, dir: String, frame: int) -> void:
	pose(clip, dir)
	sprite.pause()
	sprite.frame = mini(frame, sprite.sprite_frames.get_frame_count(sprite.animation) - 1)


func sit_on(seat: Vector2, dir: String) -> void:
	stop_walking()
	set_feet(seat + (SEAT_FEET[dir] as Vector2))
	facing = dir
	if shadow != null:
		shadow.visible = false
	sit_still()


func sink_into(sofa: Vector2, dir: String) -> void:
	sit_on(sofa, dir)
	remove_from_group(GROUP)
	z_index = SOFA_Z


func sit_still() -> void:
	for c: String in CHAIR_CLIPS:
		if sprite.sprite_frames.has_animation("%s_%s" % [c, facing]):
			pose(c, facing)
			return
	hold("sit", facing, CHAIR_FRAME)


func _still(clip: String, frame: int) -> Image:
	var img: Image = sprite.sprite_frames.get_frame_texture(clip, frame).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


func lay_meal(dir: String) -> void:
	var eat: String = "eat_" + dir
	if not sprite.sprite_frames.has_animation(eat):
		return
	facing = dir
	sit_still()
	var seat: Image = _still(sprite.animation, sprite.frame)
	var size: Vector2i = seat.get_size()
	var frames: SpriteFrames = sprite.sprite_frames.duplicate()
	var meal: String = "dine_" + dir
	if frames.has_animation(meal):
		frames.remove_animation(meal)
	frames.add_animation(meal)
	for i in MEAL_REST:
		var bite: Image = _still(eat, mini(i, frames.get_frame_count(eat) - 1))
		var mix: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		mix.blit_rect(seat, Rect2i(0, MEAL_CUT, size.x, size.y - MEAL_CUT), Vector2i(0, MEAL_CUT))
		mix.blit_rect(bite, Rect2i(0, 0, size.x, MEAL_CUT - MEAL_DROP[i]), Vector2i(MEAL_SHIFT[dir], MEAL_DROP[i]))
		frames.add_frame(meal, ImageTexture.create_from_image(mix))
	frames.add_frame(meal, ImageTexture.create_from_image(seat))
	sprite.sprite_frames = frames


func dine(rest_lo: float, rest_hi: float, wait: float) -> void:
	if not sprite.sprite_frames.has_animation("dine_" + facing):
		return
	hold("dine", facing, MEAL_REST)
	bites = 0
	_meal_rest = Vector2(rest_lo, rest_hi)
	_meal_step = MEAL_REST
	_meal_t = wait


func _tick_meal(delta: float) -> void:
	if _locked_clip != "dine":
		_meal_rest = Vector2.ZERO
		return
	_meal_t -= delta
	if _meal_t > 0.0:
		return
	_meal_step = (_meal_step + 1) % (MEAL_REST + 1)
	if _meal_step == MEAL_REST:
		bites += 1
		_meal_t = randf_range(_meal_rest.x, _meal_rest.y)
	else:
		_meal_t = MEAL_BEATS[_meal_step]
	sprite.frame = _meal_step


func pose(clip: String, dir: String = "", speed: float = 1.0) -> void:
	sprite.speed_scale = speed
	if sprite.sprite_frames.has_animation("%s_%s" % [clip, dir if dir != "" else facing]):
		lock_clip(clip, dir)
	else:
		lock_clip("", dir)


func rest(dir: String = "") -> void:
	sprite.speed_scale = 1.0
	_locked_clip = ""
	play_idle(dir)


func look(dir: String) -> void:
	if facing != dir:
		play_idle(dir)


func speak(text: String, seconds: float, zoom: float, view: Callable, layer: CanvasLayer) -> void:
	if _bubble == null:
		return
	var k: float = TEXT_PX / (BUBBLE_FONT_WORLD * maxf(zoom, 0.1))
	_bubble.set("max_width", BUBBLE_WIDTH)
	if _bubble.get_parent() != layer:
		_bubble.reparent(layer, false)
	_bubble.scale = Vector2.ONE * k * ROOT_SCALE
	_bubble.set("tail_centered", true)
	_bubble_at = _head_point() + Vector2(0.0, BUBBLE_BASE * k - BUBBLE_GAP)
	(_bubble.get("_hide_timer") as Timer).wait_time = maxf(0.2, seconds)
	say(text)
	_view_of = view
	_carry_bubble()


func _carry_bubble() -> void:
	if not is_visible_in_tree():
		hush()
		return
	var view: Rect2 = _view_of.call()
	var unit: float = _bubble.scale.x
	_bubble.position = to_global(_bubble_at)
	_bubble.call("slide_box", (view.position.x + BUBBLE_MARGIN - _bubble.position.x) / unit, (view.end.x - BUBBLE_MARGIN - _bubble.position.x) / unit)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_bubble) and _bubble.get_parent() != self:
		_bubble.queue_free()


func hush() -> void:
	if _bubble != null:
		_bubble.visible = false


func _head_point() -> Vector2:
	var tex: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var img: Image = tex.get_image() if tex != null else null
	if img == null or img.is_empty():
		return Vector2(0.0, BUBBLE_TOP)
	var used: Rect2i = img.get_used_rect()
	if used.size.y <= 0:
		return Vector2(0.0, BUBBLE_TOP)
	var head: Rect2i = img.get_region(Rect2i(0, used.position.y, img.get_width(), mini(HEAD_ROWS, used.size.y))).get_used_rect()
	var x: float = float(head.position.x) + float(head.size.x) * 0.5 - float(img.get_width()) * 0.5
	if sprite.flip_h:
		x = -x
	return _sprite_rest + (sprite.offset + Vector2(x, float(used.position.y) - float(img.get_height()) * 0.5)) * sprite.scale


func tuck(cut_y: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = TUCK_SHADER
	m.set_shader_parameter("cut_y", cut_y)
	sprite.material = m
	z_index = TUCK_Z
	remove_from_group(GROUP)
	if shadow != null:
		shadow.visible = false


func untuck() -> void:
	_doorway = Rect2()
	_emerge_y = INF
	if shadow != null:
		shadow.visible = true
		shadow.modulate.a = 1.0
	sprite.material = null
	z_index = BASE_Z
	if not is_in_group(GROUP):
		add_to_group(GROUP)


func use_doorway(hole: Rect2) -> void:
	_doorway = hole
	z_index = DOORSTEP_Z
	remove_from_group(GROUP)
	_tick_doorway()


func rise_from(edge_y: float, local_y: float) -> void:
	tuck(edge_y)
	_emerge_y = local_y


func _tick_doorway() -> void:
	var inside: float = _doorway.end.y - feet().y
	if inside <= 0.0:
		if sprite.material != null:
			sprite.material = null
			z_index = DOORSTEP_Z
			if shadow != null:
				shadow.visible = true
				shadow.modulate.a = 1.0
		return
	if sprite.material == null:
		tuck(_doorway.end.y + 4.0)
		z_index = DOORWAY_Z
	var spill: float = 1.0 - smoothstep(0.0, DOOR_SPILL, inside)
	var m: ShaderMaterial = sprite.material
	m.set_shader_parameter("hole", Vector4(_doorway.position.x, _doorway.position.y, _doorway.end.x, _doorway.end.y + 4.0))
	m.set_shader_parameter("spill", spill)
	m.set_shader_parameter("shade", DOOR_SHADE * clampf(inside / DOOR_SHADE_DEPTH, 0.0, 1.0))
	if shadow != null:
		shadow.visible = spill > 0.0
		shadow.modulate.a = spill


func jump_to(at: Vector2, height: float, seconds: float) -> void:
	_kill_hop()
	var from: Vector2 = feet()
	if at.distance_to(from) > 0.5:
		facing = dir_from_vector(at - from, facing)
		_play("walk")
		sprite.speed_scale = 1.4
	_hop = create_tween()
	_hop.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_hop.tween_method(func(k: float) -> void:
		set_feet(from.lerp(at, k))
		lift = sin(k * PI) * height, 0.0, 1.0, seconds)
	_hop.tween_callback(func() -> void:
		lift = 0.0
		if not is_walking():
			rest())


func nod(height: float = 3.0, seconds: float = 0.24) -> void:
	_kill_hop()
	_hop = create_tween()
	_hop.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_hop.tween_method(func(k: float) -> void: lift = sin(k * PI) * height, 0.0, 1.0, seconds)
	_hop.tween_callback(func() -> void: lift = 0.0)


func heart(delay: float = 0.0, dx: float = 0.0) -> void:
	var s := Sprite2D.new()
	s.texture = HEART
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(2.0, 2.0)
	s.z_index = 60
	s.modulate.a = 0.0
	s.position = Vector2(dx * 2.0, -58.0)
	add_child(s)
	var tw: Tween = s.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	tw.tween_interval(maxf(0.001, delay))
	tw.tween_property(s, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(s, "position:y", -58.0 - HEART_RISE * 2.0, HEART_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "position:x", dx * 2.0 + 5.0, HEART_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.35)
	tw.tween_callback(s.queue_free)


func _kill_hop() -> void:
	if _hop != null and _hop.is_valid():
		_hop.kill()
	_hop = null
	lift = 0.0


func _behave(delta: float) -> void:
	if _meal_rest != Vector2.ZERO:
		_tick_meal(delta)
	if _bubble != null and _bubble.visible and _view_of.is_valid():
		_carry_bubble()
	if _doorway.has_area():
		_tick_doorway()
	elif feet().y < _emerge_y and _emerge_y < INF:
		untuck()
	if sprite != null:
		sprite.position = _sprite_rest + Vector2(0.0, roundf(-lift / ROOT_SCALE))
