extends Node2D
class_name HouseWard


const SHADER: Shader = preload("res://shaders/house_ward.gdshader")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const DomeSoundMuffleScript := preload("res://scripts/dome_sound_muffle.gd")
const HIT_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/ev/kalkan_vurus_1.wav"), preload("res://assets/audio/ev/kalkan_vurus_2.wav"),
]
const HIT_SOUND_DB := -8.0
const HIT_SOUND_GAP := 0.3
const HIT_SOUND_VOICES := 4
const HIT_SOUND_RANGE := 900.0
const MAX_HITS := 6
const HIT_LIFE := 0.7
const SCAN_SECONDS := 0.1
const HIT_LIFT := 10.0
const HIT_BAND := 30.0
const BREAK_SECONDS := 0.9
const BREAK_PAD := 44.0
const BREAK_Z := 40
const FADE_IN_SECONDS := 0.8
const PAD := 10.0
const INNER_TINT := Color(0.62, 0.84, 1.0, 0.075)
const FEED_GLOW_SECONDS := 0.35
const SHOW_HOLD_SECONDS := 1.5
const SHOW_IN_SECONDS := 0.25
const SHOW_OUT_SECONDS := 1.2

var siege: HouseSiege = null
var center: Vector2 = Vector2.ZERO
var radius: float = 124.0
var back_rect: ColorRect = null
var front_rect: ColorRect = null
var muffle: Node2D = null
var hit_players: Array[AudioStreamPlayer2D] = []
var sounds_played: int = 0

var _t: float = 0.0
var _hits: Array[Vector4] = []
var _feed_glow: float = 0.0
var _feed_hold: float = 0.0
var _hit_t: float = 0.0
var _swinging: Dictionary = {}
var _due: Array[Vector3] = []
var _alpha: float = 1.0
var _break_t: float = 0.0
var _up: bool = true
var _sound_wait: float = 0.0
var _show: float = 0.0
var _show_hold: float = 0.0
var viewer: Node2D = null


func setup(s: HouseSiege, back_parent: Node, front_parent: Node) -> void:
	siege = s
	center = s.ward_center()
	radius = s.ward_radius()
	for i in MAX_HITS:
		_hits.append(Vector4(0.0, 0.0, -1.0, 0.0))
	back_rect = _make_rect(0)
	front_rect = _make_rect(1)
	back_parent.add_child(back_rect)
	back_parent.move_child(back_rect, 0)
	front_parent.add_child(front_rect)
	for r: ColorRect in [back_rect, front_rect]:
		r.global_position = r.get_meta("world_tl")
	_up = s.ward_up()
	_alpha = 1.0 if _up else 0.0
	s.ward_changed.connect(_on_ward_changed)
	s.ward_struck.connect(_on_struck)
	_make_sounds()
	_push()


func _make_sounds() -> void:
	muffle = Node2D.new()
	muffle.name = "HouseWardMuffle"
	muffle.set_script(DomeSoundMuffleScript)
	muffle.set("shape", shelters)
	muffle.set("feet", HouseSiege.PLAYER_FEET)
	add_child(muffle)
	for i in HIT_SOUND_VOICES:
		var p := AudioStreamPlayer2D.new()
		p.volume_db = HIT_SOUND_DB
		p.max_distance = HIT_SOUND_RANGE
		p.set_meta(&"dome_unmuffled", true)
		add_child(p)
		hit_players.append(p)


func shelters(pos: Vector2) -> bool:
	return siege != null and siege.ward_up() and siege.ward_edge_dist(pos) < 0.0


func _play_hit_sound(at_world: Vector2) -> void:
	if _sound_wait > 0.0 or hit_players.is_empty():
		return
	_sound_wait = HIT_SOUND_GAP
	var p: AudioStreamPlayer2D = hit_players[sounds_played % hit_players.size()]
	p.stream = HIT_SOUNDS[sounds_played % HIT_SOUNDS.size()]
	p.pitch_scale = randf_range(0.94, 1.06)
	p.global_position = at_world
	p.play()
	sounds_played += 1


func _make_rect(part: int) -> ColorRect:
	var side: float = ceilf(maxf(BREAK_PAD, radius * 0.34))
	var w: float = ceilf(radius * 2.0 + side * 2.0)
	var top: float = ceilf(radius + PAD)
	var h: float = top + ceilf(radius * HouseSiege.WARD_K + side)
	var r := ColorRect.new()
	r.name = "HouseWardBack" if part == 0 else "HouseWardFront"
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(w, h)
	r.set_meta("world_tl", (center - Vector2(w * 0.5, top)).round())
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("part", part)
	m.set_shader_parameter("rect_size", Vector2(w, h))
	m.set_shader_parameter("center_px", center - (center - Vector2(w * 0.5, top)).round())
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("k", HouseSiege.WARD_K)
	m.set_shader_parameter("inner_tint", INNER_TINT)
	m.set_shader_parameter("break_dur", BREAK_SECONDS)
	r.material = m
	return r


func hit(at_world: Vector2, strength: float = 1.0) -> void:
	var oldest: int = 0
	for i in _hits.size():
		if _hits[i].z < 0.0:
			oldest = i
			break
		if _hits[i].z > _hits[oldest].z:
			oldest = i
	var q: Vector2 = at_world - center
	_hits[oldest] = Vector4(q.x, q.y, 0.0, clampf(strength, 0.0, 1.0))
	_show_hold = SHOW_HOLD_SECONDS
	_play_hit_sound(at_world)


