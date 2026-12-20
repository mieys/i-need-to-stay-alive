extends AudioStreamPlayer

const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const DEFAULT_PATH := "res://assets/audio/forest_ambient.mp3"
const DEFAULT_DB := -12.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var profile: Dictionary = MapProfilesScript.current()
	var stream_res: AudioStream = load(str(profile.get("ambiyans", DEFAULT_PATH))) as AudioStream
	if stream_res:
		stream_res.set("loop", true)
		stream = stream_res
	volume_db = float(profile.get("ambiyans_db", DEFAULT_DB))
	bus = preload("res://scripts/audio_buses.gd").ambient_bus()
	play()
