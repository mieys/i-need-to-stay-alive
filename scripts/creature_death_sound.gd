extends Node


const DIR := "res://assets/audio/creature_death/"
const MAX_VARIANTS := 16
const MAX_VOICES := 5
const FAMILY_GAP := 0.07
const VOLUME_DB := -9.0
const BOSS_VOLUME_DB := -5.0
const MAX_DISTANCE := 1000.0
const PLAY_CHANCE := 0.35
const BUSY_WINDOW_MS := 1000
const BODY_SOUNDS := ["agac", "bitki", "iskelet", "mantar", "pelte1", "pelte2", "pelte3", "rontgen", "slime"]

const OWN_BOSS_VOICES := ["minotaur", "balkabagi", "ucansetan", "medusa"]
const ALIASES := {"kabak": "slime", "yarasa": "rat", "wendigo": "agac", "banshee": "hayalet", "ucansetan": "iblis",
		"gnoll": "ork", "kertenkele": "ork", "pelte": "slime", "lich": "iskelet", "filiz": "bitki"}

static var _instance: Node = null
static var _streams: Dictionary = {}
static var _last_play: Dictionary = {}
static var _recent: Array[int] = []

var _voices: Array[AudioStreamPlayer2D] = []


static func sound_key(family: String, creature_id: String = "") -> String:
	if not creature_id.is_empty() and not _streams_for(creature_id).is_empty():
		return creature_id
	if OWN_BOSS_VOICES.has(family):
		return family
	return ALIASES.get(family, family)


static func play(tree: SceneTree, family: String, pos: Vector2, is_boss: bool = false, creature_id: String = "") -> void:
	if tree == null or family.is_empty() or DisplayServer.get_name() == "headless":
		return
	family = sound_key(family, creature_id)
	var streams: Array = _streams_for(family)
	if streams.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last_play.get(family, -100000)) < int(FAMILY_GAP * 1000.0):
		return
	var vp: Viewport = tree.root.get_viewport()
	var cam: Camera2D = vp.get_camera_2d() if vp else null
	if cam and cam.get_screen_center_position().distance_to(pos) > MAX_DISTANCE:
		return
	while not _recent.is_empty() and now - _recent[0] > BUSY_WINDOW_MS:
		_recent.remove_at(0)
	if randf() >= chance_for(family, is_boss, _recent.size()):
		return
	if _instance == null or not is_instance_valid(_instance):
		_instance = (load("res://scripts/creature_death_sound.gd") as GDScript).new()
		_instance.name = "CreatureDeathSound"
		tree.root.add_child(_instance)
	var voice: AudioStreamPlayer2D = _instance.call("_free_voice") as AudioStreamPlayer2D
	if voice == null and is_boss:
		voice = (_instance.get("_voices") as Array)[0]
	if voice == null:
		return
	_last_play[family] = now
	_recent.append(now)
	voice.stream = streams[randi() % streams.size()]
	voice.global_position = pos
	voice.volume_db = BOSS_VOLUME_DB if is_boss else VOLUME_DB
	voice.pitch_scale = pitch_for(family, is_boss)
	voice.play()


static func chance_for(key: String, is_boss: bool, recent: int) -> float:
	if is_boss or BODY_SOUNDS.has(key):
		return 1.0
	return PLAY_CHANCE / (1.0 + float(recent))


static func pitch_for(family: String, is_boss: bool) -> float:
	if OWN_BOSS_VOICES.has(family):
		return 1.0
	return randf_range(0.72, 0.8) if is_boss else randf_range(0.92, 1.08)


static func _streams_for(family: String) -> Array:
	if _streams.has(family):
		return _streams[family]
	var list: Array = load_variants(DIR, family, MAX_VARIANTS)
	_streams[family] = list
	return list


static func load_variants(dir: String, key: String, max_count: int) -> Array:
	var list: Array = []
	for i in range(1, max_count + 1):
		var path: String = "%s%s_%d.wav" % [dir, key, i]
		if not ResourceLoader.exists(path):
			path = "%s%s_%d.mp3" % [dir, key, i]
		if not ResourceLoader.exists(path):
			break
		var s: AudioStream = load(path) as AudioStream
		if s:
			list.append(s)
	return list


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(MAX_VOICES):
		var p := AudioStreamPlayer2D.new()
		p.max_distance = MAX_DISTANCE
		p.attenuation = 1.5
		add_child(p)
		_voices.append(p)


func _free_voice() -> AudioStreamPlayer2D:
	for v in _voices:
		if not v.playing:
			return v
	return null
