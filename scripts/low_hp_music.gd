extends AudioStreamPlayer

const LowHpScreenScript := preload("res://scripts/low_hp_screen.gd")
const MUSIC: AudioStreamOggVorbis = preload("res://assets/audio/low_hp_music_mechanolith.ogg")
const GROUP := &"low_hp_music"
const LOOP_OFFSET := 6.84
const QUIET_DB := -18.0
const FULL_DB := -8.0
const SILENT_DB := -50.0
const FADE_IN_SEC := 1.0
const FADE_OUT_SEC := 2.0

var player: Node = null
var active: bool = false

var _fade: float = 0.0
var _level: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	var music: AudioStreamOggVorbis = MUSIC
	music.loop = true
	music.loop_offset = LOOP_OFFSET
	stream = music
	volume_db = SILENT_DB
	bus = preload("res://scripts/audio_buses.gd").music_bus()


static func is_active_in(tree: SceneTree) -> bool:
	var node: Node = tree.get_first_node_in_group(GROUP)
	return node != null and bool(node.get("active"))


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	var ratio: float = _ratio()
	active = ratio < LowHpScreenScript.HEART_START and not _calm_scene()
	if active:
		_level = LowHpScreenScript.heart_for_ratio(ratio)
		if stream_paused:
			stream_paused = false
		elif not playing:
			play(0.0)
	_fade = move_toward(_fade, 1.0 if active else 0.0, delta / (FADE_IN_SEC if active else FADE_OUT_SEC))
	volume_db = lerpf(SILENT_DB, lerpf(QUIET_DB, FULL_DB, _level), _fade)
	if _fade <= 0.0 and playing and not stream_paused:
		stream_paused = true


func _ratio() -> float:
	if player == null or not is_instance_valid(player) or GameManager.is_game_over:
		return 1.0
	if bool(player.get("is_dead")) or bool(player.get("is_downed")):
		return 1.0
	var max_hp: float = float(player.get("max_health"))
	if max_hp <= 0.0:
		return 1.0
	return clampf(float(player.get("health")) / max_hp, 0.0, 1.0)


func _calm_scene() -> bool:
	if player == null or not is_instance_valid(player):
		return true
	if bool(player.call("is_safe_zone_frozen")):
		return true
	var overlay: Variant = get_parent().get("_victory_overlay") if get_parent() != null else null
	return overlay != null and is_instance_valid(overlay)
