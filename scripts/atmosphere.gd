extends Node2D


const AtmosphereMath := preload("res://scripts/atmosphere_math.gd")
const OverlayScript := preload("res://scripts/atmosphere_overlay.gd")
const RainScript := preload("res://scripts/weather_rain.gd")
const SnowScript := preload("res://scripts/weather_snow.gd")
const WindScript := preload("res://scripts/weather_wind.gd")
const StormScript := preload("res://scripts/weather_storm.gd")
const AudioBuses := preload("res://scripts/audio_buses.gd")
const NightGlowScript := preload("res://scripts/night_glow.gd")
const GlowCatalog := preload("res://scripts/night_glow_catalog.gd")
const FxGlowAuto := preload("res://scripts/fx_glow_auto.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const KumFirtinasi := preload("res://scripts/kum_firtinasi.gd")
const BataklikTehlike := preload("res://scripts/bataklik_tehlike.gd")
const SandstormScript := preload("res://scripts/weather_sandstorm.gd")
const KarFirtinasi := preload("res://scripts/kar_firtinasi.gd")

const GROUP := &"atmosphere"
const SYNC_INTERVAL := 4.0
const SNAP_THRESHOLD := 30.0
const CORRECTION_RATE := 1.2
const INTENSITY_SNAP := 0.2

const RAIN_SOUND_PATH := "res://assets/audio/rain_ambience_loop.ogg"
const WIND_SOUND_PATH := "res://assets/audio/weather_wind_loop.wav"
const RAIN_VOLUME_DB := -8.0
const WIND_VOLUME_DB := -17.0
const STORM_EXTRA_DB := 2.0
const STORM_RAIN_DENSITY := 1.6
const STORM_WIND_SOUND_PATH := "res://assets/audio/storm/storm_wind_loop.wav"
const STORM_WIND_VOLUME_DB := -6.0
const SANDSTORM_WIND_SOUND_PATH := "res://assets/audio/storm/sandstorm_wind_loop.wav"
const SANDSTORM_WIND_VOLUME_DB := -9.0
const STORM_WIND_GUST_DB := 2.0
const SWAY_STORM_MULT := 2.8
const OPENING_STORM_SECONDS := 55.0
const OPENING_RAIN_SECONDS := 25.0
const OPENING_DAWN_RATE := 4.0
const OPENING_INDOOR_EAR := 0.3
const OPENING_EAR_RATE := 0.8

const LEGACY_WIND_LAYER_PATH := "Harita/CanvasLayer"
const LEGACY_WIND_SHADER_PATH := "res://scenes/rüzgar efekti.gdshader"
const SWAY_SHADER_PATH := "res://scenes/sallantı.gdshader"
const SWAY_WINDY_MULT := 1.9
const VIGNETTE_PATH := "VignetteOverlay/Vignette"
const VIGNETTE_NIGHT_MULT := 1.6

var cycle_time: float = AtmosphereMath.START_TIME
var weather: int = AtmosphereMath.Weather.CLEAR
var rain_intensity: float = 0.0
var wind_intensity: float = 0.0
var storm_intensity: float = 0.0
var sand_intensity: float = 0.0
var wind_angle: float = 0.0
var debug_time_scale: float = 1.0
var night_lock: bool = false
var _lock_check: float = 0.0

var _weather_remaining: float = 0.0
var _opening_steps: Array[Vector2] = []
var _opening_left: float = 0.0
var _dawn_left: float = 0.0
var _ear: float = 1.0
var _sync_timer: float = 0.0
var _time_fix: float = 0.0
var _received_first_sync: bool = false
var _grade: Dictionary = {}

var _overlay: CanvasLayer = null
var _rain: Node2D = null
var _snowfall: bool = false
var _sandstorm_map: bool = false
var _blizzard_map: bool = false
var _storm_wait: float = 0.0
var _scheduled_weathers: Array[int] = []
var _swamp_map: bool = false
var mud_wet: float = 0.0
var _day_dim_map: float = 1.0
var _sand_layer: CanvasLayer = null
var _wind: Node2D = null
var _storm: Node = null
var _rain_player: AudioStreamPlayer = null
var _wind_player: AudioStreamPlayer = null
var _storm_wind_player: AudioStreamPlayer = null
var _gust_t: float = 0.0
var _last_sway_k: float = -1.0
var _last_vignette_k: float = -1.0

var _sway_materials: Array = []
var _vignette_material: ShaderMaterial = null
var _vignette_base: float = 0.0
var _map_refs_searched: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	_weather_remaining = randf_range(AtmosphereMath.WEATHER_MIN_DURATION, AtmosphereMath.WEATHER_MAX_DURATION)
	wind_angle = _random_wind_angle()

	_rain = Node2D.new()
	_rain.name = "Rain"
	_snowfall = MapProfilesScript.snowfall()
	_sandstorm_map = MapProfilesScript.sandstorm()
	_blizzard_map = MapProfilesScript.blizzard()
	_swamp_map = MapProfilesScript.swamp_hazards()
	if _blizzard_map or _sandstorm_map:
		_scheduled_weathers = [AtmosphereMath.Weather.STORM]
	elif _swamp_map:
		_scheduled_weathers = [AtmosphereMath.Weather.RAINY, AtmosphereMath.Weather.STORM]
	_storm_wait = KarFirtinasi.roll_gap(randf())
	_day_dim_map = 0.0 if str(MapProfilesScript.current().get("tur", "")) == MapProfilesScript.KIND_ZINDAN else 1.0
	_rain.set_script(SnowScript if _snowfall else RainScript)
	add_child(_rain)
	_wind = Node2D.new()
	_wind.name = "Wind"
	_wind.set_script(WindScript)
	add_child(_wind)
	_storm = Node.new()
	_storm.name = "Storm"
	_storm.set_script(StormScript)
	add_child(_storm)

	_rain_player = _make_loop_player("RainSound", RAIN_SOUND_PATH)
	_wind_player = _make_loop_player("WindSound", WIND_SOUND_PATH)
	_storm_wind_player = _make_loop_player("StormWindSound", SANDSTORM_WIND_SOUND_PATH if _sandstorm_map else STORM_WIND_SOUND_PATH)

	NetworkManager.atmosphere_state_received.connect(_on_state_received)
	NetworkManager.peer_needs_game_catchup.connect(_on_peer_needs_game_catchup)
	var migrated: Dictionary = NetworkManager.peek_migration_handover().get("atmosphere", {})
	if not migrated.is_empty() and NetworkManager.is_host:
		cycle_time = AtmosphereMath.wrap_time(float(migrated.get("t", cycle_time)))
		weather = int(migrated.get("w", weather))
		rain_intensity = float(migrated.get("ri", rain_intensity))
		wind_intensity = float(migrated.get("wi", wind_intensity))
		storm_intensity = float(migrated.get("si", storm_intensity))
		sand_intensity = float(migrated.get("ki", sand_intensity))
		wind_angle = float(migrated.get("wa", wind_angle))
		_weather_remaining = float(migrated.get("wr", _weather_remaining))
		_storm_wait = float(migrated.get("bw", _storm_wait))
		mud_wet = float(migrated.get("mw", mud_wet))
	get_tree().node_added.connect(_on_node_added)
	_scan_existing.call_deferred()
	_grade = AtmosphereMath.grade(cycle_time, rain_intensity, wind_intensity)


func _exit_tree() -> void:
	if get_tree() and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


func create_overlay_layer() -> CanvasLayer:
	_overlay = CanvasLayer.new()
	_overlay.name = "AtmosphereOverlay"
	_overlay.set_script(OverlayScript)
	_overlay.ready.connect(func() -> void: _overlay.call("set_tone", MapProfilesScript.day_tone()))
	return _overlay


func create_sand_layer() -> CanvasLayer:
	if not _sandstorm_map:
		return null
	_sand_layer = CanvasLayer.new()
	_sand_layer.name = "KumFirtinasi"
	_sand_layer.set_script(SandstormScript)
	return _sand_layer


func get_blizzard() -> float:
	return sand_intensity if _blizzard_map else 0.0


func get_sandstorm() -> float:
	return sand_intensity if _sandstorm_map else 0.0


func get_vision_multiplier() -> float:
	return AtmosphereMath.vision_multiplier(cycle_time)


func get_darkness() -> float:
	return AtmosphereMath.darkness(cycle_time)


func is_authority() -> bool:
	return not NetworkManager.net_active(self) or NetworkManager.is_host


func set_night_lock(on: bool) -> bool:
	if not is_authority():
		return false
	if night_lock != on:
		night_lock = on
		_lock_check = 2.0
		_broadcast_state()
	return true


func is_deep_night() -> bool:
	return AtmosphereMath.is_deep_night(cycle_time)


func open_in_storm(from_clock: float, sky: Vector3, angle: float) -> void:
	_dawn_left = maxf(0.0, wrapf(cycle_time - from_clock, -AtmosphereMath.CYCLE_LENGTH * 0.5, AtmosphereMath.CYCLE_LENGTH * 0.5))
	cycle_time = AtmosphereMath.wrap_time(from_clock)
	_time_fix = 0.0
	rain_intensity = sky.x
	wind_intensity = sky.y
	storm_intensity = sky.z
	wind_angle = angle
	weather = MapProfilesScript.map_weather(AtmosphereMath.Weather.STORM)
	_opening_steps = [Vector2(MapProfilesScript.map_weather(AtmosphereMath.Weather.RAINY), OPENING_RAIN_SECONDS),
			Vector2(AtmosphereMath.Weather.CLEAR, maxf(_weather_remaining, AtmosphereMath.WEATHER_MIN_DURATION))]
	_weather_remaining = OPENING_STORM_SECONDS
	_opening_left = OPENING_STORM_SECONDS + OPENING_RAIN_SECONDS + AtmosphereMath.WEATHER_FADE_TIME
	_ear = 1.0
	_storm.call("hold_strikes", _opening_left)
	if is_authority():
		_broadcast_state()


func _process(delta: float) -> void:
	_opening_left = maxf(0.0, _opening_left - delta)
	if _dawn_left > 0.0 and not night_lock:
		var rush: float = minf(_dawn_left, OPENING_DAWN_RATE * delta)
		_dawn_left -= rush
		cycle_time = AtmosphereMath.wrap_time(cycle_time + rush)
	if night_lock:
		cycle_time = AtmosphereMath.night_lock_step(cycle_time, delta)
		if is_authority():
			_lock_check -= delta
			if _lock_check <= 0.0:
				_lock_check = 2.0
				var alive: bool = false
				for b: Node in get_tree().get_nodes_in_group("night_lock_boss"):
					if is_instance_valid(b) and b.get("is_dead") != true:
						alive = true
						break
				if not alive:
					set_night_lock(false)
	else:
		cycle_time = AtmosphereMath.wrap_time(cycle_time + delta * AtmosphereMath.clock_rate(cycle_time) * debug_time_scale)
	if is_authority():
		_process_weather_authority(delta)
	elif _time_fix != 0.0:
		var step: float = _time_fix * minf(1.0, delta * CORRECTION_RATE)
		cycle_time = AtmosphereMath.wrap_time(cycle_time + step)
		_time_fix -= step
		if absf(_time_fix) < 0.01:
			_time_fix = 0.0

	var fade_step: float = delta / AtmosphereMath.WEATHER_FADE_TIME
	var is_storm: bool = weather == AtmosphereMath.Weather.STORM
	var targets: Vector4 = KarFirtinasi.targets(AtmosphereMath.weather_targets(weather), is_storm, _blizzard_map) if _blizzard_map \
			else KumFirtinasi.targets(AtmosphereMath.weather_targets(weather), is_storm, _sandstorm_map)
	rain_intensity = move_toward(rain_intensity, targets.x, fade_step)
	wind_intensity = move_toward(wind_intensity, targets.y, fade_step)
	storm_intensity = move_toward(storm_intensity, targets.z, fade_step)
	sand_intensity = move_toward(sand_intensity, targets.w, fade_step)
	if _swamp_map:
		mud_wet = BataklikTehlike.wet_step(mud_wet, rain_intensity, delta)

	var indoors: bool = _local_player_indoors()
	_storm.call("set_storm", storm_intensity, indoors)
	_grade = AtmosphereMath.grade(cycle_time, rain_intensity, wind_intensity, storm_intensity, float(_storm.get("flash")))
	_grade = AtmosphereMath.apply_day_dim(_grade, AtmosphereMath.DAY_DIM_STRENGTH * _day_dim_map)
	_grade["tone"] = AtmosphereMath.tone_strength(cycle_time, rain_intensity, sand_intensity)
	if _overlay and is_instance_valid(_overlay) and _overlay.has_method("apply"):
		_overlay.call("apply", _grade, indoors)
	var outdoor_k: float = 0.0 if indoors else 1.0
	var blizzard: float = sand_intensity if _blizzard_map else 0.0
	var heavy: float = maxf(storm_intensity, blizzard)
	_rain.call("set_intensity", rain_intensity * lerpf(1.0, STORM_RAIN_DENSITY, heavy) * outdoor_k, 1.0 if cos(wind_angle) >= 0.0 else -1.0, heavy)
	if _snowfall:
		_rain.call("set_outdoor", outdoor_k)
	var wind_fx_k: float = lerpf(1.0, KumFirtinasi.WIND_FX_MULT, sand_intensity) if _sandstorm_map else 1.0
	_wind.call("set_wind", wind_intensity * outdoor_k * wind_fx_k, wind_angle, outdoor_k, storm_intensity)
	_gust_t += delta
	var gale: float = maxf(storm_intensity, sand_intensity)
	_ear = move_toward(_ear, OPENING_INDOOR_EAR if indoors else 1.0, delta * OPENING_EAR_RATE) if _opening_left > 0.0 else outdoor_k
	_update_sounds((0.0 if _snowfall else rain_intensity) * _ear, wind_intensity * _ear, gale * _ear)
	if _sandstorm_map:
		var sand_k: float = sand_intensity * outdoor_k
		if _sand_layer and is_instance_valid(_sand_layer):
			_sand_layer.call("set_sand", sand_k, wind_angle)
		var p: Node = get_tree().get_first_node_in_group("player")
		if p and p.has_method("set_kum_firtinasi"):
			p.call("set_kum_firtinasi", sand_k, wind_angle)
	elif _blizzard_map:
		var lp: Node = get_tree().get_first_node_in_group("player")
		if lp and lp.has_method("set_kar_firtinasi"):
			lp.call("set_kar_firtinasi", sand_intensity * outdoor_k)
	_update_map_atmosphere()


func _process_weather_authority(delta: float) -> void:
	_weather_remaining -= delta
	if _weather_remaining <= 0.0 and not _opening_steps.is_empty():
		var step: Vector2 = _opening_steps.pop_front()
		weather = int(step.x)
		_weather_remaining = step.y
		_broadcast_state()
		return
	if not _scheduled_weathers.is_empty() and _process_weather_schedule(delta):
		return
	if _weather_remaining <= 0.0:
		weather = MapProfilesScript.map_weather(AtmosphereMath.pick_weather(randf()))
		_weather_remaining = randf_range(AtmosphereMath.WEATHER_MIN_DURATION, AtmosphereMath.WEATHER_MAX_DURATION)
		if weather != AtmosphereMath.Weather.CLEAR:
			wind_angle = _random_wind_angle()
		_broadcast_state()
		return
	_sync_timer -= delta
	if _sync_timer <= 0.0:
		_broadcast_state()


func _process_weather_schedule(delta: float) -> bool:
	var calm_id: int = AtmosphereMath.Weather.RAINY if _blizzard_map else AtmosphereMath.Weather.CLEAR
	if weather in _scheduled_weathers:
		if _weather_remaining > 0.0:
			return false
		weather = MapProfilesScript.map_weather(AtmosphereMath.pick_weather(randf()))
		if weather in _scheduled_weathers:
			weather = calm_id
		_weather_remaining = randf_range(AtmosphereMath.WEATHER_MIN_DURATION, AtmosphereMath.WEATHER_MAX_DURATION)
		_storm_wait = KarFirtinasi.roll_gap(randf())
		_broadcast_state()
		return true
	_storm_wait -= delta
	if _storm_wait > 0.0:
		return false
	weather = _scheduled_weathers[0] if _scheduled_weathers.size() == 1 or randf() >= BataklikTehlike.HEAVY_RAIN_SHARE else _scheduled_weathers[1]
	_weather_remaining = KarFirtinasi.roll_duration(randf())
	wind_angle = _random_wind_angle()
	_broadcast_state()
	return true


static func _random_wind_angle() -> float:
	var base: float = 0.0 if randf() < 0.5 else PI
	return base + randf_range(-0.28, 0.28)


func _state() -> Dictionary:
	return {
		"t": cycle_time,
		"w": weather,
		"ri": rain_intensity,
		"wi": wind_intensity,
		"si": storm_intensity,
		"ki": sand_intensity,
		"wa": wind_angle,
		"wr": _weather_remaining,
		"ts": debug_time_scale,
		"nl": night_lock,
		"bw": _storm_wait,
		"mw": mud_wet,
	}


func _broadcast_state() -> void:
	_sync_timer = SYNC_INTERVAL
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		NetworkManager.broadcast_atmosphere_state.rpc(_state())


func _on_peer_needs_game_catchup(peer_id: int) -> void:
	if not NetworkManager.is_host:
		return
	NetworkManager.broadcast_atmosphere_state.rpc_id(peer_id, _state())


func _on_state_received(state: Dictionary) -> void:
	if is_authority():
		return
	var host_t: float = float(state.get("t", cycle_time))
	var diff: float = wrapf(host_t - cycle_time, -AtmosphereMath.CYCLE_LENGTH * 0.5, AtmosphereMath.CYCLE_LENGTH * 0.5)
	if not _received_first_sync or absf(diff) > SNAP_THRESHOLD:
		cycle_time = AtmosphereMath.wrap_time(host_t)
		_time_fix = 0.0
	else:
		_time_fix = diff
	weather = int(state.get("w", weather))
	wind_angle = float(state.get("wa", wind_angle))
	_weather_remaining = float(state.get("wr", _weather_remaining))
	debug_time_scale = float(state.get("ts", 1.0))
	night_lock = bool(state.get("nl", false))
	var ri: float = float(state.get("ri", rain_intensity))
	var wi: float = float(state.get("wi", wind_intensity))
	var si: float = float(state.get("si", storm_intensity))
	if not _received_first_sync or absf(si - storm_intensity) > INTENSITY_SNAP:
		storm_intensity = si
	var ki: float = float(state.get("ki", sand_intensity))
	if not _received_first_sync or absf(ki - sand_intensity) > INTENSITY_SNAP:
		sand_intensity = ki
	if not _received_first_sync or absf(ri - rain_intensity) > INTENSITY_SNAP:
		rain_intensity = ri
	if not _received_first_sync or absf(wi - wind_intensity) > INTENSITY_SNAP:
		wind_intensity = wi
	var mw: float = float(state.get("mw", mud_wet))
	if not _received_first_sync or absf(mw - mud_wet) > INTENSITY_SNAP:
		mud_wet = mw
	_received_first_sync = true


func _local_player_indoors() -> bool:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p != null and (p.get("is_dead") == true or p.get("is_downed") == true):
		var cam: Camera2D = get_viewport().get_camera_2d()
		if cam != null:
			return CameraMapLimits.off_surface(cam.global_position)
	return p != null and ((p.has_method("is_indoors_now") and bool(p.call("is_indoors_now")))
			or (p.has_method("is_underground_now") and bool(p.call("is_underground_now"))))


func debug_set_time(t: float) -> bool:
	if not is_authority():
		return false
	cycle_time = AtmosphereMath.wrap_time(t)
	_broadcast_state()
	return true


func debug_set_weather(kind: int) -> bool:
	if not is_authority():
		return false
	_opening_steps.clear()
	weather = clampi(kind, 0, AtmosphereMath.WEATHER_NAMES.size() - 1)
	_weather_remaining = AtmosphereMath.WEATHER_MAX_DURATION
	if weather != AtmosphereMath.Weather.CLEAR:
		wind_angle = _random_wind_angle()
	_broadcast_state()
	return true


func debug_force_strike(_unused: Variant = null) -> bool:
	return _storm != null and bool(_storm.call("debug_force_strike"))


func debug_set_time_scale(scale: float) -> bool:
	if not is_authority():
		return false
	debug_time_scale = maxf(scale, 0.0)
	_broadcast_state()
	return true


func debug_describe() -> String:
	return "%s (%d:%02d / 10:00) - %s" % [AtmosphereMath.phase_name(cycle_time), int(cycle_time) / 60, int(cycle_time) % 60,
			("Kum Fırtınası" if _sandstorm_map and weather == AtmosphereMath.Weather.STORM else ("Kar Fırtınası" if _blizzard_map and weather == AtmosphereMath.Weather.STORM else AtmosphereMath.WEATHER_NAMES[weather]))]


func _on_node_added(node: Node) -> void:
	FxGlowAuto.queue(node)
	var scene_path: String = node.scene_file_path
	if not scene_path.is_empty() and GlowCatalog.WEAPON_TIPS.has(scene_path):
		var icon: Node = node.get_node_or_null("Icon")
		if icon != null:
			_attach_glow.call_deferred(icon, GlowCatalog.WEAPON_TIPS[scene_path])
		return
	var raw: Dictionary = GlowCatalog.profile_for(node)
	if not raw.is_empty():
		_attach_glow.call_deferred(node, raw)


const MAX_GLOWS := 96
const PERM_GLOW_GROUP := &"night_glow_perm"


func _attach_glow(target: Variant, raw: Dictionary) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree() or target.is_queued_for_deletion():
		return
	if target.has_node("NightGlow"):
		return
	var perm: bool = bool(raw.get("perm", false))
	var tree: SceneTree = get_tree()
	if not perm and tree.get_node_count_in_group(NightGlowScript.GROUP) - tree.get_node_count_in_group(PERM_GLOW_GROUP) >= MAX_GLOWS:
		return
	var profile: Dictionary = GlowCatalog.resolve(target, raw)
	if profile.is_empty():
		return
	var glow: Node2D = NightGlowScript.attach(target, profile)
	if perm and glow != null:
		glow.add_to_group(PERM_GLOW_GROUP)


func _scan_existing() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n != root:
			_on_node_added(n)
		for c: Node in n.get_children():
			stack.append(c)


func _make_loop_player(node_name: String, path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = AudioBuses.ambient_bus()
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(path):
		var stream: AudioStream = load(path) as AudioStream
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
			(stream as AudioStreamOggVorbis).loop_offset = 0.0
		elif stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		player.stream = stream
	player.volume_db = -80.0
	add_child(player)
	return player


func _update_sounds(rain: float, wind: float, storm: float = 0.0) -> void:
	_set_loop_volume(_rain_player, rain, RAIN_VOLUME_DB + STORM_EXTRA_DB * storm)
	_set_loop_volume(_wind_player, wind * (1.0 - storm), WIND_VOLUME_DB)
	var gust: float = 0.6 * sin(_gust_t * 0.9) + 0.4 * sin(_gust_t * 2.3 + 1.1)
	var storm_db: float = SANDSTORM_WIND_VOLUME_DB if _sandstorm_map else STORM_WIND_VOLUME_DB
	_set_loop_volume(_storm_wind_player, storm, storm_db + STORM_WIND_GUST_DB * gust)


static func _set_loop_volume(player: AudioStreamPlayer, amount: float, full_db: float) -> void:
	if player == null or player.stream == null:
		return
	if amount <= 0.01:
		if player.playing:
			player.stop()
		return
	player.volume_db = full_db + linear_to_db(clampf(amount, 0.01, 1.0))
	if not player.playing:
		player.play(randf() * maxf(player.stream.get_length() - 0.1, 0.0))


func _remove_legacy_wind_layer(root: Node) -> void:
	var layer: Node = root.get_node_or_null(LEGACY_WIND_LAYER_PATH)
	if layer == null or not (layer is CanvasLayer):
		return
	for c: Node in layer.get_children():
		var ci := c as CanvasItem
		if ci and ci.material is ShaderMaterial and (ci.material as ShaderMaterial).shader \
				and (ci.material as ShaderMaterial).shader.resource_path == LEGACY_WIND_SHADER_PATH:
			layer.queue_free()
			return


func _find_map_refs() -> void:
	_map_refs_searched = true
	var root: Node = get_parent()
	if root == null:
		return
	_remove_legacy_wind_layer(root)
	var map_root: Node = root.get_node_or_null("Harita")
	if map_root:
		var stack: Array[Node] = [map_root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for c2: Node in n.get_children():
				stack.append(c2)
			var ci := n as CanvasItem
			if ci == null or not (ci.material is ShaderMaterial):
				continue
			var mat := ci.material as ShaderMaterial
			if mat.shader == null or mat.shader.resource_path != SWAY_SHADER_PATH:
				continue
			var already: bool = false
			for entry: Array in _sway_materials:
				if entry[0] == mat:
					already = true
			if not already:
				_sway_materials.append([mat, float(mat.get_shader_parameter("strength"))])
	var vig := root.get_node_or_null(VIGNETTE_PATH) as CanvasItem
	if vig and vig.material is ShaderMaterial:
		_vignette_material = vig.material as ShaderMaterial
		_vignette_base = float(_vignette_material.get_shader_parameter("intensity"))


func get_sway_multiplier() -> float:
	return lerpf(1.0, SWAY_WINDY_MULT, wind_intensity) * lerpf(1.0, SWAY_STORM_MULT / SWAY_WINDY_MULT, maxf(storm_intensity, sand_intensity))


func _update_map_atmosphere() -> void:
	if not _map_refs_searched:
		_find_map_refs()
	var darkness: float = AtmosphereMath.darkness(cycle_time)
	var sway_k: float = get_sway_multiplier()
	if absf(sway_k - _last_sway_k) > 0.005:
		_last_sway_k = sway_k
		for entry: Array in _sway_materials:
			(entry[0] as ShaderMaterial).set_shader_parameter("strength", float(entry[1]) * sway_k)
	if _vignette_material and absf(darkness - _last_vignette_k) > 0.002:
		_last_vignette_k = darkness
		_vignette_material.set_shader_parameter("intensity", _vignette_base * lerpf(1.0, VIGNETTE_NIGHT_MULT, darkness))
