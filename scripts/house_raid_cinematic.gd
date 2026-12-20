extends Node
class_name HouseRaidCinematic


signal finished

const DamageFx := preload("res://scripts/house_damage_fx.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const UiHideScript := preload("res://scripts/ui_hide.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")

const FALLBACK_SCENE := "res://scenes/creatures/enemy_zombie1.tscn"
const SOURCE_RANGE := 2600.0
const MAX_SOURCE_SCALE := 1.6
const PUPPETS := 3
const DOOR_VIEW_H := 330.0
const ROOM_VIEW_H := 290.0
const MIN_ZOOM := 2.0
const MAX_ZOOM := 6.0
const PAN_SECONDS := 0.8
const WARD_BREAK_AT := 0.2
const WALK_SPEED := 120.0
const RUSH_SPEED := 150.0
const ARRIVE_TIMEOUT := 1.8
const DOOR_HITS := 3
const DOOR_HIT_GAP := 0.3
const SMASH_HOLD := 0.25
const RUSH_SECONDS := 0.35
const FADE_SECONDS := 0.22
const STAND_FROM_DOOR := 72.0
const ENTRY_GAP := 0.12
const STRIKES := 3
const STRIKE_GAP := 0.28
const KIDNAP_DELAY := 0.55
const EXIT_TIMEOUT := 1.8
const FOLLOW_GAP := 0.15
const END_HOLD := 0.6
const SKIP_AFTER := 0.6
const PUPPET_Z_OUT := 5
const PUPPET_Z_IN := 1
const HIT_DB := -7.0
const OUT_FROM: Array[Vector2] = [Vector2(-96.0, 90.0), Vector2(12.0, 112.0), Vector2(104.0, 86.0)]
const DOOR_SLOTS: Array[Vector2] = [Vector2(-18.0, 16.0), Vector2(2.0, 26.0), Vector2(20.0, 14.0)]
const GRANNY_SLOTS: Array[Vector2] = [Vector2(-20.0, 4.0), Vector2(0.0, 16.0), Vector2(20.0, 4.0)]
const INSIDE_ENTRY := Vector2(0.0, 14.0)
const OUTDOOR_FROM: Array[Vector2] = [Vector2(-110.0, 50.0), Vector2(10.0, 100.0), Vector2(115.0, 34.0)]
const OUTDOOR_LEAVE := 170.0

var house: Node = null
var granny: BabaanneNpc = null
var baby: BebekNpc = null
var siege: HouseSiege = null
var camera: Camera2D = null
var puppets: Array[Puppet] = []

var _base_zoom: Vector2 = Vector2(2.0, 2.0)
var _sources: Array[Node] = []
var _fallback: Node = null
var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _pan: Tween = null
var _follow: Node2D = null
var _view_rect: Rect2 = Rect2()
var _done: bool = false
var _ui_hidden: bool = false
var _hidden_layers: Array[Node] = []
var _age: float = 0.0
var _rng := RandomNumberGenerator.new()


static func can_play(h: Node) -> bool:
	if h == null or not is_instance_valid(h) or not h.has_method("get_babaanne"):
		return false
	var g: BabaanneNpc = h.call("get_babaanne")
	return is_instance_valid(g) and not g.is_dead and g.is_inside_tree()


static func play(host: Node, h: Node) -> HouseRaidCinematic:
	if not can_play(h):
		return null
	var c: HouseRaidCinematic = HouseRaidCinematic.new()
	c.name = "HouseRaidCinematic"
	c.house = h
	host.add_child(c)
	return c


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.seed = hash(GameManager.game_time) ^ 0x5eed
	granny = house.call("get_babaanne")
	baby = granny.baby if is_instance_valid(granny.baby) else null
	siege = house.call("get_siege") if house.has_method("get_siege") else null
	if siege != null:
		siege.freeze_for_ending(false)
	var cur: Camera2D = get_viewport().get_camera_2d()
	camera = Camera2D.new()
	camera.name = "HouseRaidCamera"
	camera.process_mode = Node.PROCESS_MODE_PAUSABLE
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.global_position = cur.get_screen_center_position() if cur != null else granny.feet_world()
	_base_zoom = cur.zoom if cur != null else _base_zoom
	camera.zoom = _base_zoom
	camera.make_current()
	_build_fade()
	_set_ui_hidden(true)
	_run()


func _process(delta: float) -> void:
	_age += delta
	if _done or camera == null:
		return
	if get_viewport().get_camera_2d() != camera:
		camera.make_current()
	if is_instance_valid(_follow) and (_pan == null or not _pan.is_valid() or not _pan.is_running()):
		var want: Vector2 = _framed(_follow.global_position + Vector2(0.0, -10.0), camera.zoom)
		camera.global_position = camera.global_position.lerp(want, minf(1.0, delta * 6.0))


func _zoom_for(view_h: float) -> Vector2:
	var vh: float = get_viewport().get_visible_rect().size.y
	return Vector2.ONE * clampf(roundf(vh / view_h), MIN_ZOOM, MAX_ZOOM)


func _framed(center: Vector2, zoom: Vector2) -> Vector2:
	if _view_rect.size == Vector2.ZERO:
		return center
	var half: Vector2 = get_viewport().get_visible_rect().size / zoom * 0.5
	var r: Rect2 = _view_rect
	var out: Vector2 = center
	out.x = r.get_center().x if r.size.x <= half.x * 2.0 else clampf(center.x, r.position.x + half.x, r.end.x - half.x)
	out.y = r.get_center().y if r.size.y <= half.y * 2.0 else clampf(center.y, r.position.y + half.y, r.end.y - half.y)
	return out


func _unhandled_input(event: InputEvent) -> void:
	if _done or _age < SKIP_AFTER or event.is_echo():
		return
	var pressed: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")
	if event is InputEventMouseButton:
		pressed = pressed or ((event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if pressed:
		get_viewport().set_input_as_handled()
		skip()


func skip() -> void:
	if _done:
		return
	if is_instance_valid(granny) and not granny.is_dead:
		granny.die()
	_mark_ending()
	if _fade_rect != null:
		_fade_rect.color.a = 0.0
	_finish()


func is_done() -> bool:
	return _done


func _run() -> void:
	if granny.outside:
		await _outdoor_scene()
	else:
		if siege == null or not siege.collapsed:
			await _door_scene()
		if not _done:
			await _inside_scene()
	if not _done:
		await _wait(END_HOLD)
	_finish()


func _door_scene() -> void:
	var door: Vector2 = house.call("exterior_door_pos")
	var world: Node = house.get_parent()
	if world == null:
		return
	_pan_to(door + Vector2(0.0, 24.0), PAN_SECONDS, _zoom_for(DOOR_VIEW_H))
	_sources = _pick_sources(door)
	for i in PUPPETS:
		var p: Puppet = _make_puppet(i, world, PUPPET_Z_OUT)
		p.global_position = door + OUT_FROM[i]
		p.walk(PackedVector2Array([door + DOOR_SLOTS[i]]), WALK_SPEED)
	await _wait(WARD_BREAK_AT)
	if _done:
		return
	if siege != null:
		siege.freeze_for_ending(true)
	await _wait_walk(ARRIVE_TIMEOUT)
	if _done:
		return
	for p: Puppet in puppets:
		p.face(Vector2.UP)
		p.attack()
	var wear: Node = house.call("get_exterior_wear") if house.has_method("get_exterior_wear") else null
	for i in DOOR_HITS:
		await _wait(DOOR_HIT_GAP)
		if _done:
			return
		if wear != null:
			wear.call("door_blow", float(i) / float(DOOR_HITS))
		CameraShakeScript.add(0.18)
	await _wait(DOOR_HIT_GAP)
	if _done:
		return
	if wear != null:
		wear.call("smash_door")
	CameraShakeScript.add(0.45)
	await _wait(SMASH_HOLD)
	if _done:
		return
	for i in puppets.size():
		var p: Puppet = puppets[i]
		p.walk(PackedVector2Array([door + Vector2(DOOR_SLOTS[i].x * 0.3, -2.0)]), RUSH_SPEED)
		p.create_tween().tween_property(p, "modulate:a", 0.0, RUSH_SECONDS).set_delay(RUSH_SECONDS * 0.35)
	await _wait(RUSH_SECONDS)
	if _done:
		return
	await _fade(1.0, FADE_SECONDS)
	_clear_puppets()


func _inside_scene() -> void:
	var interior: Node2D = house.call("interior_node")
	if interior == null or not is_instance_valid(granny) or granny.is_dead:
		return
	_kill_pan()
	if _sources.is_empty():
		_sources = _pick_sources(house.call("exterior_door_pos"))
	var door_l: Vector2 = granny.door_local()
	granny.begin_last_stand(granny.last_stand_spot(STAND_FROM_DOOR))
	var gf: Vector2 = granny.feet()
	_view_rect = house.call("interior_view_rect") if house.has_method("interior_view_rect") else Rect2()
	camera.zoom = _zoom_for(ROOM_VIEW_H)
	camera.global_position = _framed(interior.to_global((door_l + gf) * 0.5 + Vector2(0.0, -12.0)), camera.zoom)
	house.call("set_cinematic_view", true)
	var parent: Node = granny.get_parent()
	var entry: Vector2 = door_l + INSIDE_ENTRY
	for i in PUPPETS:
		var p: Puppet = _make_puppet(i, parent, PUPPET_Z_IN)
		p.position = entry + Vector2(float(i - 1) * 10.0, 0.0)
		p.visible = i == 0
	var dfx: Node = house.call("get_damage_fx") if house.has_method("get_damage_fx") else null
	if dfx != null:
		dfx.call("door_splinters", 10)
	_impact((interior as Node2D).to_global(door_l), 1.0)
	CameraShakeScript.add(0.3)
	granny.say(BabaanneNpc.SCARED_LINES[_rng.randi() % BabaanneNpc.SCARED_LINES.size()])
	puppets[0].walk(_path(puppets[0].position, gf + GRANNY_SLOTS[0]), WALK_SPEED)
	await _fade(0.0, FADE_SECONDS)
	if _done:
		return
	for i in range(1, puppets.size()):
		var p: Puppet = puppets[i]
		p.visible = true
		p.walk(_path(p.position, gf + GRANNY_SLOTS[i]), WALK_SPEED)
		await _wait(ENTRY_GAP)
		if _done:
			return
	await _assault()


func _outdoor_scene() -> void:
	granny.begin_last_stand()
	var parent: Node = granny.get_parent()
	var gf: Vector2 = granny.feet()
	_pan_to(granny.feet_world() + Vector2(0.0, -10.0), PAN_SECONDS, _zoom_for(DOOR_VIEW_H))
	_sources = _pick_sources(granny.feet_world())
	for i in PUPPETS:
		var p: Puppet = _make_puppet(i, parent, PUPPET_Z_OUT)
		p.position = gf + OUTDOOR_FROM[i]
		p.walk(PackedVector2Array([gf + GRANNY_SLOTS[i]]), WALK_SPEED)
	granny.say(BabaanneNpc.SCARED_LINES[_rng.randi() % BabaanneNpc.SCARED_LINES.size()])
	await _wait(PAN_SECONDS)
	if _done:
		return
	await _assault()


func _assault() -> void:
	await _wait_walk(ARRIVE_TIMEOUT)
	if _done or not is_instance_valid(granny):
		return
	var gf: Vector2 = granny.feet()
	for p: Puppet in puppets:
		p.face(gf - p.position)
		p.attack()
	for i in STRIKES:
		await _wait(STRIKE_GAP)
		if _done:
			return
		granny.flash_hurt()
		_impact(granny.feet_world(), 0.5)
		CameraShakeScript.add(0.12)
		if i == 0:
			granny.say(BabaanneNpc.HURT_LINES[_rng.randi() % BabaanneNpc.HURT_LINES.size()])
	if not granny.is_dead:
		granny.die()
	_mark_ending()
	EventSfx.play(get_tree(), &"ally_down")
	for p: Puppet in puppets:
		p.stop()
	await _wait(KIDNAP_DELAY)
	if _done:
		return
	var taker: Puppet = _nearest_puppet(baby.feet() if is_instance_valid(baby) else gf)
	if taker == null:
		return
	if is_instance_valid(baby) and baby.fallen:
		baby.kidnapper = taker
		baby.z_index = BebekNpc.CARRY_Z
		baby.say(BebekNpc.CRY_LINES[_rng.randi() % BebekNpc.CRY_LINES.size()])
	var leave: Vector2 = _leave_point(taker.position)
	taker.walk(_path(taker.position, leave), WALK_SPEED)
	_follow = taker
	await _wait(FOLLOW_GAP)
	if _done:
		return
	for p: Puppet in puppets:
		if p != taker:
			p.walk(_path(p.position, _leave_point(p.position)), WALK_SPEED)
	await _wait_walk(EXIT_TIMEOUT, taker)
	if _done:
		return
	for p: Puppet in puppets:
		p.create_tween().tween_property(p, "modulate:a", 0.0, FADE_SECONDS)
	if is_instance_valid(baby):
		baby.create_tween().tween_property(baby, "modulate:a", 0.0, FADE_SECONDS)
	_follow = null
	await _wait(FADE_SECONDS)
	if _done or not is_instance_valid(granny):
		return
	_pan_to(_framed(granny.feet_world() + Vector2(0.0, -10.0), camera.zoom), 0.5, camera.zoom)


func _leave_point(from: Vector2) -> Vector2:
	if not granny.outside:
		return granny.door_local() + INSIDE_ENTRY
	var gf: Vector2 = granny.feet()
	var away: Vector2 = from - gf
	if away.length() < 1.0:
		away = Vector2.DOWN
	return gf + away.normalized() * OUTDOOR_LEAVE


func _path(from: Vector2, to: Vector2) -> PackedVector2Array:
	if granny.outside:
		return PackedVector2Array([to])
	return granny.path_between(from, to)


func _nearest_puppet(at: Vector2) -> Puppet:
	var best: Puppet = null
	var best_d: float = INF
	for p: Puppet in puppets:
		var d: float = p.position.distance_to(at)
		if d < best_d:
			best_d = d
			best = p
	return best


func _mark_ending() -> void:
	GameManager.babaanne_dead = true
	GameManager.babaanne_target = null


func _impact(at: Vector2, strength: float) -> void:
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = DamageFx.THUMPS[_rng.randi() % DamageFx.THUMPS.size()]
	sfx.volume_db = HIT_DB + 4.0 * strength
	sfx.pitch_scale = _rng.randf_range(1.05, 1.25) if strength < 1.0 else _rng.randf_range(0.85, 0.95)
	sfx.max_distance = 2000.0
	sfx.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sfx)
	sfx.global_position = at
	sfx.finished.connect(sfx.queue_free)
	sfx.play()


func _pick_sources(center: Vector2) -> Array[Node]:
	var near: Array = EnemyQueryScript.candidates(get_tree(), center, SOURCE_RANGE)
	if near.is_empty():
		near = get_tree().get_nodes_in_group(&"enemies")
	var scored: Array = []
	for e: Variant in near:
		if not is_instance_valid(e) or not _usable_source(e as Node):
			continue
		scored.append([(e as Node2D).global_position.distance_squared_to(center), e])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var out: Array[Node] = []
	for s: Array in scored:
		out.append(s[1])
		if out.size() >= PUPPETS:
			break
	return out


static func _usable_source(e: Node) -> bool:
	if not (e is Node2D) or e.is_queued_for_deletion():
		return false
	if e.get("is_dead") == true or e.get("is_boss") == true or e.get("anchored") == true:
		return false
	if absf((e as Node2D).scale.x) > MAX_SOURCE_SCALE:
		return false
	var fs: Node = e.get_node_or_null("Sprite2D")
	if fs is Sprite2D and e.get("walk_texture") is Texture2D:
		return true
	var asp: Node = e.get_node_or_null("AnimatedSprite2D")
	return asp is AnimatedSprite2D and (asp as AnimatedSprite2D).sprite_frames != null


func _source_for(i: int) -> Node:
	if not _sources.is_empty():
		var s: Node = _sources[i % _sources.size()]
		if is_instance_valid(s):
			return s
	if _fallback == null and ResourceLoader.exists(FALLBACK_SCENE):
		_fallback = (load(FALLBACK_SCENE) as PackedScene).instantiate()
	return _fallback


func _make_puppet(i: int, parent: Node, z: int) -> Puppet:
	var p := Puppet.new()
	p.name = "RaidPuppet%d" % i
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	p.z_as_relative = false
	p.z_index = z
	var src: Node = _source_for(i)
	if src == null or not p.build(src):
		p.build_placeholder()
	parent.add_child(p)
	puppets.append(p)
	return p


func _clear_puppets() -> void:
	for p: Puppet in puppets:
		if is_instance_valid(p):
			p.queue_free()
	puppets.clear()


func _wait(seconds: float) -> void:
	var t := Timer.new()
	t.one_shot = true
	t.process_mode = Node.PROCESS_MODE_PAUSABLE
	t.ignore_time_scale = true
	add_child(t)
	t.start(maxf(0.01, seconds))
	await t.timeout
	t.queue_free()


func _wait_walk(timeout: float, only: Puppet = null) -> void:
	var t: float = 0.0
	while t < timeout and not _done:
		var walking: bool = false
		for p: Puppet in puppets:
			if is_instance_valid(p) and p.is_walking() and (only == null or p == only):
				walking = true
				break
		if not walking:
			return
		await _wait(0.05)
		t += 0.05


func _pan_to(at: Vector2, seconds: float, zoom: Vector2) -> void:
	_kill_pan()
	_pan = create_tween().set_parallel(true)
	_pan.set_ignore_time_scale(true)
	_pan.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	_pan.tween_property(camera, "global_position", at, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pan.tween_property(camera, "zoom", zoom, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _kill_pan() -> void:
	if _pan != null and _pan.is_valid():
		_pan.kill()
	_pan = null


func _build_fade() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "HouseRaidFade"
	_fade_layer.layer = 96
	_fade_layer.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)


func _fade(alpha: float, seconds: float) -> void:
	if _fade_rect == null:
		return
	var tw: Tween = create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	tw.tween_property(_fade_rect, "color:a", alpha, seconds)
	await _wait(seconds)


func _set_ui_hidden(on: bool) -> void:
	if on:
		if _ui_hidden or not is_inside_tree():
			return
		_ui_hidden = true
		for n: Node in get_tree().get_nodes_in_group(UiHideScript.GROUP_SCREEN):
			if is_instance_valid(n) and bool(n.get("visible")):
				n.set("visible", false)
				_hidden_layers.append(n)
		return
	if not _ui_hidden:
		return
	_ui_hidden = false
	for n: Node in _hidden_layers:
		if is_instance_valid(n) and not UiHideScript.hidden:
			n.set("visible", true)
	_hidden_layers.clear()


func _finish() -> void:
	if _done:
		return
	_done = true
	_follow = null
	_set_ui_hidden(false)
	finished.emit()


func _exit_tree() -> void:
	_set_ui_hidden(false)
	if is_instance_valid(_fallback):
		_fallback.free()
	_fallback = null


class Puppet extends Node2D:
	const ROW_DOWN := 0
	const ROW_UP := 1
	const ROW_LEFT := 2
	const ROW_RIGHT := 3
	const IDLE := 0
	const WALK := 1
	const ATTACK := 2
	const ATTACK_SPEED := 1.25

	var body: Sprite2D = null
	var frames: AnimatedSprite2D = null
	var tex_walk: Texture2D = null
	var tex_attack: Texture2D = null
	var tex_idle: Texture2D = null
	var cell: int = 128
	var fps: float = 8.0
	var row: int = ROW_DOWN
	var state: int = -1
	var _t: float = 0.0
	var _path: PackedVector2Array = PackedVector2Array()
	var _pi: int = 0
	var _speed: float = 100.0

	func _init() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	func build(src: Node) -> bool:
		var s2: Node2D = src as Node2D
		if s2 == null:
			return false
		scale = s2.scale.abs()
		var fs: Sprite2D = src.get_node_or_null("Sprite2D") as Sprite2D
		var wt: Variant = src.get("walk_texture")
		if fs != null and wt is Texture2D:
			tex_walk = wt
			tex_attack = src.get("attack_texture") as Texture2D
			tex_idle = src.get("idle_texture") as Texture2D
			var cs: Variant = src.get("cell_size")
			cell = maxi(int(cs) if cs != null else 128, 1)
			var sf: Variant = src.get("sprite_fps")
			fps = maxf(float(sf) if sf != null else 8.0, 1.0)
			body = Sprite2D.new()
			body.name = "Body"
			body.texture_filter = fs.texture_filter
			body.centered = fs.centered
			body.offset = fs.offset
			body.position = fs.position
			body.scale = fs.scale
			body.self_modulate = Color(fs.self_modulate, 1.0)
			add_child(body)
			_set_state(IDLE)
			return true
		var asp: AnimatedSprite2D = src.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if asp != null and asp.sprite_frames != null:
			frames = AnimatedSprite2D.new()
			frames.name = "Body"
			frames.sprite_frames = asp.sprite_frames
			frames.texture_filter = asp.texture_filter
			frames.centered = asp.centered
			frames.offset = asp.offset
			frames.position = asp.position
			frames.scale = asp.scale
			frames.self_modulate = Color(asp.self_modulate, 1.0)
			add_child(frames)
			_set_state(IDLE)
			return true
		return false

	func build_placeholder() -> void:
		scale = Vector2.ONE
		body = null
		frames = null

	func is_walking() -> bool:
		return _pi < _path.size()

	func walk(points: PackedVector2Array, speed: float) -> void:
		_path = points
		_pi = 0
		_speed = speed
		_set_state(WALK if not points.is_empty() else IDLE)

	func stop() -> void:
		_path = PackedVector2Array()
		_pi = 0
		_set_state(IDLE)

	func attack() -> void:
		_path = PackedVector2Array()
		_pi = 0
		_set_state(ATTACK)

	func face(dir: Vector2) -> void:
		if dir.length() < 0.01:
			return
		if absf(dir.x) > absf(dir.y):
			row = ROW_RIGHT if dir.x > 0.0 else ROW_LEFT
		else:
			row = ROW_DOWN if dir.y > 0.0 else ROW_UP
		if frames != null and absf(dir.x) >= 0.15:
			frames.flip_h = dir.x < 0.0

	func _tex_for(s: int) -> Texture2D:
		match s:
			ATTACK:
				return tex_attack if tex_attack != null else tex_walk
			IDLE:
				return tex_idle if tex_idle != null else tex_walk
			_:
				return tex_walk

	func _set_state(s: int) -> void:
		if s == state:
			return
		state = s
		_t = 0.0
		if body != null:
			var tex: Texture2D = _tex_for(s)
			if tex != null:
				body.texture = tex
				body.hframes = maxi(int(tex.get_width() / float(cell)), 1)
				body.vframes = 4
		elif frames != null:
			var names: Array = [["idle", "walk"], ["walk"], ["attack1", "attack", "walk"]][s]
			for n: String in names:
				if frames.sprite_frames.has_animation(n):
					frames.play(n)
					break

	func _process(delta: float) -> void:
		if is_walking():
			var to: Vector2 = _path[_pi]
			var d: Vector2 = to - position
			var step: float = _speed * delta
			if d.length() <= step:
				position = to
				_pi += 1
				if not is_walking():
					_set_state(IDLE)
			else:
				face(d)
				position += d.normalized() * step
		if body == null or body.texture == null:
			return
		_t += delta * fps * (ATTACK_SPEED if state == ATTACK else 1.0)
		var cols: int = maxi(body.hframes, 1)
		var col: int = 0 if state == IDLE and tex_idle == null else int(_t) % cols
		body.frame = clampi(row * cols + col, 0, cols * maxi(body.vframes, 1) - 1)
