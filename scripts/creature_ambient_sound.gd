extends Node


const CreatureDeathSound := preload("res://scripts/creature_death_sound.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

const DIR := "res://assets/audio/creature_ambient/"
const MAX_VARIANTS := 16
const WINDOW := 6.0
const PER_TWENTY := 1.5
const MAX_PER_WINDOW := 3
const MIN_GAP := 1.0
const MAX_VOICES := 2
const VOLUME_DB := -12.0
const BOSS_VOLUME_DB := -7.0
const MAX_DISTANCE := 1000.0
const SCREEN_MARGIN := 80.0
const CREATURE_COOLDOWN_MS := 15000
const FADE_DB_PER_SEC := 300.0

static var _instance: Node = null
static var _streams: Dictionary = {}

var _voices: Array[AudioStreamPlayer2D] = []
var _follow: Array = []
var _queue: Array = []
var _window_left: float = 1.0
var _last_by_id: Dictionary = {}


static func ensure(tree: SceneTree) -> void:
	if tree == null or DisplayServer.get_name() == "headless":
		return
	if _instance != null and is_instance_valid(_instance):
		return
	_instance = (load("res://scripts/creature_ambient_sound.gd") as GDScript).new()
	_instance.name = "CreatureAmbientSound"
	tree.root.add_child.call_deferred(_instance)


static func count_for_window(eligible: int, roll: float) -> int:
	var expected: float = float(eligible) * PER_TWENTY / 20.0
	var k: int = int(floor(expected))
	if roll < expected - float(k):
		k += 1
	return mini(k, MAX_PER_WINDOW)


static func slot_delays(k: int, window: float) -> Array[float]:
	var out: Array[float] = []
	if k <= 0:
		return out
	var slot: float = window / float(k)
	for i in range(k):
		out.append(float(i) * slot + randf() * maxf(0.0, slot - MIN_GAP))
	return out


static func key_for(family: String) -> String:
	var key: String = CreatureDeathSound.ALIASES.get(family, family)
	return key if not streams_for(key).is_empty() else ""


static func streams_for(key: String) -> Array:
	if not _streams.has(key):
		_streams[key] = CreatureDeathSound.load_variants(DIR, key, MAX_VARIANTS)
	return _streams[key]


func _ready() -> void:
	for i in range(MAX_VOICES):
		var p := AudioStreamPlayer2D.new()
		p.max_distance = MAX_DISTANCE
		p.attenuation = 1.5
		add_child(p)
		_voices.append(p)
		_follow.append(null)


func _process(delta: float) -> void:
	for i in range(_voices.size()):
		var v: AudioStreamPlayer2D = _voices[i]
		if not v.playing:
			_follow[i] = null
			continue
		var e: Variant = _follow[i]
		if e != null and is_instance_valid(e) and not (e.get("is_dead") == true):
			v.global_position = (e as Node2D).global_position
		else:
			v.volume_db -= FADE_DB_PER_SEC * delta
			if v.volume_db < -50.0:
				v.stop()
				_follow[i] = null
	var j: int = _queue.size() - 1
	while j >= 0:
		_queue[j][0] -= delta
		if _queue[j][0] <= 0.0:
			_fire(_queue[j][1])
			_queue.remove_at(j)
		j -= 1
	_window_left -= delta
	if _window_left <= 0.0:
		_window_left = WINDOW
		_plan_window()


func _plan_window() -> void:
	var vp: Viewport = get_viewport()
	var cam: Camera2D = vp.get_camera_2d() if vp else null
	if cam == null:
		return
	var center: Vector2 = cam.get_screen_center_position()
	var half: Vector2 = vp.get_visible_rect().size * 0.5 / cam.zoom
	var rect := Rect2(center - half, half * 2.0).grow(SCREEN_MARGIN)
	var now: int = Time.get_ticks_msec()
	if _last_by_id.size() > 512:
		_last_by_id.clear()
	var eligible: Array = []
	for e: Variant in EnemyQueryScript.candidates(get_tree(), center, half.length() + SCREEN_MARGIN):
		if _can_voice(e, rect, now):
			eligible.append(e)
	var k: int = count_for_window(eligible.size(), randf())
	if k <= 0:
		return
	eligible.shuffle()
	var delays: Array[float] = slot_delays(k, WINDOW)
	for i in range(k):
		_queue.append([delays[i], eligible[i]])


func _can_voice(e: Variant, rect: Rect2, now: int) -> bool:
	if e == null or not is_instance_valid(e) or not (e is Node2D) or not e.has_method("creature_family"):
		return false
	if e.get("is_dead") == true or e.get("is_ability_invisible") == true:
		return false
	if not rect.has_point((e as Node2D).global_position):
		return false
	if now - int(_last_by_id.get((e as Node).get_instance_id(), -CREATURE_COOLDOWN_MS)) < CREATURE_COOLDOWN_MS:
		return false
	return not key_for(str(e.call("creature_family"))).is_empty()


func _fire(e: Variant) -> void:
	if e == null or not is_instance_valid(e) or not (e as Node).is_inside_tree():
		return
	if e.get("is_dead") == true or e.get("is_ability_invisible") == true:
		return
	var key: String = key_for(str(e.call("creature_family")))
	if key.is_empty():
		return
	var idx: int = -1
	for i in range(_voices.size()):
		if not _voices[i].playing:
			idx = i
			break
	if idx < 0:
		return
	var is_boss: bool = e.get("is_boss") == true
	var v: AudioStreamPlayer2D = _voices[idx]
	var streams: Array = streams_for(key)
	v.stream = streams[randi() % streams.size()]
	v.global_position = (e as Node2D).global_position
	v.volume_db = BOSS_VOLUME_DB if is_boss else VOLUME_DB
	v.pitch_scale = CreatureDeathSound.pitch_for(key, is_boss)
	v.play()
	_follow[idx] = e
	_last_by_id[(e as Node).get_instance_id()] = Time.get_ticks_msec()
