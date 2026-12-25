extends Node
class_name StoryDirector


signal finished
signal started
signal skip_requested
signal _never

const Loc := preload("res://scripts/localization.gd")
const UiHideScript := preload("res://scripts/ui_hide.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const AudioBuses := preload("res://scripts/audio_buses.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const PuppetScript := preload("res://scripts/house_raid_cinematic.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const PROFILE_KEY := "hikaye"
const COVER_LAYER := 95
const MIN_ZOOM := 2.0
const MAX_ZOOM := 6.0
const BAR_RATIO := 0.105
const BAR_SECONDS := 0.9
const SKIP_HOLD := 0.9
const SKIP_DECAY := 2.2
const SKIP_HINT_AFTER := 1.2
const CAPTION_SIZE := 48
const HINT_SIZE := 32
const LEAVE_SECONDS := 1.1
const SKIP_FADE := 0.45
const SETTLE_FRAMES := 4
const KEEP_LAYERS: Array[StringName] = [&"VignetteOverlay", &"SunClouds", &"AtmosphereOverlay", &"AtesBocekleri", &"SunLight", &"Kelebekler"]
const SKY_KEYS: Array[String] = ["rain_intensity", "wind_intensity", "storm_intensity"]
const PROP_Z := 1
const VOICE_LAYER := 2
const CHAR_SKIP_ACTIONS: Array[StringName] = [&"interact", &"ui_accept"]

var house: Node = null
var main: Node = null
var cast: Array[Dictionary] = []
var camera: Camera2D = null
var stage: Node2D = null
var room: Node2D = null
var season: StorySeason = null
var birds: StoryBirds = null
var clock: float = 15.0
var clock_speed: float = 0.0
var sky: Vector3 = Vector3.ZERO
var running: bool = false
var votes: int = 0
var votes_needed: int = 1

var _done: bool = false
var _torn: bool = false
var _taken: bool = false
var _zoom: float = 3.0
var _follow: Node2D = null
var _follow_offset: Vector2 = Vector2.ZERO
var _pan: Tween = null
var _layer: CanvasLayer = null
var _voices: CanvasLayer = null
var _cover: ColorRect = null
var _shot: TextureRect = null
var _bar_top: ColorRect = null
var _bar_bottom: ColorRect = null
var _bar_k: float = 0.0
var _caption: Label = null
var _caption_tw: Tween = null
var _wait_label: Label = null
var _hint: Label = null
var _hint_fill: ColorRect = null
var _hint_back: ColorRect = null
var _hold: float = 0.0
var _hint_alpha: float = 0.0
var _asked_skip: bool = false
var _age: float = 0.0
var _script_node: Node = null
var _hidden: Array[Node] = []
var _hidden_people: Array[Node] = []
var _frozen: Dictionary = {}
var _old_camera: Camera2D = null
var _old_atmo: Dictionary = {}
var _ending: Dictionary = {}
var _atmo: Node = null
var _loops: Dictionary = {}
var _erased: Array[Dictionary] = []
var _wade: Node = null
var _waders: Array[Node2D] = []


static func script_path() -> String:
	return str(MapProfilesScript.current().get(PROFILE_KEY, ""))


static func has_story() -> bool:
	var p: String = script_path()
	return p != "" and ResourceLoader.exists(p)


func setup(h: Node) -> void:
	house = h
	main = h.get_parent()


func _ready() -> void:
	name = "StoryDirector"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 90
	_build_screen()


func _build_screen() -> void:
	_voices = CanvasLayer.new()
	_voices.name = "StoryVoices"
	_voices.layer = VOICE_LAYER
	_voices.follow_viewport_enabled = true
	add_child(_voices)
	_layer = CanvasLayer.new()
	_layer.name = "StoryLayer"
	_layer.layer = COVER_LAYER
	add_child(_layer)
	_shot = TextureRect.new()
	_shot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shot.stretch_mode = TextureRect.STRETCH_SCALE
	_shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shot.visible = false
	_layer.add_child(_shot)
	_cover = _full_rect(Color(0.0, 0.0, 0.0, 0.0))
	_bar_top = _full_rect(Color.BLACK)
	_bar_bottom = _full_rect(Color.BLACK)
	_caption = _label(CAPTION_SIZE)
	_caption.modulate.a = 0.0
	_wait_label = _label(HINT_SIZE)
	_wait_label.visible = false
	_hint = _label(HINT_SIZE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.modulate.a = 0.0
	_hint_back = _full_rect(Color(HudTheme.STRIPE, 0.0))
	_hint_fill = _full_rect(Color(HudTheme.TEXT, 0.0))
	_layout()


func _full_rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(r)
	return r


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", preload("res://assets/fonts/m5x7.ttf"))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", HudTheme.TEXT)
	l.add_theme_color_override("font_outline_color", HudTheme.OUTLINE)
	l.add_theme_constant_override("outline_size", 12 if size >= CAPTION_SIZE else 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_layer.add_child(l)
	return l


func _layout() -> void:
	var s: Vector2 = _screen()
	var bar: float = roundf(s.y * BAR_RATIO * _bar_k)
	_cover.position = Vector2.ZERO
	_cover.size = s
	_bar_top.position = Vector2.ZERO
	_bar_top.size = Vector2(s.x, bar)
	_bar_bottom.position = Vector2(0.0, s.y - bar)
	_bar_bottom.size = Vector2(s.x, bar)
	_wait_label.position = Vector2(0.0, s.y * 0.5 - 40.0)
	_wait_label.size = Vector2(s.x, 80.0)
	var full: float = s.y * BAR_RATIO
	_hint.position = Vector2(s.x - 760.0, s.y - full)
	_hint.size = Vector2(720.0, full - 8.0)
	_hint_back.position = Vector2(s.x - 220.0, s.y - full * 0.28)
	_hint_back.size = Vector2(180.0, 6.0)
	_hint_fill.position = _hint_back.position
	_hint_fill.size = Vector2(roundf(180.0 * clampf(_hold / SKIP_HOLD, 0.0, 1.0)), 6.0)


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func cover_now(waiting: bool) -> void:
	_cover.color.a = 1.0
	_wait_label.text = Loc.t("Oyuncular bekleniyor...") if waiting else ""
	_wait_label.visible = waiting


func begin(p_cast: Array[Dictionary]) -> void:
	if running or _done:
		return
	running = true
	cast = p_cast
	_play()


func _play() -> void:
	if _cover.color.a < 0.99:
		await fade_out(0.6)
	if _done:
		return
	_wait_label.visible = false
	_take_over()
	_bar_k = 1.0
	_layout()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	if _done:
		return
	started.emit()
	_script_node = (load(script_path()) as GDScript).new()
	_script_node.name = "StoryScript"
	add_child(_script_node)
	await _script_node.call("play", self)
	await fade_out(0.4)
	_finish()


func is_done() -> bool:
	return _done


func set_votes(n: int, needed: int) -> void:
	votes = n
	votes_needed = maxi(1, needed)


func skip() -> void:
	if _done:
		return
	_done = true
	_kill_pan()
	if running and is_inside_tree():
		var tw: Tween = _tween()
		tw.tween_property(_cover, "color:a", 1.0, SKIP_FADE)
		tw.tween_callback(func() -> void: finished.emit())
	else:
		finished.emit()


func _finish() -> void:
	if _done:
		return
	_done = true
	_cover.color.a = 1.0
	finished.emit()


func leave() -> void:
	_done = true
	if _torn:
		return
	_tear_down()
	_wait_label.visible = false
	_caption.visible = false
	_hint.visible = false
	_hint_back.visible = false
	_hint_fill.visible = false
	_shot.visible = false
	if not is_inside_tree():
		return
	var tw: Tween = _tween().set_parallel(true)
	tw.tween_property(_cover, "color:a", 0.0, LEAVE_SECONDS)
	tw.tween_method(func(k: float) -> void:
		_bar_k = k
		_layout(), _bar_k, 0.0, LEAVE_SECONDS)
	tw.chain().tween_callback(queue_free)


func _exit_tree() -> void:
	_tear_down()


func _take_over() -> void:
	if _taken or _torn:
		return
	_taken = true
	GameManager.story_active = true
	_old_camera = get_viewport().get_camera_2d()
	camera = Camera2D.new()
	camera.name = "StoryCamera"
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	stage = Node2D.new()
	stage.name = "StoryStage"
	stage.y_sort_enabled = true
	main.add_child(stage)
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	season = StorySeason.new()
	main.add_child(season)
	birds = StoryBirds.new()
	main.add_child(birds)
	var interior: Node2D = house.call("interior_node")
	if interior != null:
		room = Node2D.new()
		room.name = "StoryRoom"
		room.y_sort_enabled = true
		interior.add_child(room)
	house.set_process(false)
	for n: Node in [house.call("get_babaanne"), house.call("get_bebek")]:
		if is_instance_valid(n):
			_frozen[n] = [n.process_mode, n.get("visible")]
			n.process_mode = Node.PROCESS_MODE_DISABLED
			n.set("visible", false)
	_atmo = main.get_node_or_null("Atmosphere")
	if _atmo != null:
		for k: String in ["cycle_time", "weather", "_weather_remaining", "wind_angle"] + SKY_KEYS:
			_old_atmo[k] = _atmo.get(k)
		clock = float(_atmo.get("cycle_time"))
	var ending: Variant = (load(script_path()) as GDScript).get_script_constant_map().get("ENDING")
	_ending = ending if ending is Dictionary else {}
	_wade = main.get_node_or_null("WadeFx")
	_hide_world_ui()


func _tear_down() -> void:
	if _torn:
		return
	_torn = true
	_kill_pan()
	for n: AudioStreamPlayer in _loops.values():
		if is_instance_valid(n):
			_fade_free(n, 1.2)
	_loops.clear()
	if not _taken:
		return
	restore_tiles()
	critters("AtesBocekleri", true)
	critters("Harita/Kelebekler", true)
	GameManager.story_active = false
	GameManager.story_outdoors = false
	for n: Node in [stage, room, season, birds, _script_node]:
		if is_instance_valid(n):
			n.queue_free()
	for n: Node in _hidden:
		if is_instance_valid(n) and not (n.is_in_group(UiHideScript.GROUP_SCREEN) and UiHideScript.hidden):
			n.set("visible", true)
	_hidden.clear()
	for n: Node in _hidden_people:
		if is_instance_valid(n):
			n.set("visible", true)
	_hidden_people.clear()
	for n: Node in _frozen:
		if is_instance_valid(n):
			n.process_mode = _frozen[n][0]
			n.set("visible", _frozen[n][1])
	_frozen.clear()
	if is_instance_valid(_atmo):
		for k: String in _old_atmo:
			_atmo.set(k, _old_atmo[k])
		if not _ending.is_empty() and _atmo.is_inside_tree():
			_atmo.call("open_in_storm", _ending["clock"], _ending["sky"], _ending["wind"])
	if is_instance_valid(house) and house.is_inside_tree():
		house.set_process(true)
		house.call("set_cinematic_view", true)
	var p: Node = _player()
	if p != null and p.has_method("set_menu_input_locked") and not get_tree().paused:
		p.call("set_menu_input_locked", false)
	if is_instance_valid(camera):
		camera.enabled = false
		camera.queue_free()
	if is_instance_valid(_old_camera) and _old_camera.is_inside_tree():
		_old_camera.make_current()


func _player() -> Node:
	return get_tree().get_first_node_in_group("player") if is_inside_tree() else null


func _hide_world_ui() -> void:
	for n: Node in get_tree().get_nodes_in_group(UiHideScript.GROUP_SCREEN):
		_hide(n)
	for n: Node in main.get_children():
		if n is CanvasLayer and not KEEP_LAYERS.has(n.name) and n != main.get("pause_menu_instance"):
			_hide(n)
	var prompt: Variant = house.get("_prompt_label")
	if prompt is CanvasItem:
		(prompt as CanvasItem).visible = false
	for g: String in ["player", "remote_players", "pets"]:
		for n: Node in get_tree().get_nodes_in_group(g):
			if n is CanvasItem and (n as CanvasItem).visible:
				(n as CanvasItem).visible = false
				if not _hidden_people.has(n):
					_hidden_people.append(n)


func _hide(n: Node) -> void:
	if n == _layer or not is_instance_valid(n) or not bool(n.get("visible")):
		return
	n.set("visible", false)
	if not _hidden.has(n):
		_hidden.append(n)


func _input(event: InputEvent) -> void:
	if not running or _torn:
		return
	if event.is_action("pause_game") or event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_age += delta
	if _torn:
		return
	if _taken:
		clock = fposmod(clock + clock_speed * delta, 600.0)
		if is_instance_valid(_atmo):
			_atmo.set("cycle_time", clock)
			_atmo.set("weather", 0)
			for i in SKY_KEYS.size():
				_atmo.set(SKY_KEYS[i], sky[i])
		var p: Node = _player()
		if p != null and p.has_method("set_menu_input_locked"):
			p.call("set_menu_input_locked", true)
		_hide_world_ui()
		if get_viewport().get_camera_2d() != camera:
			camera.make_current()
		if is_instance_valid(_follow):
			camera.global_position = _follow.global_position + _follow_offset
		_wet(delta)
	_tick_skip(delta)
	_layout()


func _tick_skip(delta: float) -> void:
	if not running or _done:
		_hint.modulate.a = move_toward(_hint.modulate.a, 0.0, delta * 4.0)
		_hint_back.color.a = 0.0
		_hint_fill.color.a = 0.0
		return
	var held: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	for a: StringName in CHAR_SKIP_ACTIONS:
		held = held or Input.is_action_pressed(a)
	if _age < 0.6 or _asked_skip:
		held = false
	_hold = minf(SKIP_HOLD, _hold + delta) if held else maxf(0.0, _hold - delta * SKIP_DECAY)
	var want: float = 1.0 if held or _hold > 0.0 or _asked_skip else (0.55 if _age > SKIP_HINT_AFTER else 0.0)
	_hint_alpha = move_toward(_hint_alpha, want, delta * 3.0)
	_hint.modulate.a = _hint_alpha
	_hint_back.color.a = _hint_alpha if _hold > 0.0 else 0.0
	_hint_fill.color.a = _hint_alpha if _hold > 0.0 else 0.0
	if _asked_skip or votes > 0:
		_hint.text = Loc.t("Atlamak isteyen: %d/%d") % [votes, votes_needed]
	elif DisplayServer.is_touchscreen_available() and OS.has_feature("mobile"):
		_hint.text = Loc.t("Geçmek için basılı tut")
	else:
		_hint.text = Loc.t("Geçmek için %s basılı tut") % GameManager.get_action_hint_label("interact")
	if _hold >= SKIP_HOLD and not _asked_skip:
		_asked_skip = true
		_hold = 0.0
		skip_requested.emit()


func wait(seconds: float) -> void:
	if _done:
		await _never
	var t := Timer.new()
	t.one_shot = true
	t.process_mode = Node.PROCESS_MODE_PAUSABLE
	t.ignore_time_scale = true
	add_child(t)
	t.start(maxf(0.01, seconds))
	await t.timeout
	t.queue_free()
	if _done:
		await _never


func wait_walk(actors: Array, timeout: float = 12.0) -> void:
	var t: float = 0.0
	while t < timeout:
		var busy: bool = false
		for a: Variant in actors:
			if is_instance_valid(a) and (a as StoryActor).is_walking():
				busy = true
				break
		if not busy:
			return
		await wait(0.05)
		t += 0.05


func _tween() -> Tween:
	var tw: Tween = create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	return tw


func fade_in(seconds: float) -> void:
	_tween().tween_property(_cover, "color:a", 0.0, seconds)
	await wait(seconds)


func fade_out(seconds: float) -> void:
	_tween().tween_property(_cover, "color:a", 1.0, seconds)
	await wait(seconds)


func zoom_for(view_h: float) -> float:
	return clampf(roundf(_screen().y / view_h), MIN_ZOOM, MAX_ZOOM)


func view_rect() -> Rect2:
	var s: Vector2 = _screen() / _zoom
	return Rect2(camera.global_position - s * 0.5, s)


func zoom() -> float:
	return _zoom


func cut(center: Vector2, view_h: float, indoors: bool = false) -> void:
	_kill_pan()
	_follow = null
	_zoom = zoom_for(view_h)
	camera.zoom = Vector2.ONE * _zoom
	camera.global_position = center.round()
	GameManager.story_outdoors = not indoors
	house.call("set_cinematic_view", indoors)


func room_point(local: Vector2, view_h: float) -> Vector2:
	var at: Vector2 = room.to_global(local)
	var r: Rect2 = house.call("interior_view_rect")
	var half: Vector2 = _screen() / zoom_for(view_h) * 0.5
	half.y *= 1.0 - BAR_RATIO * 2.0
	at.x = r.get_center().x if r.size.x <= half.x * 2.0 else clampf(at.x, r.position.x + half.x, r.end.x - half.x)
	at.y = r.get_center().y if r.size.y <= half.y * 2.0 else clampf(at.y, r.position.y + half.y, r.end.y - half.y)
	return at


func pan(center: Vector2, seconds: float, trans: int = Tween.TRANS_SINE, ease_type: int = Tween.EASE_IN_OUT) -> void:
	_kill_pan()
	_follow = null
	_pan = _tween()
	_pan.tween_property(camera, "global_position", center, seconds).set_trans(trans).set_ease(ease_type)


func follow(n: Node2D, offset: Vector2) -> void:
	_kill_pan()
	_follow = n
	_follow_offset = offset


func _kill_pan() -> void:
	if _pan != null and _pan.is_valid():
		_pan.kill()
	_pan = null


func dissolve(change: Callable, seconds: float = 1.2) -> void:
	_caption.visible = false
	_hint.visible = false
	var tex: ImageTexture = null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if _done:
			await _never
		var img: Image = get_viewport().get_texture().get_image()
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_caption.visible = true
	_hint.visible = true
	if tex != null:
		_shot.texture = tex
		_shot.modulate.a = 1.0
		_shot.visible = true
		_shot.size = _screen()
	change.call()
	await wait(0.06)
	if _cover.color.a > 0.0:
		_tween().tween_property(_cover, "color:a", 0.0, seconds)
	if tex != null:
		var tw: Tween = _tween()
		tw.tween_property(_shot, "modulate:a", 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func() -> void:
			_shot.visible = false
			_shot.texture = null)
	await wait(seconds)


func caption(text: String, seconds: float, center: bool = false) -> void:
	if _caption_tw != null and _caption_tw.is_valid():
		_caption_tw.kill()
	var s: Vector2 = _screen()
	var bar: float = s.y * BAR_RATIO
	_caption.text = Loc.t(text)
	_caption.position = Vector2(0.0, s.y * 0.5 - 60.0) if center else Vector2(0.0, s.y - bar)
	_caption.size = Vector2(s.x, 120.0 if center else bar)
	_caption_tw = _tween()
	_caption_tw.tween_property(_caption, "modulate:a", 1.0, 0.9)
	_caption_tw.tween_interval(maxf(0.1, seconds - 1.8))
	_caption_tw.tween_property(_caption, "modulate:a", 0.0, 0.9)


func say(a: StoryActor, text: String, seconds: float) -> void:
	if not is_instance_valid(a):
		return
	a.speak(text, seconds, _zoom, view_rect, _voices)
	a.nod()
	await wait(seconds + 0.15)


func weather(rain: float, wind: float, storm: float, seconds: float = 0.0) -> void:
	var goal := Vector3(rain, wind, storm)
	if seconds <= 0.0:
		sky = goal
		return
	_tween().tween_property(self, "sky", goal, seconds)


func critters(layer_name: String, on: bool) -> void:
	var l: Node = main.get_node_or_null(layer_name) if is_instance_valid(main) else null
	if l == null:
		return
	l.set_process(on)
	if not on:
		l.set("visible", false)


func wind_from(angle: float) -> void:
	if is_instance_valid(_atmo):
		_atmo.set("wind_angle", angle)


func flash(power: float, shake: float = 0.0) -> void:
	var storm: Node = _atmo.get("_storm") if is_instance_valid(_atmo) else null
	if is_instance_valid(storm):
		storm.set("flash", maxf(float(storm.get("flash")), power))
	if shake > 0.0:
		CameraShakeScript.add(shake)


func prop(tex: Texture2D, region: Rect2, base: Vector2, parent: Node2D = null, z: int = PROP_Z) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.region_enabled = true
	s.region_rect = region
	s.centered = false
	s.z_index = z
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.offset = Vector2(-floorf(region.size.x * 0.5), NpcActor.FEET_OFFSET - region.size.y)
	s.position = base - Vector2(0.0, NpcActor.FEET_OFFSET)
	(parent if parent != null else stage).add_child(s)
	return s


func loop(key: String, stream: AudioStream, db: float, fade: float = 1.5, music: bool = false) -> void:
	var p: AudioStreamPlayer = _loops.get(key)
	if p == null or not is_instance_valid(p):
		p = AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		p.stream = stream
		p.volume_db = -60.0
		if music:
			p.bus = AudioBuses.music_bus()
		add_child(p)
		p.finished.connect(p.play)
		p.play()
		_loops[key] = p
	_tween().tween_property(p, "volume_db", db, maxf(0.01, fade))


func stop_loop(key: String, fade: float = 1.5) -> void:
	var p: AudioStreamPlayer = _loops.get(key)
	_loops.erase(key)
	if is_instance_valid(p):
		_fade_free(p, fade)


func _fade_free(p: AudioStreamPlayer, seconds: float) -> void:
	if not is_inside_tree():
		p.queue_free()
		return
	var tw: Tween = _tween()
	tw.tween_property(p, "volume_db", -60.0, seconds)
	tw.tween_callback(p.queue_free)


func sound(stream: AudioStream, db: float = -6.0, pitch: float = 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func put(a: Node2D, feet: Vector2, dir: String = "", parent: Node2D = null) -> void:
	var home: Node2D = parent if parent != null else stage
	if a.get_parent() != home:
		if a.get_parent() != null:
			a.get_parent().remove_child(a)
		home.add_child(a)
	a.visible = true
	a.modulate.a = 1.0
	if a is StoryActor:
		(a as StoryActor).stop_walking()
		(a as StoryActor).set_feet(feet)
		(a as StoryActor).rest(dir)
	else:
		a.position = feet


func hide_tiles(layer_path: String, cells: Array[Vector2i]) -> void:
	var harita: Node = main.get_node_or_null("Harita")
	var layer: TileMapLayer = harita.get_node_or_null(layer_path) as TileMapLayer if harita != null else null
	if layer == null:
		return
	var tiles: Array = []
	for c: Vector2i in cells:
		var sid: int = layer.get_cell_source_id(c)
		if sid >= 0:
			tiles.append({"cell": c, "sid": sid, "atlas": layer.get_cell_atlas_coords(c), "alt": layer.get_cell_alternative_tile(c)})
	var rec: Dictionary = {"layer": layer, "tiles": tiles, "saved": {}}
	_erased.append(rec)
	for t: Dictionary in tiles:
		layer.erase_cell(t["cell"])
	for occ: Node in get_tree().get_nodes_in_group("depth_occluders"):
		if occ.has_method("set_object_tiles"):
			occ.call("set_object_tiles", layer, tiles, false, rec["saved"])


func tiles_hidden() -> bool:
	return not _erased.is_empty()


func restore_tiles() -> void:
	for rec: Dictionary in _erased:
		var layer: TileMapLayer = rec["layer"]
		if not is_instance_valid(layer) or not layer.is_inside_tree():
			continue
		for t: Dictionary in rec["tiles"]:
			layer.set_cell(t["cell"], int(t["sid"]), t["atlas"], int(t["alt"]))
		for occ: Node in layer.get_tree().get_nodes_in_group("depth_occluders"):
			if occ.has_method("set_object_tiles"):
				occ.call("set_object_tiles", layer, rec["tiles"], true, rec["saved"])
	_erased.clear()


func puppet(creature: String, at: Vector2) -> Node2D:
	var path: String = "res://scenes/creatures/enemy_%s.tscn" % creature
	var p: PuppetScript.Puppet = PuppetScript.Puppet.new()
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	p.z_index = 1
	var src: Node = (load(path) as PackedScene).instantiate() if ResourceLoader.exists(path) else null
	if src == null or not p.build(src):
		p.build_placeholder()
	if src != null:
		src.free()
	stage.add_child(p)
	p.position = at
	_waders.append(p)
	return p


func clear_puppets() -> void:
	for p: Node2D in _waders:
		if is_instance_valid(p):
			p.queue_free()
	_waders.clear()


func _wet(delta: float) -> void:
	if _waders.is_empty() or not is_instance_valid(_wade) or not _wade.has_method("_update"):
		return
	var view: Rect2 = view_rect().grow(64.0)
	for i in range(_waders.size() - 1, -1, -1):
		if is_instance_valid(_waders[i]):
			_wade.call("_update", _waders[i], view, delta, true)
		else:
			_waders.remove_at(i)