func feed() -> void:
	_feed_hold = FEED_GLOW_SECONDS


func feed_glow() -> float:
	return _feed_glow


func is_feeding() -> bool:
	return _feed_hold > 0.0


func active_hits() -> int:
	var n: int = 0
	for h: Vector4 in _hits:
		if h.z >= 0.0 and h.z <= HIT_LIFE:
			n += 1
	return n


func edge_hit_point(pos: Vector2) -> Vector2:
	var d: Vector2 = pos - center
	if d.y < 0.0:
		return center + d.normalized() * radius
	var nd := Vector2(d.x, d.y / HouseSiege.WARD_K)
	if nd.length() < 0.001:
		nd = Vector2(0.0, 1.0)
	nd = nd.normalized() * radius
	return center + Vector2(nd.x, nd.y * HouseSiege.WARD_K - HIT_LIFT)


func _viewer() -> Node2D:
	if viewer != null and is_instance_valid(viewer):
		return viewer
	if not is_inside_tree():
		return null
	viewer = get_tree().get_first_node_in_group("player") as Node2D
	return viewer


func viewer_inside() -> bool:
	var p: Node2D = _viewer()
	if p == null or siege == null:
		return false
	if p.has_method("is_indoors_now") and bool(p.call("is_indoors_now")):
		return true
	return siege.ward_edge_dist(p.global_position + Vector2(0.0, HouseSiege.PLAYER_FEET)) < 0.0


func wants_show() -> bool:
	return _show_hold > 0.0 or _feed_hold > 0.0 or viewer_inside()


func show_amount() -> float:
	return _show


func _on_struck(at_world: Vector2, strength: float) -> void:
	hit(edge_hit_point(at_world), strength)


func _on_ward_changed(up: bool) -> void:
	if up == _up:
		return
	_up = up
	if not up:
		_break_t = 0.001
	else:
		_break_t = 0.0
		_alpha = 0.0


func _process(delta: float) -> void:
	_t += delta
	_sound_wait = maxf(0.0, _sound_wait - delta)
	for i in _hits.size():
		if _hits[i].z >= 0.0:
			var h: Vector4 = _hits[i]
			h.z += delta
			if h.z > HIT_LIFE:
				h.z = -1.0
			_hits[i] = h
	_feed_hold = maxf(0.0, _feed_hold - delta)
	_feed_glow = move_toward(_feed_glow, 1.0 if _feed_hold > 0.0 else 0.0, delta * 2.5)
	if _break_t > 0.0:
		_break_t += delta / BREAK_SECONDS
		if _break_t >= 1.0:
			_break_t = 0.0
			_alpha = 0.0
	elif _up and _alpha < 1.0:
		_alpha = minf(1.0, _alpha + delta / FADE_IN_SECONDS)
	_show_hold = maxf(0.0, _show_hold - delta)
	if wants_show():
		_show = minf(1.0, _show + delta / SHOW_IN_SECONDS)
	else:
		_show = maxf(0.0, _show - delta / SHOW_OUT_SECONDS)
	var visible_now: bool = _alpha * _show > 0.0 or _break_t > 0.0
	_set_front_on_top(_break_t > 0.0)
	back_rect.visible = visible_now
	front_rect.visible = visible_now
	if siege != null and siege.ward_up() and not siege.is_authority():
		_hit_t -= delta
		if _hit_t <= 0.0:
			_hit_t = SCAN_SECONDS
			_watch_swings()
		_fire_due(delta)
	elif not _due.is_empty() or not _swinging.is_empty():
		_due.clear()
		_swinging.clear()
	_push()


func _set_front_on_top(on_top: bool) -> void:
	if front_rect == null or front_rect.z_as_relative != on_top:
		return
	front_rect.z_as_relative = not on_top
	front_rect.z_index = BREAK_Z if on_top else 0


func _watch_swings() -> void:
	if not is_inside_tree():
		return
	var now: Dictionary = {}
	for e: Node in EnemyQueryScript.candidates(get_tree(), center, radius * 1.2 + HIT_BAND):
		if not (e is Node2D) or not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("is_attacking_now"):
			continue
		var pos: Vector2 = (e as Node2D).global_position
		if absf(siege.ward_edge_dist(pos)) > HIT_BAND or not e.call("is_attacking_now"):
			continue
		var id: int = e.get_instance_id()
		now[id] = true
		if not _swinging.has(id):
			_due.append(Vector3(pos.x, pos.y, maxf(0.0, float(e.call("attack_hit_delay")) - SCAN_SECONDS * 0.5)))
	_swinging = now


func _fire_due(delta: float) -> void:
	var i: int = 0
	while i < _due.size():
		var d: Vector3 = _due[i]
		d.z -= delta
		if d.z <= 0.0:
			hit(edge_hit_point(Vector2(d.x, d.y)))
			_due.remove_at(i)
			continue
		_due[i] = d
		i += 1


func _push() -> void:
	var arr := PackedVector4Array(_hits)
	for r: ColorRect in [back_rect, front_rect]:
		if r == null:
			continue
		var m: ShaderMaterial = r.material
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("ward_alpha", 1.0 if _break_t > 0.0 else _alpha * _show)
		m.set_shader_parameter("break_t", _break_t)
		m.set_shader_parameter("hits", arr)
		m.set_shader_parameter("feed_glow", _feed_glow)
